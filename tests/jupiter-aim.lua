-- Isolate the crossing from parked blockers. Use the real warning repaint,
-- launch, 32 projectile steps and collision routines. The test supplies
-- the target pose from the native geometry model and controls shot timing.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local cases=dofile(assert(os.getenv("GYRUSS_AIM_CONFIG")))
local frames,hits=0,0
local function w(a,v)mem:write_u8(a,v)end
local function r(a)return mem:read_u8(a)end
local function invoke(pc)
 w(0xc180,0);w(0xc000,0)
 w(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state.SP.value=0x9ff0;cpu.state.PC.value=pc
 coroutine.yield()
 assert(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,"fixture did not return")
end
local co=coroutine.create(function()
 -- CALL 204A repeatedly, preserving the fixture loop counter.
 for i,v in ipairs({0x06,32,0xc5,0xcd,0x4a,0x20,0xc1,0x10,0xf9,0xc9})do w(0x9fa3+i-1,v)end
 for n,c in ipairs(cases)do
  for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then w(a,0)end end
  for a=0x9500,0x953f do w(a,255)end
  for a=0x9e00,0x9eaf do w(a,0)end
  w(0x9000,255);w(0x9001,c.player);w(0x942b,3);w(0x942c,7);w(0x9669,1)
  w(0x9b03,2);w(0x9b0b,c.aim)
  mem:write_u16(0x9b10,0x860e);mem:write_u16(0x9b15,0x85ee)
  w(0x9b14,6);w(0x9b19,26)
  w(0x9400,7)
  invoke(0x0280)
  assert(r(0x820e)==0x2f and r(0x81ee)==0x2f,"aim changed gold pulse")
  w(0xa7fd,0);w(0x942f,16);cpu.state.AF.value=1;cpu.state.DE.value=0xa000
  invoke(0x1f30)
  assert(r(0x9900)==45 and r(0x9903)==c.player,"launch")
  -- The projectile is active and the player is still aimed at the crossing.
  w(0x9400,8)
  invoke(0x0280)
  assert(r(0x820e)==0x21 and r(0x81ee)==0x21,"fire changed gold pulse")
  invoke(0x9fa3)
  assert(r(0x9900)==205 and r(0x9903)==c.player,"flight")
  w(0x9010,255);w(0x901a,1);w(0x9810,c.radius);w(0x9813,c.target);w(0x9400,2)
  invoke(0x590e)
  assert(r(0x9010)==0xf0 and r(0x9900)==0,"miss "..n)
  hits=hits+1
 end
end)
emu.register_frame_done(function()
 frames=frames+1;if frames<700 then return end
 local ok,msg=coroutine.resume(co)
 if not ok or coroutine.status(co)=="dead" then
  local f=assert(io.open("result.json","w"))
  f:write(string.format('{"passed":%s,"hits":%d,"message":%q}',tostring(ok),hits,msg or ""));f:close();m:exit()
 end
end)
