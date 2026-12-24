-- The CPU, not the fixture, updates parked coordinates. Exercise the complete
-- mover update before shooting; travelling shots keep their launch bearing.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_HOVER_CONFIG')))
local frames,cases,checks,hits,misses,missed_hits,commits=0,0,0,0,0,0,0
local errors={};local phase='boot';local commit_mode=false
local function rb(a)return mem:read_u8(a)end
local function wb(a,v)mem:write_u8(a,v&255)end
local function check(v,s)checks=checks+1;if not v and #errors<30 then errors[#errors+1]=phase..': '..s end end
local tap=mem:install_read_tap(0x05f4,0x05f4,'hover-score-commit',function()
 if commit_mode and(cpu.state.PC.value==0x05f4 or cpu.state.PC.value==0x05f5)then
  cpu.state.PC.value=0x9fa0;cpu.state.SP.value=0x9ff2;commits=commits+1
 end
end)
local function invoke(pc)
 wb(0xc000,0);wb(0xc180,0);wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state.SP.value=0x9ff0;cpu.state.PC.value=pc
 coroutine.yield();assert(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,'hover fixture return')
end
local function clear(c)
 for a=0x9000,0x99ff do if a<0x9680 or a>=0x9780 then wb(a,0)end end
 for a=0x9e00,0x9eaf do wb(a,0)end
 for a=0x9b00,0x9b39 do wb(a,0)end
 for a=0x9500,0x953f do wb(a,255)end
 wb(0x9669,1);wb(0x9000,255);wb(0x9001,192);wb(0x942b,3);wb(0x942c,7)
 wb(0x9601,36);wb(0x960e,1);wb(0x91fe,6)
 wb(0x9475,c.angle);wb(0x9476,c.radial);wb(0x923e,c.counter);wb(0x9400,c.frame)
 -- One real entering mover alongside the parked target: exercises the native
 -- fast dispatch and caller continuation, rather than calling collision alone.
 wb(0x9010,255);wb(0x9011,64);wb(0x9012,121);wb(0x9013,179)
 wb(0x9017,200);wb(0x901a,1);wb(0x9810,145);wb(0x9813,67)
 wb(0x9eaf,10)
end
local co=coroutine.create(function()
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 for index,c in ipairs(cfg.cases)do
  cases=index;phase=string.format('%s/id%d/frame%d/double%s/offset%d/radial%d',c.mode,c.identity,c.frame,tostring(c.double),c.offset,c.radial_offset or 0)
  clear(c);local actor=0x90b0+16*c.identity;local view=0x9860+4*c.identity
  wb(actor,255);wb(actor+9,c.identity);cpu.state.IX.value=actor;invoke(0x50ed)
  -- Produce the pre-shot view using an actual full update. To test a frame's
  -- displayed state, start its oscillator one update earlier.
  wb(0x9400,c.frame-1);wb(0x923e,c.counter-1)
  local ad=rb(0x241b+(((c.frame-1)&255)>>1&31))
  local rd=rb(0x243b+((c.counter>>1)&31))
  wb(0x9475,c.angle-ad);wb(0x9476,c.radial-rd);invoke(0x22f3)
  wb(0x9400,c.frame)
  check(rb(view)==((rb(actor+13)+c.radial)&255)and rb(view+3)==((rb(actor+12)+c.angle)&255),'native hovering coordinates')
  local aim=c.mode=='displayed'and((rb(view+3)+c.offset)&255)or c.aim
  wb(0x9300,c.double and 254 or 255);wb(0x9900,c.mode=='displayed'and(rb(view)+(c.radial_offset or 0))or c.start)
  wb(0x9903,aim);wb(0x9904,rb(0x9900));wb(0x9907,aim+6)
  if c.double then wb(0x930e,1)end
  local hit=false
  if c.mode=='displayed'then
   -- Both player-shot phases are covered by the selected frames; force the
   -- dispatcher to its player-shot branch without changing target coordinates.
   wb(0x9400,c.frame&254);invoke(0x590e);hit=rb(actor)==0xf0
  else
   -- Same relevant ordering as08B3: collision, native projectile movement,
   -- complete enemy update. RAM trampoline belongs only to this fixture.
   for i,v in ipairs({0xcd,0x0e,0x59,0xcd,0x4a,0x20,0xcd,0xf3,0x22,0xc9})do wb(0x9fb0+i-1,v)end
   for tick=0,47 do
    wb(0x9400,c.frame+tick);invoke(0x9fb0)
    if rb(actor)==0xf0 or(rb(actor)>0 and rb(actor)<0xfe)then hit=true;break end
    if rb(0x9300)==0 then break end
   end
  end
  if c.pixel_match or (c.offset==0 and not c.radial_offset) then
   if hit then hits=hits+1 else missed_hits=missed_hits+1 end
   check(hit,'shot through visible hovering enemy missed')
   if hit then
    check(rb(0x9300)~=255 and rb(0x9300)~=254 and rb(0x9900)==0,'one consumed volley')
    check(rb(0x9432)==2,'one parked score packet')
    commit_mode=true;while rb(0x9433)~=rb(0x9432)do invoke(0x05f7)end;commit_mode=false
    check(rb(0x9b30)==0x50 and rb(0x9b31)==0,'actual50-point score commit')
    check(rb(0x91fe)==6,'parked kill must not advance formation bonus')
   end
  else
   misses=misses+1;check(not hit and rb(actor)==255,'angular/radial miss incorrectly killed parked target')
  end
 end
 phase='done'
end)
emu.register_frame_done(function()
 assert(tap);frames=frames+1;if frames<700 then return end
 local ok,e=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(e)end
 if not ok or coroutine.status(co)=='dead'then
  local f=assert(io.open('result.json','w'));f:write(string.format('{"passed":%s,"cases":%d,"checks":%d,"hits":%d,"misses":%d,"missed_hits":%d,"commits":%d,"errors":[',tostring(ok and #errors==0),cases,checks,hits,misses,missed_hits,commits))
  for i,s in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',s))end
  f:write(']}');f:close();m:exit()
 end
end)
