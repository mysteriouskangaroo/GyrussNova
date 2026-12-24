-- Time-stepped collision fixtures: packaged590E and real204A shot motion.
-- Targets follow declared straight radial paths; no forced hits or shot jumps.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_COLLISION_MOTION_CONFIG')))
local frames,index,checks,hits,misses=0,0,0,0,0;local errors={};local phase='boot'
local function check(v,s)checks=checks+1;if not v and #errors<30 then errors[#errors+1]=phase..': '..s end end
local function invoke(pc)
 mem:write_u8(0xc180,0);mem:write_u8(0xc000,0)
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.PC.value=pc;cpu.state.SP.value=0x9ff0;coroutine.yield()
 assert(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,'motion fixture return')
end
local co=coroutine.create(function()
 for n,c in ipairs(cfg.cases)do
  index=n;phase=c.name
  for a=0x9000,0x99ff do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
  for a=0x9e00,0x9eaf do mem:write_u8(a,0)end
  for a=0x9500,0x953f do mem:write_u8(a,255)end
  mem:write_u8(0x9669,1);mem:write_u8(0x9000,255);mem:write_u8(0x9001,192)
  mem:write_u8(0x942b,3);mem:write_u8(0x942c,7)
  mem:write_u8(0x9476,c.ring_offset or 0)
  local actor=c.actor;local output=c.output;local shot=0x9300+c.slot*16;local view=0x9900+c.slot*8
  mem:write_u8(actor,255);mem:write_u8(actor+9,c.id);mem:write_u8(actor+10,3)
  mem:write_u8(output,c.radius);mem:write_u8(output+3,64)
  mem:write_u8(shot,c.double and 254 or 255);mem:write_u8(view,40);mem:write_u8(view+3,(64+c.offset)%256)
  if c.double then mem:write_u8(0x930e,1);mem:write_u8(view+4,40);mem:write_u8(view+7,(70+c.offset)%256)end
  local hit=false;local crossed=false
  for tick=0,47 do
   local target=c.radius+c.speed*tick
   if target<32 or target>250 then break end
   mem:write_u8(output,target);mem:write_u8(0x9400,c.phase+tick)
   local radius=mem:read_u8(view)
   if radius>=target then crossed=true end
   invoke(0x590e)
   if mem:read_u8(actor)==0xf0 then hit=true;break end
   if mem:read_u8(shot)==0 then break end
   invoke(0x204a)
  end
  if c.offset==0 or c.expect_hit then check(hit,'on-ray target missed during real shot traversal');if hit then hits=hits+1 end
  else check(not hit,'angular near miss became a hit');misses=misses+1 end
  if hit then check(mem:read_u8(shot)~=255 and mem:read_u8(shot)~=254 and mem:read_u8(view)==0,'hit consumes projectile once')end
 end
end)
emu.register_frame_done(function()
 frames=frames+1;if frames<700 then return end
 local ok,e=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(e)end
 if not ok or coroutine.status(co)=='dead'then
  local f=assert(io.open('result.json','w'));f:write(string.format('{"passed":%s,"cases":%d,"checks":%d,"hits":%d,"misses":%d,"errors":[',tostring(ok and #errors==0),index,checks,hits,misses))
  for i,s in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',s))end
  f:write(']}');f:close();m:exit()
 end
end)
