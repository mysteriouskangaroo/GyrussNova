-- Focused machine-code tests. All injected fixtures/stub bytes are mapped RAM;
-- shipping ROMs never depend on them. No original CPU binaries or ROM writes.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local cases={}
for d=0,7 do for phase=0,15 do for frame=0,63 do
 cases[#cases+1]={kind="rate",d=d,phase=phase,frame=frame,stage=1,delta=0,width=24,slots=8,live=20}
end end end
if nova then
 for _,profile in ipairs({0x10,0x30})do for d=0,7 do for phase=0,3 do for frame=0,63 do
  cases[#cases+1]={kind="profile",profile=profile,d=d,phase=phase,frame=frame,stage=1,delta=0,width=24,slots=8,live=20}
 end end end end
 cases[#cases+1]={kind="veto",profile=0x30,bonus=51,d=4,phase=0,frame=0,stage=1,delta=0,width=24,slots=8,live=20}
end
for stage=0,17 do for sample=1,32 do
 cases[#cases+1]={kind="speed",d=4,phase=0,frame=0,stage=stage,delta=16,width=24,slots=8,live=20}
end end
for delta=-80,80 do
 cases[#cases+1]={kind="cone",d=4,phase=0,frame=0,stage=1,delta=delta,width=40,slots=8,live=20}
end
for count=0,8 do for _,live in ipairs({0,16,32,33,34,35,36})do
 cases[#cases+1]={kind="pool",d=4,phase=0,frame=0,stage=1,delta=16,width=24,slots=8,live=live,occupied=count}
end end
for stage=0,17 do
 cases[#cases+1]={kind="direct",d=4,phase=1,frame=1,stage=stage,delta=0,width=24,slots=8,live=20}
end
cases[#cases+1]={kind="pool",d=4,phase=0,frame=0,stage=1,delta=16,width=24,slots=0,live=20,occupied=0}
if nova then
 for _,anchor in ipairs({0,1,127,128,250,255})do for _,movement in ipairs({0,15})do
  for phase=0,3 do for _,delta in ipairs({-24,-12,0,12,24})do
   cases[#cases+1]={kind="spread",d=4,phase=phase,frame=phase,stage=1,delta=delta,width=40,slots=8,live=20,anchor=anchor,movement=movement}
  end end
 end end
end
local rate={0,0,0,0,0,0,0,0}
local spread_lanes={0,0,0}
local offsets={-21,0,21,0}
local errors={}
local distinct={}
local index,current,returned,cycle_start,max_cycles=0,nil,false,nil,0
-- MAME0.256 exposes emulated scheduler time, not cpu.total_cycles.
local have_cycles=true
local aim_tap=mem:install_read_tap(0x2cb5,0x2cb5,"spread-trajectory-target",function(a,d,m)
 if nova and current then current.observed_target=(cpu.state["AF"].value>>8)&255 end
end)
local started_tap=mem:install_read_tap(0x2bb3,0x2bb3,"fire-test-start",function(a,d,m)
 local pc=cpu.state["PC"].value
 if current and (pc==0x2bb3 or pc==0x2bb4)then cycle_start=emu.time() end
end)
local return_tap=mem:install_read_tap(0x9e00,0x9e00,"fire-test-return",function(a,d,m)
 if current and not returned then
  returned=true
  if cycle_start then max_cycles=math.max(max_cycles,math.floor((emu.time()-cycle_start)*3072000+0.5))end
 end
end)
local function error_message(message)
 if #errors<12 then errors[#errors+1]=string.format('case%d/%s: %s',index,current.kind,message)end
end
local function setup(c)
 mem:write_u8(0xc180,0) -- native NMI latch: keep the isolated call deterministic
 for a=0x9000,0x901f do mem:write_u8(a,0)end
 for a=0x9330,0x93af do mem:write_u8(a,0)end
 for a=0x9800,0x981f do mem:write_u8(a,0)end
 for a=0x9918,0x9937 do mem:write_u8(a,0)end
 mem:write_u8(0x9000,0xff)
 local player=c.anchor or(64+c.delta)%256
 mem:write_u8(0x9001,player)
 mem:write_u8(0x900d,(player+((c.movement or 0)==15 and 64 or 0))%256)
 mem:write_u8(0x9010,0xff)
 mem:write_u8(0x9012,0x42)
 mem:write_u8(0x901f,c.phase)
 mem:write_u8(0x9810,0xa0)
 mem:write_u8(0x9813,c.anchor and(c.anchor-c.delta)%256 or 64)
 mem:write_u8(0x939e,1)
 mem:write_u8(0x91ae,c.bonus or 0)
 if nova then mem:write_u8(0x9b2d,c.profile or 0)end
 mem:write_u8(0x90be,0)
 mem:write_u8(0x92ae,c.width)
 mem:write_u8(0x911e,2)
 mem:write_u8(0x908e,c.slots)
 mem:write_u8(0x9605,c.live)
 mem:write_u8(0x960a,c.stage)
 mem:write_u8(0x905e,14)
 mem:write_u8(0x943c,c.movement or 0)
 mem:write_u8(0x9444,c.d)
 mem:write_u8(0x9400,c.frame)
 for slot=0,(c.occupied or 0)-1 do mem:write_u8(0x9330+slot*16,0xff)end
 mem:write_u8(0x9e00,0xc3);mem:write_u8(0x9e01,0x00);mem:write_u8(0x9e02,0x9e)
 mem:write_u16(0x9ef0,0x9e00)
 cpu.state["SP"].value=0x9ef0
 cpu.state["IX"].value=0x9010
 cpu.state["IY"].value=0x9810
 cpu.state["PC"].value=0x2bb3
 current=c;returned=false;cycle_start=nil
end
local function check(c)
 if not returned then error_message("helper did not return");return end
 local count=0;local fresh=nil
 for slot=0,7 do
  if mem:read_u8(0x9330+slot*16)==0xff then
   count=count+1
   if slot>=(c.occupied or 0)then fresh=0x9330+slot*16 end
  end
 end
 local added=count-(c.occupied or 0)
 if added<0 or added>1 then error_message("not a single bounded allocation")end
 if c.kind=="rate"or c.kind=="profile"then
  local mask=(nova and(c.frame&(~(c.profile or 0))&0x30)==0)and 0x0b or 0x0f
  local eligible=((c.frame~c.phase)&mask)==0
  if added~=(eligible and 1 or 0)then error_message("phase eligibility mismatch")end
  if c.kind=="rate"then rate[c.d+1]=rate[c.d+1]+added end
 elseif c.kind=="veto"then
  if added~=0 then error_message("chance-stage fire veto changed")end
 elseif c.kind=="cone"then
  local width=nova and 50 or 40
  local delta=c.delta+(nova and offsets[c.phase%4+1]or 0)
  if added~=((math.abs(delta)<=width)and 1 or 0)then error_message("firing cone mismatch")end
 elseif c.kind=="pool"then
  local cap=math.min(c.slots,2*(36-c.live)+2)
  if added~=(((c.occupied or 0)<cap)and 1 or 0)then error_message("pool/population limit changed")end
 elseif added~=1 then error_message("expected a launch")end
 if fresh then
  if nova then
   local player=c.anchor or(64+c.delta)%256
   local offset=offsets[c.phase%4+1]
   if c.observed_target~=(player+offset)%256 then error_message("trajectory did not receive coordinated player-relative target")end
   if c.kind=="spread"then
    local lane=offset<0 and 1 or(offset==0 and 2 or 3)
    spread_lanes[lane]=spread_lanes[lane]+1
    if math.abs(c.delta+offset)>3 then
     local expected=(c.delta+offset)>0 and 1 or 255
     if mem:read_u8(fresh+4)~=expected then error_message("projectile turns away from its selected lane")end
     if mem:read_u8(fresh+5)==0 then error_message("flanking shot has no turn interval")end
    end
   end
  end
  local raw=mem:read_u8(fresh+7)*256+mem:read_u8(fresh+8)
  local speed=65536-raw
  local base_raw=mem:read_u16(0x4474+2*c.stage)
  local base_speed=65536-base_raw
  if speed<base_speed or speed>math.floor(base_speed*(nova and 1.33 or 1))then error_message("speed outside100..133percent")end
  if not nova and speed~=base_speed then error_message("canonical speed changed")end
  if c.kind=="speed"then distinct[speed]=true end
  if c.kind=="direct"and mem:read_u8(0x90be)~=0 then error_message("native straight-shot cooldown exception changed")end
 end
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 if current then check(current)end
 if #errors>0 or index==#cases then
  local expected=nova and 80 or 64
  for d=1,8 do if rate[d]~=expected then errors[#errors+1]="wrong per-DIP phase count";break end end
  local unique=0;for _ in pairs(distinct)do unique=unique+1 end
  if nova and unique<12 then errors[#errors+1]="insufficient speed variation"end
  if nova and(spread_lanes[1]~=60 or spread_lanes[2]~=120 or spread_lanes[3]~=60)then errors[#errors+1]="three-lane coverage incomplete"end
  local f=assert(io.open("result.json","w"))
  f:write('{"passed":'..tostring(#errors==0)..',"cases":'..index..',"nova":'..tostring(nova)..',"max_helper_cycles":'..max_cycles..',"cycle_measurement_available":'..tostring(have_cycles)..',"distinct_speeds":'..unique..',"launches_per_dip":['..table.concat(rate,",")..'],"errors":[')
  for i,e in ipairs(errors)do if i>1 then f:write(",")end;f:write(string.format('%q',e))end
  f:write('],"spread_lane_cases":['..table.concat(spread_lanes,",")..']}\n');f:close();started_tap:remove();return_tap:remove();aim_tap:remove();machine:exit();return
 end
 index=index+1;setup(cases[index])
end,"frame")
