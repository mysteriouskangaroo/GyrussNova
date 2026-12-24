-- Actual packaged Z80 scheduling and allocation, using mapped-RAM fixtures.
local cpu=manager.machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local cases={}
for _,n in ipairs({0,1,2,3,17,18,36})do for frame=0,127 do for _,deaths in ipairs({0,1,2,4,128,192,255})do
 cases[#cases+1]={kind="request",n=n,frame=frame,deaths=deaths,entry=0,group=0,challenge=0}
end end end
for _,entry in ipairs({0,1})do for _,group in ipairs({0,1})do for _,challenge in ipairs({0,1})do
 for _,n in ipairs({0,2,3,17,18})do for _,frame in ipairs({0,1,127})do
  cases[#cases+1]={kind="request",n=n,frame=frame,deaths=0,entry=entry,group=group,challenge=challenge}
 end end
end end end
for _,n in ipairs({0,1,2,3,17})do for _,frame in ipairs({0,1,127})do for _,deaths in ipairs({0,2})do
 cases[#cases+1]={kind="pipeline",n=n,frame=frame,deaths=deaths,entry=0,group=0,challenge=0}
end end end
cases[#cases+1]={kind="busy",n=1,frame=1,deaths=4,entry=0,group=0,challenge=0}
if nova then
 for _,deaths in ipairs({128,192})do
  for _,n in ipairs({0,1,2,17})do
   cases[#cases+1]={kind="pipeline",n=n,frame=1,deaths=deaths,entry=0,group=0,challenge=0}
  end
 end
 cases[#cases+1]={kind="busy",n=1,frame=1,deaths=128,entry=0,group=0,challenge=0}
 for _,n in ipairs({0,1,2,3,17})do
  cases[#cases+1]={kind="pipeline",n=n,frame=1,deaths=0,entry=0,group=0,challenge=0,count=3}
 end
 for _,slot in ipairs({0x9060,0x9070})do
  cases[#cases+1]={kind="busy",n=1,frame=1,deaths=0,entry=0,group=0,challenge=0,count=3,busy_slot=slot,reserve_test=slot==0x9070}
 end
end
local index,phase,active,returned,frames,waiting=0,0,nil,false,0,0
local errors={};local requested,spawned,blocked=0,0,0
local function fail(s)if #errors<12 then errors[#errors+1]=string.format("case%d %s phase%d: %s",index,active.kind,phase,s)end end
local tap=mem:install_read_tap(0x9e00,0x9e00,"guaranteed-orb-return",function()if active then returned=true end end)
local function call(pc)
 mem:write_u16(0x9ef0,0x9e00);cpu.state["SP"].value=0x9ef0;cpu.state["PC"].value=pc
 returned=false;waiting=0
end
local function setup(c)
 mem:write_u8(0xc180,0)
 for a=0x9000,0x947f do mem:write_u8(a,0)end
 for a=0x9600,0x961f do mem:write_u8(a,0)end
 for a=0x9800,0x993f do mem:write_u8(a,0)end
 mem:write_u8(0x9000,255);mem:write_u8(0x9001,64)
 mem:write_u8(0x900f,c.count or 0)
 mem:write_u8(0x9601,c.entry);mem:write_u8(0x9605,c.n);mem:write_u8(0x961d,c.deaths)
 mem:write_u8(0x960e,c.group);mem:write_u8(0x91ae,c.challenge);mem:write_u8(0x9400,c.frame)
 mem:write_u8(0x918e,2)
 if c.kind=="pipeline"then for i=0,c.n-1 do mem:write_u8(0x90b0+i*16,255)end end
 if c.kind=="busy"then mem:write_u8(c.busy_slot or 0x9070,255)end
 if c.reserve_test then
  for p=0x9010,0x9050,16 do mem:write_u8(p,254)end
  mem:write_u8(0x90b0,255);mem:write_u8(0x9860,128)
 end
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00)
 active=c;phase=1;call(0x2305)
end
emu.register_frame_done(function()
 assert(tap);frames=frames+1;if frames<700 then return end
 if active then
  if not returned then waiting=waiting+1;if waiting<10 then return end;fail("call timeout")
  elseif phase==1 then
   local c=active
   local expected=c.entry==0 and c.group==0 and c.n<18 and(nova and c.challenge==0 and c.deaths<192 or(not nova and c.frame==0 and c.n>=3 and c.deaths<2))
   c.expected=expected
   local pending=mem:read_u8(0x924e)
   if pending~=(expected and 1 or 0)then fail("eligibility")end
   if expected then requested=requested+1 end
   if c.kind~="request"then
    mem:write_u8(0x9400,1);phase=2;call(0x09a6);return
   end
  elseif phase==2 then
   local expected=(active.n>0 or(nova and active.expected))and 2 or 1
   if mem:read_u8(0x918e)~=expected then fail("pending orb did not block wave-end countdown")end
   phase=3;call(0x324b);return
  elseif phase==3 then
   if active.kind=="busy"and nova then
    if mem:read_u8(active.busy_slot or 0x9070)~=255 or mem:read_u8(0x9080)~=0 or mem:read_u8(0x9090)~=0 or mem:read_u8(0x924e)~=1 then fail("occupied slots were overwritten or request lost")end
    if mem:read_u8(0x900f)~=(active.count or 0)then fail("busy allocation consumed progression")end
    if mem:read_u8(0x9543)~=0 then fail("busy allocation played orb appearance sound")end
    if active.reserve_test and(mem:read_u8(0x9060)~=0 or mem:read_u8(0x90b0)~=255)then fail("ordinary release consumed reserved fourth slot")end
    blocked=blocked+1
    for p=0x9010,0x90b0,16 do mem:write_u8(p,0)end
    mem:write_u8(0x9605,0);active.n=0;phase=4;call(0x324b);return
   end
   phase=4
  end
  if phase==4 then
   if active.expected then
    local slots=(active.count or 0)>=3 and{0x9060,0x9070,0x9080,0x9090}or{0x9070,0x9080,0x9090}
    for _,p in ipairs(slots)do if mem:read_u8(p)~=254 or mem:read_u8(p+10)~=7 then fail("requested group not allocated")end end
    if mem:read_u8(0x9605)~=active.n+#slots or mem:read_u8(0x960e)~=1 or mem:read_u8(0x924e)~=0 then fail("group count/population")end
    spawned=spawned+1
   elseif mem:read_u8(0x960e)~=0 then fail("unexpected canonical spawn")end
   -- Once the actual group finishes, normal clearing must resume, with no
   -- repeat request or artificial population holding the wave open forever.
   for p=0x9010,0x92e0,16 do mem:write_u8(p,0)end
   for p=0x9810,0x98ef,4 do mem:write_u8(p,0)end
   mem:write_u8(0x9605,0);mem:write_u8(0x960e,1);mem:write_u8(0x924e,0);mem:write_u8(0x918e,2)
   phase=5;call(0x2305);return
  elseif phase==5 then
   if mem:read_u8(0x924e)~=0 then fail("repeat group requested")end
   phase=6;call(0x09a6);return
  elseif phase==6 then if mem:read_u8(0x918e)~=1 then fail("completion stuck after group")end end
  active=nil
 end
 index=index+1
 if index<=#cases then setup(cases[index]);return end
 local f=assert(io.open("result.json","w"))
 f:write(string.format('{"passed":%s,"cases":%d,"requests":%d,"allocated_groups":%d,"busy_slot_checks":%d,"errors":[',tostring(#errors==0),#cases,requested,spawned,blocked))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write('"'..e..'"')end
 f:write(']}\n');f:close();manager.machine:exit()
end)
