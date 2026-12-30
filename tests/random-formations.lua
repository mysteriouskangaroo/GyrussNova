-- Declared mapped-RAM fixtures executing source-built physical Z80 code.
local machine=manager.machine
local cpu=machine.devices[":maincpu"];local mem=cpu.spaces["program"]
local cfg=dofile(assert(os.getenv("GYRUSS_RANDOM_FORMATIONS_CONFIG")))
local cases=cfg.cases;local current=nil;local index=0;local returned=false
local errors={};local checks=0;local rotations={};local reversals={};local taps={}
local predicted_arrows,aims={},{}
local forced_ccw,random_one=0,0;local one_directions={};local one_bins={}
local function fail(s)if #errors<12 then errors[#errors+1]=string.format("case%d/%s: %s",index,current.kind,s)end end
local function tap(a,n,fn)taps[#taps+1]=mem:install_read_tap(a,a,n,function()
 local p=cpu.state["PC"].value;if p==a or p==a+1 then fn()end
end)end
taps[#taps+1]=mem:install_read_tap(0x9f96,0x9f9b,'spacing-preset-fixture-data',function(a,d)
 if current and current.spacingdata then return current.spacingdata[a-0x9f96+1]end
end)
local function launch_wait(c,wait)
 local data=c.spacingdata or cfg.spacing;local stage=c.stage or 0
 local nibble=(data[stage//48+1]>>(4*((stage//24)%2)))&15
 local code=(nibble>>(c.bonus and 2 or 0))&3
 return math.min(255,math.floor(wait*({100,125,150,200})[code+1]/100))
end
-- Poll the return stub once per frame; a fetch tap here repeats on every
-- idle-loop opcode and adds no execution coverage.
tap(0x05f7,"random-forecast-idle",function()if current and current.phase=="forecast"then returned=true end end)
tap(0x54f8,"random-outgoing-arrow",function()
 local route=mem:read_u8(0x9b29);local offset=mem:read_u8(0x9b04)&0xf8
 if offset>=128 then offset=offset-256 end
 if(route&128)~=0 then offset=math.min(127,-offset) end
 local bearing=math.floor((mem:read_u8(0x9b0b)+offset+8)%256/16)
 aims[#aims+1]=mem:read_u8(0x9b0b)
 predicted_arrows[#predicted_arrows+1]=cfg.arrow_codes[bearing+(offset<0 and 16 or 0)+1]
end)
local function call(a)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state["SP"].value=0x9ff0;cpu.state["PC"].value=a;returned=false
end
local function transformed(a,r,c,rotation,reverse)
 local phase=c.stage%4
 if phase==1 then a=128-a;r=r~128 elseif phase==2 then a=-a;r=r~128 end
 if reverse~=0 then a=-a;r=r~128 end
 return(a+rotation+c.side*128)%256,r
end
-- Feed reproducible planet samples through the native RNG. Check the
-- physical picker against removing entries from an ordinary Lua array.
local function draw(c)
 local sample=c.samples[c.step]
 mem:write_u8(0x94b6,sample)
 mem:write_u8(0x94bf,0)
 local product=sample*#c.pool
 local variants=table.remove(c.pool,1+(product>>8))
 c.want=variants[1+((product%256)*#variants)//256]
 call(0x9719)
end
local function setup(c)
 current=c;c.phase="init";predicted_arrows={};aims={}
 mem:write_u8(0xc180,0)
 for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
 for a=0x9b00,0x9b2f do mem:write_u8(a,0)end
 for a=0x9e00,0x9eaf do mem:write_u8(a,0)end
 for a=0x8000,0x83ff do mem:write_u8(a,((a*13+index)%16))end
 for a=0x8400,0x87ff do mem:write_u8(a,(a*7+index)%192)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 if c.kind=="asteroid"then
  mem:write_u8(0x9400,c.frame)
  mem:write_u16(0x9006,0xb325)
  cpu.state.IY.value=0x9e90
  call(0x454f)
 elseif c.kind=="draw"then
  mem:write_u8(0x9ead,c.mixed and 192 or 128)
  mem:write_u8(0x91ae,c.bonus and 51 or 0)
  c.step=1
  draw(c)
 elseif c.kind=="ring"then
  mem:write_u8(0x9662,c.side)
  -- Ring restore uses C from the alternate register set after EXX.
  for i,v in ipairs({0xd9,0x0e,0x53,0xd9,0xc3,0xe9,0x36})do mem:write_u8(0x9fa3+i-1,v)end
  for i=0,35 do
   mem:write_u8(0x90b5+i*16,i%3==0 and 255 or 0)
   mem:write_u8(0x90b6+i*16,i%3==1 and 255 or 0)
   mem:write_u32(0x9860+i*4,0x55555555)
  end
  call(0x9fa3)
 elseif c.kind=="init"then
  mem:write_u8(0x9669,1);mem:write_u8(0x9000,255);mem:write_u8(0x9601,36);mem:write_u8(0x9605,36)
  mem:write_u8(0x960b,c.stage%24);mem:write_u8(0x9609,c.stage);mem:write_u8(0x960d,c.batch);mem:write_u8(0x9407,c.side)
  mem:write_u8(0x91ae,c.bonus and 51 or 0);mem:write_u8(0x942b,3);mem:write_u8(0x942c,c.bonus and 17 or 7)
  c.rng=c.selector or (index*19)%256
  mem:write_u8(0x9400,c.rng)
  if c.random_policy then
   mem:write_u8(0x9ead,c.mixed and 192 or 128)
   mem:write_u8(0x94b6,(c.type_selector-c.rng)%256)
  end
  c.phase="queued";call(0x004f)
 elseif c.kind=="transform"then
  mem:write_u8(0x9609,c.stage);mem:write_u8(0x91ae,c.bonus and 51 or 0)
  mem:write_u8(0x960b,c.stage);mem:write_u8(0x9407,c.side);mem:write_u8(0x9478,c.secondary and 1 or 0)
  mem:write_u8(0x9b00,c.secondary and 0 or c.rotation);mem:write_u8(0x9b01,c.secondary and 0 or c.reverse)
  mem:write_u8(0x9fb0,c.angle);mem:write_u8(0x9fb1,c.route);mem:write_u8(0x9fb2,17)
  cpu.state["HL"].value=0x9fb0;cpu.state["IX"].value=0x9010;cpu.state["IY"].value=0x9810
  -- Direct transform calls have no group cache. Request a fresh spacing
  -- lookup after 02F4 uses C for the stage, as in three-warp-formations.
  for i,v in ipairs({0xe5,0xd5,0xcd,0xf4,0x02,0xd1,0xe1,0x0e,0x80,0xc3,c.secondary and 0xf5 or 0x81,c.secondary and 0x53 or 0x35})do mem:write_u8(0x9fa3+i-1,v)end
  call(0x9fa3)
 else
  -- Native shadow copy plus relocated10-bullet/3-mover suffix, both banks.
  for a=0x9800,0x995f do mem:write_u8(a,(a*13+index*7)%256)end
  for a=0x9e50,0x9e97 do mem:write_u8(a,(a*11+index*3)%256)end
  for a=0xa000,0xa3ff do mem:write_u8(a,0xa5)end
  mem:write_u8(0xa700,c.side);cpu.state["BC"].value=0x1234;call(0x244)
 end
end
local function finish(c)
 if cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2 then returned=true end
 if not returned then
  if c.phase=="forecast"or c.phase=="warning"or c.phase=="held"then c.forecast_frames=(c.forecast_frames or 0)+1;if c.forecast_frames<8 then return false end end
  fail("fixture failed to return");return
 end
 if c.kind=="asteroid"then
  if mem:read_u8(0x9e93)~=((c.frame&64)==0 and 0x25 or 0xb3) or mem:read_u8(0x9e90)~=mem:read_u8(0x24f8) then fail("asteroid angle or radius")end
  if mem:read_u8(0x942c)~=7 or cpu.state.HL.value~=0x05de or cpu.state.BC.value>=256 then fail("asteroid state calculation")end
 elseif c.kind=="draw"then
  if mem:read_u8(0x9b2f)~=c.want then fail("incorrect planet or formation at draw "..c.step)end
  if mem:read_u8(0x9e9c)~=c.step%4 then fail("pool size")end
  c.step=c.step+1
  if c.step<=4 then draw(c);return false end
 elseif c.kind=="ring"then
  for i=0,35 do
   local active=i%3==c.side
   local angle=(mem:read_u8(0x3760+2*i)+c.side*0x53)&255
   local expected=active and ((angle<<24)|mem:read_u8(0x3761+2*i)) or 0x55555555
   if mem:read_u32(0x9860+4*i)~=expected or mem:read_u8(0x90b0+16*i)~=(active and 255 or 0)then fail("ring restore "..i)end
  end
 elseif c.kind=="copy"then
  local base=0xa000+c.side*512
  for i=0,1023 do
   local expected=0xa5;local offset=base-0xa000
   if i>=offset and i<offset+240 then expected=mem:read_u8(0x9800+i-offset)
   elseif i>=offset+256 and i<offset+313 then expected=mem:read_u8(0x9900+i-offset-256)
   elseif i>=offset+315 and i<offset+344 and(i-offset-315)%4<2 then expected=mem:read_u8(0x993b+i-offset-315)end
   if i>=offset+0x180 and i<offset+0x1a8 then expected=mem:read_u8(0x9e50+i-offset-0x180)
   elseif i>=offset+0x1b0 and i<offset+0x1c8 then expected=mem:read_u8(0x9e80+i-offset-0x1b0)end
   if mem:read_u8(0xa000+i)~=expected then fail(string.format("copy destination%04X",0xa000+i));break end
  end
  if cpu.state["BC"].value~=0 or cpu.state["HL"].value~=0x9e98 then fail("copy registers")end
 elseif c.kind=="transform"then
  local a,r=transformed(c.angle,c.route,c,c.secondary and 0 or c.rotation,c.secondary and 0 or c.reverse)
  if mem:read_u8(0x9813)~=a or mem:read_u8(0x9015)~=r then fail("full-angle transform")end
  if mem:read_u8(0x9018)~=launch_wait(c,17) then fail("secondary entry delay")end
 else
  if c.phase=="queued"then
   if mem:read_u8(0x960d)~=c.batch or mem:read_u8(0x913e)~=0 or mem:read_u8(0x9010)~=0 or mem:read_u8(0x91fe)~=0 then fail("preview altered native scheduling or allocated actors")end
   if mem:read_u8(0x9b02)~=128 or mem:read_u8(0x9b2f)~=c.id then fail("queued count/flag")end
   c.rotation=mem:read_u8(0x9b00);c.reverse=mem:read_u8(0x9b01)
   local expected=c.rng&0xf0
   if c.id>=40 then expected=(c.rng&128)|cfg.bonus_starts[c.id-39][1+(c.rng&7)] end
   if c.rotation~=expected then fail("wrong queued rotation for catalog "..c.id.." sample "..c.rng)end
   rotations[c.rotation]=true;reversals[c.reverse]=true
   if c.stage%4==1 and not c.random_policy then
    if c.reverse~=c.expected_reverse then fail("2-warps direction differs from primary outgoing CCW")end
    local _,route=transformed(c.records[1][1],c.records[1][2],c,c.rotation,c.reverse)
    -- Catalog offset is a native measured vector, not a reversal flag.
    if (cfg.offsets[c.id+1]>0)~=((route&128)~=0) then fail("2-warps primary actually sweeps clockwise")end
    forced_ccw=forced_ccw+1
   else
    if c.reverse~=(c.rng%2)*128 then fail("random direction sample was changed")end
    if c.stage%4==2 then
     random_one=random_one+1;one_directions[c.id]=one_directions[c.id]or{};one_bins[c.id]=one_bins[c.id]or{}
     one_directions[c.id][c.reverse]=true;one_bins[c.id][c.rotation]=true
    end
   end
   if mem:read_u8(0x9b2f)~=c.id then fail("selected independent catalog ID")end
   if mem:read_u16(0x9b0c)>=0x6000 then fail("queue must defer descriptor expansion")end
   if mem:read_u8(0x97d0)~=0 then fail("queue expanded a group on the interrupt path")end
   if c.immediate then
    c.phase="immediate";call(0x4fa8);return false
   end
   c.phase="forecast";call(0x53a1);return false
  elseif c.phase=="immediate"then
   if mem:read_u16(0x9b0c)~=0x97d1 or mem:read_u8(0x9b02)~=0 or
      mem:read_u8(0x91fe)~=#c.records or mem:read_u8(0x9e98)~=#c.records then fail("immediate launch count")end
   for i,record in ipairs(c.records)do
    for j=1,3 do
     if mem:read_u8(0x97d0+3*(i-1)+j)~=record[j] then fail(string.format("immediate launch record %d/%d expected %d got %d",i,j,record[j],mem:read_u8(0x97d0+3*(i-1)+j)))end
    end
   end
   checks=checks+1
   return
  elseif c.phase=="forecast"then
   c.selected_pointer=mem:read_u16(0x9b0c)
   if c.selected_pointer~=0x97d1 then fail("forecast must resolve the queued descriptor")end
   if mem:read_u8(0x9b0e)~=3 then fail("foreground prediction did not finish")end
   mem:write_u8(0x9400,8)
   mem:write_u8(0x902e,255)
   c.phase="clock_wait";call(0x1136);return false
  elseif c.phase=="clock_wait"then
   if mem:read_u8(0x9b03)==0 then fail("ready cue must publish before slot retirement")end
   -- Native completion will release on its next normal dispatch; cues do not gate it.
   mem:write_u8(0x902e,0)
   c.phase="published"
  end
  if c.phase=="published"then
   c.cells={};local n=mem:read_u8(0x9b03)
   if n~=(c.paired and 4 or 2)then fail("entry stream count")end
   local seen={};local final_codes={};local starts=c.paired and {1,math.floor((#c.records+1)/2)+1}or {1}
   for stream,i in ipairs(starts)do
    local a,route=transformed(c.records[i][1],c.records[i][2],c,c.rotation,c.reverse)
    local address=mem:read_u16(0x9b10+(stream-1)*10)
    local arrow=predicted_arrows[stream]
    local cache=(c.paired and stream==1)and 0x9b09 or 0x9b0b
    if mem:read_u8(cache)~=aims[stream]then fail("stream firing angle changed")end
    local left=mem:read_u8(0x9b14+(stream-1)*10)==arrow
    for j,expected in ipairs({{address,left and arrow or c.glyph_code},{address-32,left and c.glyph_code or arrow}})do
     local slot=0x9b10+((stream-1)*2+j-1)*5;local addr=mem:read_u16(slot)
     if addr~=expected[1]or mem:read_u8(slot+4)~=expected[2]then fail("preview/actual entrance agreement")end
     if seen[addr]then fail("paired arrows overlap")end
     seen[addr]=true
     final_codes[addr]=expected[2]
     c.cells[#c.cells+1]={addr=addr,old=mem:read_u8(slot+2),color=mem:read_u8(slot+3)}
    end
   end
   for addr,code in pairs(final_codes)do
    if mem:read_u8(addr)~=code or mem:read_u8(addr-1024)~=0x21 then fail("warning artwork/background priority")end
   end
   if c.overwrite then
    local slot=c.cells[1];mem:write_u8(slot.addr,0x55);mem:write_u8(slot.addr-1024,0x06)
   end
   -- A queued warning must not expire or move the native batch counter.
   -- Aim directly at one stream while the gold pulse changes phase.
   mem:write_u8(0x9001,aims[1+index%#starts])
   mem:write_u8(0x9400,16)
   c.phase="held"
   for i,v in ipairs({0x06,(c.cancel or c.overwrite)and cfg.warning_frames or 1,0xc5,0xcd,0x80,0x02,0xc1,0x10,0xf9,0xc9})do mem:write_u8(0x9fa3+i-1,v)end
   call(0x9fa3);return false
  elseif c.phase=="held"then
   for _,cell in ipairs(c.cells)do
    if mem:read_u8(cell.addr-1024)~=0x2f then fail("gold pulse changed with aim")end
   end
   if mem:read_u8(0x9b03)==0 or mem:read_u8(0x960d)~=c.batch then fail("queue expired or advanced native scheduling")end
   if c.cancel then
    mem:write_u8(0x9000,240);c.phase="warning";call(0x0280);return false
   end
   -- A positive timer must never delay the native formation dispatcher.
   mem:write_u8(0x9b2c,40)
   c.phase="released";call(0x3530);return false
  elseif c.phase=="released"then
   if mem:read_u8(0x9b00)~=c.rotation or mem:read_u8(0x9b01)~=c.reverse then fail("entrance rerolled at release")end
   if mem:read_u8(0x9e9c)~=(c.random_policy and 1 or 0)then fail("release redrew a shape")end
   if mem:read_u8(0x9b02)~=0 or mem:read_u8(0x960d)~=c.batch+1 then fail("native release/queue flag")end
   local count=c.random_policy and not c.bonus and 9 or #c.records
   if mem:read_u8(0x91fe)~=count or mem:read_u8(0x9602)~=count or mem:read_u8(0x9e98)~=count then fail("bounded released group count")end
   if mem:read_u16(0x9b0c)~=c.selected_pointer then fail("queued pointer changed at release")end
   for i=1,count do
    local r=c.records[i]
    local a,route=transformed(r[1],r[2],c,c.rotation,c.reverse)
    local ptr=0x9010+(i-1)*16;local shadow=0x9810+(i-1)*8
    if mem:read_u8(shadow+3)~=a or mem:read_u8(ptr+5)~=route then fail("queued/actual angle/direction")end
    local vector=c.id&0xfc;if vector>0 then vector=vector-1 end
    if mem:read_u8(ptr+4)~=vector then fail("actor did not retain source vector")end
    if mem:read_u8(ptr+8)~=launch_wait(c,r[3])then fail("warning added launch delay")end
   end
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   c.phase="first_appearance";call(0x0461);return false
  elseif c.phase=="first_appearance"then
   if mem:read_u8(0x9b03)~=0 or cpu.state.IX.value~=0x9010 then fail("first appearance must clear the cue and preserve actor IX")end
   -- Preparing another route must not alter this actor's source vector.
   local vector=c.id&0xfc;if vector>0 then vector=vector-1 end
   local base=c.id>=24 and 0x9d40 or mem:read_u16(0x37b9+vector*2)
   c.vector_angular=mem:read_u16(base+6);c.vector_radial=mem:read_u16(base+54)
   -- The direct appearance-clock call above bypassed the real state-0
   -- launch transition. Put the actor in its incoming flight state.
   mem:write_u8(0x901a,1)
   mem:write_u8(0x9b2f,(c.id+4)%24);mem:write_u8(0x9011,20)
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   c.phase="vector";call(0x4f16);return false
  elseif c.phase=="vector"then
   if c.bonus and c.id<24 then
    c.vector_angular=(2*c.vector_angular)&65535
    c.vector_radial=(2*c.vector_radial)&65535
   end
   if cpu.state.DE.value~=c.vector_angular or cpu.state.BC.value~=c.vector_radial then fail(string.format("id %d vector %04x/%04x expected %04x/%04x",c.id,cpu.state.DE.value,cpu.state.BC.value,c.vector_angular,c.vector_radial))end
   local row=math.max(((c.stage%24)&252)-1,0)
   local base=c.bonus and 0x9d40 or mem:read_u16(0x37b9+row*2)
   c.vector_angular=mem:read_u16(base+6);c.vector_radial=mem:read_u16(base+54)
   mem:write_u8(0x9014,201);mem:write_u8(0x901a,6)
   c.phase="settling";call(0x4f16);return false
  elseif c.phase=="settling"then
   if cpu.state.DE.value~=c.vector_angular or cpu.state.BC.value~=c.vector_radial then fail("settling misread native target-angle field as vector")end
   c.phase="warning";call(0x0280);return false
  end
  if mem:read_u8(0x9b03)~=0 then fail("warning ownership not released")end
  for i,slot in ipairs(c.cells)do
   local code,color=slot.old,slot.color
   if c.overwrite and i==1 then code,color=0x55,6 end
   if mem:read_u8(slot.addr)~=code or mem:read_u8(slot.addr-1024)~=color then fail("background restoration/native overwrite")end
  end
 end
 checks=checks+1
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current and finish(current)==false then return end
 if #errors>0 or index==#cases then
  local one_types=0
  for id,ds in pairs(one_directions)do
   local nd,nb=0,0;for _ in pairs(ds)do nd=nd+1 end;for _ in pairs(one_bins[id])do nb=nb+1 end
   if not cfg.spacing_only and (nd~=2 or nb~=16)then fail("1-warp type missing a direction or entrance bin")end
   one_types=one_types+1
  end
  local nr,nv=0,0;for _ in pairs(rotations)do nr=nr+1 end;for _ in pairs(reversals)do nv=nv+1 end
  local f=assert(io.open("result.json","w"));f:write(string.format('{"passed":%s,"checks":%d,"rotation_values":%d,"reversal_values":%d,"errors":[',tostring(#errors==0),checks,nr,nv))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(string.format('],"forced_ccw_groups":%d,"random_one_warp_groups":%d,"one_warp_types_all_bins_both_directions":%d}',forced_ccw,random_one,one_types));f:close();machine:exit();return
 end
 index=index+1;setup(cases[index])
end)
