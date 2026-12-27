-- Focused RAM/register fixtures executing the rebuilt warning and shot code.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local lifetime=240
local frames,checks=0,0;local errors={};local phase='boot'
local function check(ok,s)checks=checks+1;if not ok then errors[#errors+1]=phase..': '..s end end
-- Prequeue the two five-ship streams at their native RAM destination.
local function queue_first_batch()
 mem:write_u8(0x97d0,10)
 for i=0,9 do
  local p=0x97d1+3*i
  mem:write_u8(p,i<5 and 0xd0 or 0xb0)
  mem:write_u8(p+1,i<5 and 0 or 128)
  mem:write_u8(p+2,(i<5 and 1 or 8)+14*(i%5))
 end
 mem:write_u16(0x9b0c,0x97d1)
end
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
  {name='chance preview uses penultimate trigger and capped lifetime',survival=0,asteroid=false,beam=false,attackers=false,chance=true},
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
  mem:write_u8(0x9b05,c.beam and 2 or 0)
  mem:write_u16(0x9b1a,0x85a0);mem:write_u8(0x9b23,0x9a)
  queue_first_batch()
  local base=c.survival==1 and 0x9030 or 0x9010
  mem:write_u8(0x902e,255);mem:write_u8(base,255)
  cpu.state.AF.value=3*256;invoke(0x0464)
  invoke(0x335d)
  invoke(0x1136)
  check(mem:read_u8(0x9b03)==0 and mem:read_u8(0x9b2c)==0,'no lifetime before penultimate appearance')
  for member=1,2 do
   cpu.state.IX.value=base;cpu.state.IY.value=0x9810+(base-0x9010)//2;invoke(0x0461)
   check(mem:read_u8(0x9e98)==3-member,'actual appearance retires one pending member')
   if member==1 then
    for tick=1,65 do invoke(0x1136)end
    check(mem:read_u8(0x9b03)==0 and mem:read_u8(0x9b2c)==0,'launch gaps cannot start the lifetime before the penultimate enemy')
   end
  end
  invoke(0x1136)
  local count=c.beam and 4 or 2
  check(mem:read_u8(0x9b03)==count and mem:read_u8(0x9b2c)==lifetime and mem:read_u8(0x9b0e)==2,'penultimate appearance draws all streams and starts one shared lifetime')
  check(mem:read_u8(base)==255 and mem:read_u8(0x902e)==255,'warning overlaps an active preceding cohort')
  local cells={}
  for i=0,count-1 do local p=0x9b10+i*5
   cells[#cells+1]={a=mem:read_u16(p),tile=mem:read_u8(p+2),color=mem:read_u8(p+3)}
  end
  local pointer=mem:read_u16(0x9b0c);local rotation=mem:read_u8(0x9b00)
  invoke(0x55fe)
  check(mem:read_u8(0x9b2c)==lifetime,'bonus events cannot restart or extend an already-visible cue')
  cpu.state.IX.value=base;cpu.state.IY.value=0x9810+(base-0x9010)//2;invoke(0x0461)
  check(mem:read_u8(0x9e98)==0 and mem:read_u8(0x9b2c)==lifetime,'last appearance cannot restart the lifetime')
  for tick=1,lifetime-1 do
   invoke(0x1136)
   invoke(0x3530)
   check(mem:read_u8(0x9b2c)==lifetime-tick and mem:read_u8(0x9b03)==count,'all warning parts share one update lifetime')
   check(mem:read_u8(0x960d)==0,'the native occupied-slot barrier is still respected')
  end
  invoke(0x1136)
  check(mem:read_u8(0x9b03)==0 and mem:read_u8(0x9b2c)==0,'all streams disappear on the final update')
  check(mem:read_u8(0x9b02)==128 and mem:read_u8(0x9b0e)==2,'expiry retains the queued formation and remembers this preview was already shown')
  for _,cell in ipairs(cells)do
   check(mem:read_u8(cell.a)==cell.tile and mem:read_u8(cell.a-1024)==cell.color,'expiry restores tile and color without gold residue')
  end
  for i=1,20 do invoke(0x1136)end
  check(mem:read_u8(0x9b03)==0 and mem:read_u8(0x9b2c)==0 and mem:read_u16(0x9b0c)==pointer and mem:read_u8(0x9b00)==rotation,'expired preview never reappears or rerolls while the last enemy lingers')
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810;invoke(0x0461)
  check(mem:read_u8(0x9b03)==0 and cpu.state.IX.value==0x9010 and mem:read_u8(0x9b2c)==0,'secondary appearance cannot restart an expired preview')
  -- Survival's two center attackers are deliberately outside the six-slot barrier.
  for actor=base,base+(c.survival==1 and 5 or 9)*16,16 do mem:write_u8(actor,0)end
  invoke(0x3530) -- Native barrier retirement, unchanged one-frame boundary.
  invoke(0x3530)
  check(mem:read_u8(0x960d)==1 and mem:read_u8(0x9b02)==0,'elapsed warning admits exactly the next native group')
  check(mem:read_u8(0x915e)==(c.asteroid and 255 or 0)and mem:read_u8(0x92be)==(c.beam and 255 or 0),'warning does not alter hazard ownership')
  mem:write_u8(0x9000,0xf0);invoke(0x1136)
  check(mem:read_u8(0x9b03)==0 and mem:read_u8(0x9b02)==0,'death clears visible and queued cues before READY')
 end
 phase='fast clear publishes immediately and native entry removes the cue early'
 clear();mem:write_u8(0x9b02,128);mem:write_u8(0x9b0e,3);mem:write_u8(0x9e98,0)
 mem:write_u16(0x9b10,0x85e0);mem:write_u8(0x9b19,0x74)
 invoke(0x55fe)
 invoke(0x1136);check(mem:read_u8(0x9b03)==2,'cue visible at the bonus NMI tail')
 check(mem:read_u8(0x9b2c)==lifetime,'lifetime begins when drawn, not when queued or cleared')
 queue_first_batch();invoke(0x3530)
 check(mem:read_u8(0x960d)==1 and mem:read_u8(0x9b02)==0,'rapid-clear group allocated')
 -- Service the warning loop between allocation and actual appearance.
 for tick=1,5 do
  invoke(0x1136)
  check(mem:read_u8(0x9b03)==2 and mem:read_u8(0x9b0e)==2,'allocated group retains its warning')
  check(mem:read_u8(0x9b2c)==lifetime-tick,'allocation does not restart the timer')
  check(mem:read_u8(0x85e0)==mem:read_u8(0x9b14) and mem:read_u8(0x85c0)==0x74,'both tiles stay visible')
 end
 cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810;invoke(0x0461)
 check(mem:read_u8(0x9b03)==0 and mem:read_u8(0x9b0e)==0,'next formation appearance removes a cue before its maximum lifetime')
 phase='deferred geometry starts its lifetime only after complete publication'
 clear();mem:write_u8(0x9b02,128);mem:write_u8(0x9b0e,1);mem:write_u8(0x9e98,1);queue_first_batch()
 mem:write_u16(0x9b10,0x85e0);mem:write_u8(0x9b19,0x74)
 invoke(0x55fe);invoke(0x5552)
 check(mem:read_u8(0x9b2c)==0 and mem:read_u8(0x960d)==0,'geometry calculation does not consume visible lifetime')
 mem:write_u8(0x9b0e,3);invoke(0x565a)
 check(mem:read_u8(0x9b2c)==lifetime and mem:read_u8(0x9b03)==2,'late geometry receives a full capped lifetime')
 invoke(0x3530)
 check(mem:read_u8(0x960d)==1,'late geometry publishes immediately without a121-frame hold')
 phase='native launch cadence is independent of every warning-clock state'
 for _,clock in ipairs({0,42,121,lifetime,254,255})do
  clear();mem:write_u8(0x9b02,128);mem:write_u8(0x9b0e,3);queue_first_batch()
  mem:write_u8(0x9b2c,clock);invoke(0x3530)
  check(mem:read_u8(0x960d)==1,'no warning-clock value can delay native allocation')
 end
 phase='ordinary cue publishes while formation slots remain occupied'
 clear();mem:write_u8(0x902e,255);mem:write_u8(0x9010,255)
 mem:write_u8(0x9b02,128);mem:write_u8(0x9b0e,3)
 mem:write_u16(0x9b10,0x85e0);mem:write_u8(0x9b19,0x74)
 invoke(0x1136)
 check(mem:read_u8(0x9b03)==2 and mem:read_u8(0x902e)==255,'warning starts independently of native cohort retirement')
 phase='post-final-group native dispatch is not gated by a nonexistent preview'
 clear();mem:write_u8(0x960d,4);invoke(0x3530)
 check(mem:read_u8(0x9601)==0,'native post-entry continuation still executes')
 phase='dedicated asteroid blocks wave-end transition and is cleaned on setup'
 clear();mem:write_u8(0x9400,1);mem:write_u8(0x918e,1);mem:write_u8(0x9e20,255)
 invoke(0x09a6);check(mem:read_u8(0x918e)==1,'wave cannot finish before dedicated asteroid retires')
 mem:write_u8(0x9e90,123);mem:write_u8(0x9e98,7)
 invoke(0x0e43)
 check(mem:read_u8(0x9e20)==0 and mem:read_u8(0x9e90)==0 and mem:read_u8(0x9e98)==0,'native setup cleans hazards and appearance count')
 mem:write_u8(0x9b2c,254);invoke(0x335d)
 check(mem:read_u8(0x9b2c)==0,'first regular queue clears an interrupted cohort clock')
 mem:write_u8(0x91ae,51);mem:write_u8(0x9e98,10);mem:write_u8(0x9b2c,254);invoke(0x335d)
 check(mem:read_u8(0x9b2c)==0,'chance queue previews early even while launches remain')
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
 for difficulty=0,17 do for dip=0,7 do for parameter=0,2 do
  clear();mem:write_u8(0x960a,difficulty);mem:write_u8(0x9444,dip);mem:write_u8(0x900e,parameter)
  invoke(0x4171)
  check(mem:read_u8(0x908e)>0,'positive native bullet allowance')
  invoke(0x1686);check(mem:read_u8(0x939e)==1,'native firing window opens')
  check(mem:read_u8(0x90ee)==mem:read_u8(0x90ae)+4*dip-12,'enabled duration without overflow')
  mem:write_u8(0x9eaf,10);mem:write_u8(0x9001,32);mem:write_u8(0x9010,255)
  mem:write_u8(0x9810,160);mem:write_u8(0x9813,32);mem:write_u8(0x90be,0)
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
  invoke(0x2bb3);check(mem:read_u8(0x9330)==255,'real shot allocated across progression/DIP/parameter phase')
  mem:write_u8(0x9330,0);mem:write_u8(0x9e50,0);mem:write_u8(0x90be,0);mem:write_u8(0x91ae,51)
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
  invoke(0x2bb3);check(mem:read_u8(0x9330)==0,'chance stages still never shoot')
  mem:write_u8(0x91ae,0);mem:write_u8(0x90ee,1);invoke(0x1686)
  check(mem:read_u8(0x937e)==mem:read_u8(0x90de)+12-4*dip,'disabled duration without underflow')
 end end end
 phase='native-speed actor keeps real-frame fire for all Fire presets'
 local opportunities,expected_frame=0,0
 local gate=mem:read_u8(0x26e9)==0x3a and 0x0bc8 or 0x2bb6
 local fire_tap=mem:install_read_tap(gate,gate,'native-speed-real-fire',function()
  if cpu.state.PC.value~=gate and cpu.state.PC.value~=gate+1 then return end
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
