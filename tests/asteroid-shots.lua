-- Packaged collisions and projectile/asteroid motion. No ROM or clock patches.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local frames,cases,checks,blocked,failures=0,0,0,0,0;local errors={};local phase='boot';local committing=false
local function rb(a)return mem:read_u8(a)end
local function wb(a,v)mem:write_u8(a,v&255)end
local function check(ok,s)checks=checks+1;if not ok then failures=failures+1;if #errors<25 then errors[#errors+1]=phase..': '..s end end end
local tap=mem:install_read_tap(0x05f4,0x05f4,'asteroid-shot-score',function()
 if committing and(cpu.state.PC.value==0x05f4 or cpu.state.PC.value==0x05f5)then
  cpu.state.PC.value=0x9fa0;cpu.state.SP.value=0x9ff2
 end
end)
local function invoke(pc)
 wb(0xc000,0);wb(0xc180,0);wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state.PC.value=pc;cpu.state.SP.value=0x9ff0
 coroutine.yield();assert(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,'asteroid fixture return')
end
local function clear()
 for a=0x9000,0x99ff do if a<0x9680 or a>=0x9780 then wb(a,0)end end
 for a=0x9e00,0x9eaf do wb(a,0)end
 for a=0x9b00,0x9b39 do wb(a,0)end
 for a=0x9500,0x953f do wb(a,255)end
 wb(0x9669,1);wb(0x9000,255);wb(0x9001,192);wb(0x942b,3);wb(0x942c,7)
 wb(0x9601,36);wb(0x9605,12);wb(0x91fe,6);wb(0x960a,5)
end
local function shot(slot,double,radius,angle)
 local a=0x9300+16*slot;local v=0x9900+8*slot
 wb(a,double and 254 or 255);wb(v,radius);wb(v+3,angle);wb(v+4,radius);wb(v+7,angle+6)
 if double then wb(0x930e,1)end
 return a,v
end
local function score()
 committing=true;local count=0
 while rb(0x9432)~=rb(0x9433)do invoke(0x05f7);count=count+1;assert(count<10,'score drain bounded')end
 committing=false
end
local function no_award()
 score();for a=0x9b30,0x9b39 do check(rb(a)==0,'asteroid must not award either player points')end
 check(rb(0x91fe)==6 and rb(0x9605)==12,'asteroid must not count as formation/enemy kill')
end
local co=coroutine.create(function()
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 for _,activity in ipairs({0,1,254,255})do for _,double in ipairs({false,true})do for slot=0,2 do
  for _,angle in ipairs({0,64,255})do for _,radial in ipairs({-16,-15,0,5,6})do
   for _,offset in ipairs({0,double and 11 or 4})do
    cases=cases+1;phase=string.format('direct/state%d/pair%s/slot%d/angle%d/radial%d/offset%d',activity,tostring(double),slot,angle,radial,offset)
    clear();wb(0x9e20,activity);wb(0x9e90,100+radial);wb(0x9e93,angle+offset)
    local a,v=shot(slot,double,100,angle);invoke(0x590e)
    local expected=activity==255 and radial>=-15 and radial<=5 and offset==0
    local consumed=rb(a)~=255 and rb(a)~=254
    check(consumed==expected,'shot blocking/hit bounds')
    check(rb(0x9e20)==activity and rb(0x9e90)==100+radial and rb(0x9e93)==((angle+offset)&255),'asteroid state/view unchanged')
    if expected then
     if consumed then blocked=blocked+1 end
     check(rb(v)==0 and(not double or rb(v+4)==0),'blocked volley graphics cleared')
    end
    no_award()
   end
  end end
 end end end
 -- Interception is evaluated before an aligned enemy, not after killing it.
 for _,active in ipairs({false,true})do for _,double in ipairs({false,true})do for slot=0,2 do
  cases=cases+1;phase=string.format('enemy-behind/active%s/pair%s/slot%d',tostring(active),tostring(double),slot)
  clear();wb(0x90b0,255);wb(0x9860,240);wb(0x9863,64)
  wb(0x9e20,active and 255 or 0);wb(0x9e90,240);wb(0x9e93,64)
  shot(slot,double,240,64);invoke(0x590e)
  check(rb(0x90b0)==(active and 255 or 240),'asteroid must shield enemy only while active')
  check(rb(0x9e20)==(active and 255 or 0),'shielding must not destroy asteroid')
  score();check(rb(0x9b30)==(active and 0 or 0x50)and rb(0x9b31)==0,'correct protected/unprotected score')
 end end end
 -- Real native outward asteroid velocity meets an inward-moving fixed-ray
 -- shot. Both collision phases, every volley and polar angular wrap.
 for _,double in ipairs({false,true})do for slot=0,2 do for phase0=0,1 do
  for _,angle in ipairs({0,64,255})do for _,radius in ipairs({80,160,240})do
   cases=cases+1;phase=string.format('travel/pair%s/slot%d/phase%d/angle%d/radius%d',tostring(double),slot,phase0,angle,radius)
   clear();wb(0x9e20,255);wb(0x915e,1);wb(0x9e90,radius);wb(0x9e93,angle)
   local a,v=shot(slot,double,28,angle);local hit=false
   for tick=0,47 do
    wb(0x9400,phase0+tick);invoke(0x590e)
    if rb(a)~=255 and rb(a)~=254 then hit=true;break end
    invoke(0x204a);invoke(0x457c)
   end
   check(hit,'moving asteroid must intercept real travelling shot')
   check(rb(0x9e20)==255 and rb(0x915e)==1,'impact must retain asteroid ownership/life')
   if hit then blocked=blocked+1;check(rb(v)==0 and(not double or rb(v+4)==0),'travelling volley cleared')end
   no_award()
  end end
 end end end
 phase='done'
end)
emu.register_frame_done(function()
 assert(tap);frames=frames+1;if frames<700 then return end
 local ok,e=coroutine.resume(co);if not ok then failures=failures+1;errors[#errors+1]=tostring(e)end
 if not ok or coroutine.status(co)=='dead'then
  local f=assert(io.open('result.json','w'));f:write(string.format('{"passed":%s,"cases":%d,"checks":%d,"blocked":%d,"failures":%d,"errors":[',tostring(ok and failures==0),cases,checks,blocked,failures))
  for i,s in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',s))end
  f:write(']}');f:close();m:exit()
 end
end)
