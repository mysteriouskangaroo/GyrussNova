-- Read-only observer of the existing ten-actor build. This does not simulate
-- fifteen actors or modify the game, ROM, registers, clocks or RAM.
local machine=manager.machine
local cpu=machine.devices[":maincpu"];local mem=cpu.spaces["program"]
local subcpu=machine.devices[":sub"];local sub=subcpu.spaces["program"]
local taps={};local call,nmi=nil,nil;local frame=0
local result={frames=0,nmi_samples=0,complete_actor_calls=0,unpaired_calls=0,
 nested_entries=0,max_primary_active=0,max_background_active=0,
 max_nmi_us=0,max_play_nmi_us=0,max_primary_update_sum_us=0,
 max_update_only_projection_us=0,update_only_projected_overruns=0,
 projected_samples=0,bucket_samples=0,bucket_clipped_samples=0,
 max_raw_buckets={0,0,0,0},max_bucket_total=0,
 actor_costs={},occupancy={},slowest={},errors={}}
local function count(a,b,step)
 local n=0;for p=a,b,step do if mem:read_u8(p)~=0 then n=n+1 end end;return n
end
local function readtap(space,device,address,name,fn)
 taps[#taps+1]=space:install_read_tap(address,address,name,function()
  local pc=device.state["PC"].value
  if pc==address or pc==address+1 then fn()end
 end)
end
local function fail(s)if #result.errors<12 then result.errors[#result.errors+1]=s end end
readtap(mem,cpu,0x0103,"capacity-nmi-entry",function()
 if nmi then result.nested_entries=result.nested_entries+1 end
 if call then result.unpaired_calls=result.unpaired_calls+1;call=nil end
 nmi={start=emu.time(),play=mem:read_u8(0x9669)~=0 and mem:read_u8(0x942b)==3,
  stage=mem:read_u8(0x9609),state=mem:read_u8(0x942c),
  pending=mem:read_u8(0x9601),primary=count(0x9010,0x90a0,16),
  background=count(0x90b0,0x92e0,16),bullets=count(0x9330,0x93a0,16),
  sum=0,live_sum=0,live_calls=0,calls=0}
end)
local returns={}
for _,a in ipairs({0x2348,0x2353,0x235e,0x2369,0x2374,0x237f,0x238a,0x2395,0x23a0,0x22f6})do
 returns[a]=true
 readtap(mem,cpu,a,"capacity-actor-return-"..a,function()
  if not call or call.target~=a then return end
  if cpu.state["SP"].value~=(call.sp+2)%65536 then fail("actor return SP mismatch");return end
  local elapsed=(emu.time()-call.start)*1000000
  local k=call.activity==0 and "inactive"or string.format("%02X:%02X",call.activity,call.kind)
  local row=result.actor_costs[k]or {samples=0,sum_us=0,min_us=1e9,max_us=0}
  row.samples=row.samples+1;row.sum_us=row.sum_us+elapsed
  row.min_us=math.min(row.min_us,elapsed);row.max_us=math.max(row.max_us,elapsed)
  result.actor_costs[k]=row;result.complete_actor_calls=result.complete_actor_calls+1
  if nmi and call.play then
   nmi.sum=nmi.sum+elapsed;nmi.calls=nmi.calls+1
   if call.activity~=0 then nmi.live_sum=nmi.live_sum+elapsed;nmi.live_calls=nmi.live_calls+1 end
  end
  call=nil
 end)
end
readtap(mem,cpu,0x2518,"capacity-actor-entry",function()
 if mem:read_u8(0x9669)==0 or mem:read_u8(0x942b)~=3 then return end
 if call then result.unpaired_calls=result.unpaired_calls+1 end
 local sp=cpu.state["SP"].value;local target=mem:read_u16(sp)
 if not returns[target]then fail(string.format("unknown primary return %04X",target));return end
 local ix=cpu.state["IX"].value
 call={start=emu.time(),sp=sp,target=target,activity=mem:read_u8(ix),
  kind=mem:read_u8(ix+10),play=nmi and nmi.play}
end)
readtap(mem,cpu,0x01a8,"capacity-nmi-return",function()
 if not nmi then return end
 local elapsed=(emu.time()-nmi.start)*1000000
 result.nmi_samples=result.nmi_samples+1;result.max_nmi_us=math.max(result.max_nmi_us,elapsed)
 if nmi.play then
  result.max_play_nmi_us=math.max(result.max_play_nmi_us,elapsed)
  result.max_primary_active=math.max(result.max_primary_active,nmi.primary)
  result.max_background_active=math.max(result.max_background_active,nmi.background)
  result.max_primary_update_sum_us=math.max(result.max_primary_update_sum_us,nmi.sum)
  local key=tostring(nmi.primary)
  local row=result.occupancy[key]or {frames=0,max_nmi_us=0,max_update_us=0,max_projected_us=0,projected_overruns=0}
  row.frames=row.frames+1;row.max_nmi_us=math.max(row.max_nmi_us,elapsed)
  row.max_update_us=math.max(row.max_update_us,nmi.sum)
  -- Cost sensitivity only: add five copies of this frame's average active
  -- actor update. No added renderer/collision/copy work is included.
  if nmi.live_calls>0 then
   local projected=elapsed+5*nmi.live_sum/nmi.live_calls
   result.projected_samples=result.projected_samples+1
   row.max_projected_us=math.max(row.max_projected_us,projected)
   result.max_update_only_projection_us=math.max(result.max_update_only_projection_us,projected)
   if projected>1000000/60.606 then
    result.update_only_projected_overruns=result.update_only_projected_overruns+1
    row.projected_overruns=row.projected_overruns+1
   end
  end
  result.occupancy[key]=row
  if #result.slowest<12 or elapsed>result.slowest[#result.slowest].nmi_us then
   result.slowest[#result.slowest+1]={frame=frame,stage=nmi.stage,state=nmi.state,
    primary=nmi.primary,background=nmi.background,bullets=nmi.bullets,
    pending=nmi.pending,nmi_us=elapsed,update_us=nmi.sum,live_calls=nmi.live_calls}
   table.sort(result.slowest,function(a,b)return a.nmi_us>b.nmi_us end)
   if #result.slowest>12 then table.remove(result.slowest)end
  end
 end
 nmi=nil
end)
local function buckets(base)
 if mem:read_u8(0x9669)==0 or mem:read_u8(0x942b)~=3 then return end
 local total,clipped=0,false
 for i,cap in ipairs({23,41,41,23})do
  local n=sub:read_u8(base+(i-1)*64)
  result.max_raw_buckets[i]=math.max(result.max_raw_buckets[i],n)
  total=total+n;if n>cap then clipped=true end
 end
 result.bucket_samples=result.bucket_samples+1
 result.max_bucket_total=math.max(result.max_bucket_total,total)
 if clipped then result.bucket_clipped_samples=result.bucket_clipped_samples+1 end
end
readtap(sub,subcpu,0xf135,"capacity-queue-bank64",function()buckets(0x6400)end)
readtap(sub,subcpu,0xf202,"capacity-queue-bank65",function()buckets(0x6500)end)
local function encode(v)
 if type(v)=="table"then
  local parts={}
  if #v>0 then for _,x in ipairs(v)do parts[#parts+1]=encode(x)end;return "["..table.concat(parts,",").."]"end
  for k,x in pairs(v)do parts[#parts+1]=string.format("%q",k)..":"..encode(x)end
  return "{"..table.concat(parts,",").."}"
 elseif type(v)=="string"then return string.format("%q",v)
 elseif type(v)=="boolean"then return tostring(v)
 else return string.format("%.9f",v)end
end
emu.register_frame_done(function()
 assert(taps);frame=frame+1;result.frames=frame
 if frame%60==0 then
  local f=assert(io.open("capacity-profile.json","w"));f:write(encode(result));f:close()
 end
end)
dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))
