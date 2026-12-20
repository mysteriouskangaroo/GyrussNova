-- Focused RAM/register fixtures executing the rebuilt warning and shot code.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local frames,checks=0,0;local errors={};local phase='boot'
local function check(ok,s)checks=checks+1;if not ok then errors[#errors+1]=phase..': '..s end end
local function clear()
 for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
 for a=0x9b00,0x9b2f do mem:write_u8(a,0)end
 for a=0x9e00,0x9eaf do mem:write_u8(a,0)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9000,255);mem:write_u8(0x942b,3);mem:write_u8(0x942c,7);mem:write_u8(0x9669,1)
end
local function invoke(pc)
 mem:write_u8(0xc180,0);mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=pc;coroutine.yield()
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,string.format('return from%04X',pc))
end
local co=coroutine.create(function()
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 for _,c in ipairs({
  {name='asteroid independent',survival=0,asteroid=true,beam=false,attackers=false,chance=false},
  {name='beam independent',survival=0,asteroid=false,beam=true,attackers=false,chance=false},
  {name='survival attackers and both hazards',survival=1,asteroid=true,beam=true,attackers=true,chance=false},
  {name='chance preview uses same real-frame duration',survival=0,asteroid=false,beam=false,attackers=false,chance=true},
 })do
  phase=c.name;clear()
  mem:write_u8(0x91ae,c.chance and 51 or 0);mem:write_u8(0x942c,c.chance and 17 or 7)
  mem:write_u8(0x961f,c.survival);mem:write_u8(0x902e,255)
  mem:write_u8(0x915e,c.asteroid and 255 or 0);mem:write_u8(0x9e20,c.asteroid and 255 or 0)
  mem:write_u8(0x92be,c.beam and 255 or 0)
  if c.attackers then mem:write_u8(0x9010,255);mem:write_u8(0x9e00,255);mem:write_u8(0x9e10,255)end
  invoke(0x35ca);check(mem:read_u8(0x902e)==0,'only actual formation slots hold the native barrier')
  mem:write_u8(0x9b02,128);mem:write_u8(0x9b0e,3)
  mem:write_u16(0x9b10,0x85e0);mem:write_u8(0x9b19,0x74)
  cpu.state.AF.value=3*256;invoke(0x0464)
  check(mem:read_u8(0x91fe)==3 and mem:read_u8(0x9e98)==3,'kill count and unappeared count initialized separately')
  for member=1,3 do
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810;invoke(0x0461)
   check(cpu.state.IX.value==0x9010 and mem:read_u8(0x9e98)==3-member,'appearance preserves actor IX and retires one pending member')
   check(mem:read_u8(0x9b2c)==61,'actual appearance restarts one-second clock')
   if member<3 then
    for tick=1,65 do invoke(0x1136)end
    check(mem:read_u8(0x9b03)==0,'large launch gaps never publish before the last member appears')
   end
  end
  invoke(0x1136) -- Tail of the final member's own NMI.
  check(mem:read_u8(0x9b2c)==60,'same-frame tail consumes its initial tick')
  for tick=1,59 do
   invoke(0x1136)
   check(mem:read_u8(0x9b2c)==60-tick and mem:read_u8(0x9b03)==0,'one-second clock follows final appearance exactly')
  end
  invoke(0x1136)
  check(mem:read_u8(0x9b03)==2 and mem:read_u8(0x9b2c)==0,'cue published60 video frames after last appearance')
  for i=1,3 do invoke(0x1136);check(mem:read_u8(0x9b2c)==0,'zero countdown saturates')end
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810;invoke(0x0461)
  check(mem:read_u8(0x9b03)==2 and mem:read_u8(0x9e98)==0,'secondary appearance cannot erase queued next cue or underflow counter')
  check(mem:read_u8(0x915e)==(c.asteroid and 255 or 0)and mem:read_u8(0x92be)==(c.beam and 255 or 0),'warning does not alter hazard ownership')
  mem:write_u8(0x9000,0xf0);invoke(0x1136)
  check(mem:read_u8(0x9b03)==0 and mem:read_u8(0x9b02)==0,'death clears visible and queued cues before READY')
 end
 phase='rapid clear publishes with bonus and adds no launch wait'
 clear();mem:write_u8(0x9b02,128);mem:write_u8(0x9b0e,3);mem:write_u8(0x9b2c,55)
 mem:write_u16(0x9b10,0x85e0);mem:write_u8(0x9b19,0x74)
 invoke(0x55fe);check(mem:read_u8(0x9b2c)==1,'clear bonus advances pending warning')
 invoke(0x1136);check(mem:read_u8(0x9b03)==2,'cue visible at the bonus NMI tail')
 phase='cue can publish while formation slots remain occupied'
 clear();mem:write_u8(0x902e,255);mem:write_u8(0x9010,255)
 mem:write_u8(0x9b02,128);mem:write_u8(0x9b0e,3)
 mem:write_u16(0x9b10,0x85e0);mem:write_u8(0x9b19,0x74)
 invoke(0x1136)
 check(mem:read_u8(0x9b03)==2 and mem:read_u8(0x902e)==255,'preview precedes retirement without changing native barrier')
 phase='dedicated asteroid blocks wave-end transition and is cleaned on setup'
 clear();mem:write_u8(0x9400,1);mem:write_u8(0x918e,1);mem:write_u8(0x9e20,255)
 invoke(0x09a6);check(mem:read_u8(0x918e)==1,'wave cannot finish before dedicated asteroid retires')
 mem:write_u8(0x9e90,123);mem:write_u8(0x9e98,7)
 invoke(0x0e43)
 check(mem:read_u8(0x9e20)==0 and mem:read_u8(0x9e90)==0 and mem:read_u8(0x9e98)==0,'native setup cleans dedicated asteroid and pending appearance counter')
 phase='asteroid admits independently while all formation slots occupied'
 for _,population in ipairs({0,20})do for _,entry_flag in ipairs({0,255})do
  clear();mem:write_u8(0x914e,1);mem:write_u8(0x9605,population);mem:write_u8(0x902e,entry_flag);mem:write_u8(0x92be,255)
  mem:write_u8(0x9e37,12);mem:write_u8(0x9e38,24)
  for a=0x9010,0x90a0,16 do mem:write_u8(a,254)end
  for a=0x9858,0x985f do mem:write_u8(a,0x55)end
  invoke(0x4516)
  check(mem:read_u8(0x915e)==255 and mem:read_u8(0x9e20)==255,'dedicated asteroid appears independently')
  check(mem:read_u8(0x906e)>=12 and mem:read_u8(0x906e)<=24,'asteroid rolls its own next interval')
  for a=0x9010,0x90a0,16 do check(mem:read_u8(a)==254,'formation activity not overwritten')end
  for a=0x9858,0x985f do check(mem:read_u8(a)==0x55,'tenth formation picture preserved')end
  check(mem:read_u8(0x902e)==entry_flag,'asteroid does not modify formation barrier')
 end end
 phase='dedicated asteroid excluded from ordinary updater and shot collision'
 clear();mem:write_u8(0x9e20,255);mem:write_u8(0x9e2a,12)
 invoke(0x2339);check(mem:read_u8(0x922e)==0 and mem:read_u8(0x9e20)==255,'asteroid is not ordinary actor13')
 mem:write_u8(0x9e90,80);mem:write_u8(0x9e93,64)
 cpu.state.HL.value=0x4050;cpu.state.DE.value=0x0409
 invoke(0x5b53);check(mem:read_u8(0x9e20)==255,'single shots cannot convert asteroid into ordinary enemy')
 phase='dedicated asteroid retains native lethal collision'
 clear();mem:write_u8(0x914e,1);mem:write_u8(0x915e,255);mem:write_u8(0x9e20,255)
 mem:write_u8(0x9e90,43);mem:write_u8(0x9e93,64);mem:write_u8(0x9001,64)
 invoke(0x4516);check(mem:read_u8(0x9000)==0xf0,'native asteroid collision still kills ship')
 phase='chance and disabled-stage asteroid vetoes remain'
 for _,chance in ipairs({false,true})do
  clear();mem:write_u8(0x914e,chance and 1 or 0);mem:write_u8(0x91ae,chance and 51 or 0)
  invoke(0x4516);check(mem:read_u8(0x915e)==0 and mem:read_u8(0x9e20)==0,'native eligibility veto preserved')
 end
 phase='all regular parameter rows shoot; chance veto remains'
 for difficulty=0,17 do for _,dip in ipairs({0,3,4,7})do for parameter=0,2 do
  clear();mem:write_u8(0x960a,difficulty);mem:write_u8(0x9444,dip);mem:write_u8(0x900e,parameter)
  invoke(0x4171)
  check(mem:read_u8(0x908e)>0,'positive native bullet allowance')
  invoke(0x1686);check(mem:read_u8(0x939e)==1,'native firing window opens')
  mem:write_u8(0x9eaf,10);mem:write_u8(0x9001,32);mem:write_u8(0x9010,255)
  mem:write_u8(0x9810,160);mem:write_u8(0x9813,32);mem:write_u8(0x90be,0)
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
  invoke(0x2bb3);check(mem:read_u8(0x9330)==255,'real shot allocated across progression/DIP/parameter phase')
  mem:write_u8(0x9330,0);mem:write_u8(0x9e50,0);mem:write_u8(0x90be,0);mem:write_u8(0x91ae,51)
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
  invoke(0x2bb3);check(mem:read_u8(0x9330)==0,'chance stages still never shoot')
 end end end
 phase='native-speed actor keeps real-frame fire for all Fire presets'
 local opportunities,expected_frame=0,0
 local fire_tap=mem:install_read_tap(0x2bb6,0x2bb6,'native-speed-real-fire',function()
  if cpu.state.PC.value~=0x2bb6 and cpu.state.PC.value~=0x2bb7 then return end
  opportunities=opportunities+1
  check((cpu.state.AF.value>>8)==expected_frame,'native fast-path fire sees the real video frame')
 end)
 for _,profile in ipairs({0,16,32,48})do
  clear();mem:write_u8(0x9b2d,profile)
  for frame=0,127 do
   expected_frame=frame;mem:write_u8(0x9400,frame);invoke(0x4f80)
   mem:write_u8(0x9010,255);mem:write_u8(0x9014,0);mem:write_u8(0x901a,1)
   mem:write_u8(0x9017,200);mem:write_u8(0x9011,64)
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   local before=opportunities;invoke(0x2518)
   check(opportunities==before+1,'exactly one enemy fire opportunity per native actor update')
   check(mem:read_u8(0x9400)==frame and mem:read_u8(0x9e41)==0,'native fast path preserves real frame and final-subtick flag')
  end
 end
 fire_tap:remove()

end)
emu.register_frame_done(function()
 frames=frames+1;if frames<700 then return end
 local ok,e=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(e)end
 if not ok or coroutine.status(co)=='dead'then
  local f=assert(io.open('result.json','w'));f:write(string.format('{"passed":%s,"frames":%d,"checks":%d,"errors":[',tostring(#errors==0),frames,checks))
  for i,s in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',s))end
  f:write(']}');f:close();m:exit()
 end
end)
