-- Integration fixture: at the end of entry on three regular waves, remove
-- ordinary actors to leave0/1/2. No ROM writes, scoring changes or shipping
-- dependency. Native code must then spawn orbs and finish each wave normally.
local cpu=manager.machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local taps={};local frames=0
local seeds,spawned,completed,errors={},{},{},{}
local target=assert(tonumber(os.getenv("GYRUSS_REMAINING_ENEMIES")))
local after_death=os.getenv("GYRUSS_ORB_RESPAWN")=="1"
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function readtap(addr,name,fn)
 taps[#taps+1]=mem:install_read_tap(addr,addr,name,function(a,d,m)
  local pc=cpu.state["PC"].value;if pc==addr or pc==addr+1 then fn()end
 end)
end
readtap(0x2305,"rapid-clear-fixture",function()
 if #seeds>=1 or mem:read_u8(0x9669)==0 or mem:read_u8(0x9000)~=255 or mem:read_u8(0x91ae)~=0 or mem:read_u8(0x9601)~=0 or mem:read_u8(0x960e)~=0 or mem:read_u8(0x924e)~=0 then return end
 if mem:read_u8(0x915e)~=0 or mem:read_u8(0x92be)~=0 or (mem:read_u8(0x961d)&192)~=(after_death and 128 or 0) then return end
 local wave=mem:read_u8(0x9609)
 for _,s in ipairs(seeds)do if s.wave==wave then return end end
 if mem:read_u8(0x9605)<target then return end
 local want=target;local kept,primary=0,0
 for p=0x9010,0x92e0,16 do
  if kept<want and mem:read_u8(p)~=0 then
   kept=kept+1;if p<0x90b0 then primary=primary+1 end
  else
   mem:write_u8(p,0)
   if p<0x90b0 then
    local shadow=0x9810+(p-0x9010)//2;mem:write_u8(shadow,0);mem:write_u8(shadow+4,0)
   else mem:write_u8(0x9860+(p-0x90b0)//4,0)end
  end
 end
 if kept~=want then fail("fixture could not leave requested enemy count")end
 mem:write_u8(0x9605,kept);mem:write_u8(0x922e,kept);mem:write_u8(0x913e,primary)
 seeds[#seeds+1]={wave=wave,remaining=kept,frame=frames}
end)
readtap(0x3508,"rapid-clear-orbs-spawned",function()
 if mem:read_u8(0x9669)==0 or mem:read_u8(0x91ae)~=0 then return end
 local wave=mem:read_u8(0x9609)
 for _,s in ipairs(seeds)do if s.wave==wave then
  if after_death and (mem:read_u8(0x961d)~=128 or mem:read_u8(0x900f)~=1 or
       mem:read_u8(0x930e)~=0 or mem:read_u8(0x9089)~=1 or mem:read_u8(0x9087)~=1)then
   fail("missing first-respawn power-up orb")
  end
  spawned[wave]=(spawned[wave]or 0)+1
 end end
end)
taps[#taps+1]=mem:install_write_tap(0x9609,0x9609,"rapid-clear-completion",function(a,d,m)
 if cpu.state["PC"].value~=0x0dcb or mem:read_u8(0x9669)==0 then return end
 local wave=(d-1)%256
 for _,s in ipairs(seeds)do if s.wave==wave then
  if(spawned[wave]or 0)==0 then fail("rapid-clear wave advanced before orbs")end
  completed[wave]=true
 end end
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if frames%60==0 then
  local n=0;for _ in pairs(completed)do n=n+1 end
  local f=assert(io.open("guaranteed-observer.json","w"))
  f:write(string.format('{"valid":%s,"completed_seeded_waves":%d,"fixtures":[',tostring(#errors==0),n))
  for i,s in ipairs(seeds)do
   if i>1 then f:write(',')end
   f:write(string.format('{"wave":%d,"remaining_enemies":%d,"seed_frame":%d,"after_death":%s,"orb_groups":%d,"completed":%s}',s.wave,s.remaining,s.frame,tostring(after_death),spawned[s.wave]or 0,tostring(completed[s.wave]or false)))
  end
  f:write('],"errors":[');for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write('"'..e..'"')end
  f:write(']}\n');f:close()
 end
end)
dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))
