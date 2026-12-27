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
 -- Multiple nose contacts used to restart the full volley scan. A stale
 -- native view and an incoming actor must not hide a private attacker.
 local passes=0
 local counter=mem:install_read_tap(0x59d7,0x59d7,"contact-volley-pass",function()
  local pc=cpu.state.PC.value
  if pc==0x59d7 or pc==0x59d8 then passes=passes+1 end
 end)
 for _,kind in ipairs({"miss","ordinary","armor","second","two-shots"})do
  phase="crowded nose/"..kind
  for a=0x9000,0x99ff do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
  for a=0x9e00,0x9eaf do mem:write_u8(a,0)end
  for a=0x9500,0x953f do mem:write_u8(a,255)end
  mem:write_u8(0x9669,1);mem:write_u8(0x9000,255);mem:write_u8(0x9001,255)
  mem:write_u8(0x942b,3);mem:write_u8(0x942c,7);mem:write_u8(0x9400,1)
  for i=0,9 do
   mem:write_u8(0x9810+i*8,45);mem:write_u8(0x9813+i*8,255)
  end
  -- Incoming actor overlaps the ship but lies outside the shot angle.
  mem:write_u8(0x9020,255);mem:write_u8(0x902a,1);mem:write_u8(0x981b,6)
  for i=0,1 do
   if i==0 or kind=="second" or kind=="two-shots" then
    mem:write_u8(0x9e00+i*16,255);mem:write_u8(0x9e0a+i*16,3)
    mem:write_u8(0x9e09+i*16,i+1)
    mem:write_u8(0x9e80+i*8,45);mem:write_u8(0x9e83+i*8,0)
   end
  end
  if kind=="armor" then mem:write_u8(0x9782,0x81)end
  for i=0,(kind=="two-shots" and 1 or 0)do
   mem:write_u8(0x9300+i*16,255);mem:write_u8(0x9900+i*8,45)
   mem:write_u8(0x9903+i*8,kind=="miss" and 80 or 0)
  end
  passes=0
  invoke(0x590e)
  check(passes==1,"expected exactly one complete projectile scan")
  local saved=kind=="ordinary" or kind=="two-shots"
  check(mem:read_u8(0x9000)==(saved and 255 or 240),"wrong survival result")
  check(mem:read_u8(0x9020)==255,"incoming actor changed")
  check(mem:read_u8(0x9900)==(kind=="miss" and 45 or 0),"projectile consumption")
  if kind=="armor" then check(mem:read_u8(0x9782)==0x80,"one armor layer")end
  if kind=="two-shots" then check(mem:read_u8(0x9908)==0 and mem:read_u8(0x9e10)==240,"second volley")end
 end
 counter:remove()
 -- Run actual allocation + first 5-unit advance before the contact pass.
 -- Test aligned unarmored attackers, and prove a ram without a shot
 -- still kills the ship. Include both banks of actors and angle wrap.
 for _,private in ipairs({false,true})do
  for _,double in ipairs({false,true})do
   for _,angle in ipairs({0,64,255})do
    for _,radius in ipairs({40,45,48,50})do
     for parity=0,1 do
      for _,fire in ipairs({false,true})do
       phase=string.format("nose/private=%s/double=%s/angle=%d/r=%d/parity=%d/fire=%s",private,double,angle,radius,parity,fire)
       for a=0x9000,0x99ff do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
       for a=0x9e00,0x9eaf do mem:write_u8(a,0)end
       for a=0x9500,0x953f do mem:write_u8(a,255)end
       local actor=private and 0x9e00 or 0x9010
       local output=private and 0x9e80 or 0x9810
       mem:write_u8(actor,255);mem:write_u8(actor+10,3)
       mem:write_u8(output,radius);mem:write_u8(output+3,angle)
       mem:write_u8(0x9000,255);mem:write_u8(0x9001,angle)
       mem:write_u8(0x942b,3);mem:write_u8(0x942c,7);mem:write_u8(0x9669,1)
       mem:write_u8(0xa7fd,0);mem:write_u8(0x930e,double and 1 or 0)
       mem:write_u8(0x942f,fire and 16 or 0)
       cpu.state.AF.value=1;cpu.state.DE.value=0xa000
       invoke(0x1f30)
       check(mem:read_u8(0x9900)==(fire and 45 or 0),"first logical radius")
       mem:write_u8(0x9400,parity)
       invoke(0x590e)
       if fire and parity==1 and radius>48 then
        -- Just beyond contact. Next frame is the regular projectile pass.
        invoke(0x204a);mem:write_u8(0x9400,2);invoke(0x590e)
       end
       if fire then
        check(mem:read_u8(actor)==0xf0 and mem:read_u8(0x9000)==255,"missed point-blank save")
        check(mem:read_u8(0x9900)==0,"shot still active")
       elseif parity==1 and radius<=48 then
        check(mem:read_u8(0x9000)==0xf0,"unopposed contact must kill")
       end
      end
     end
    end
   end
  end
 end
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
