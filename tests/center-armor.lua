-- Exact-package Z80 fixtures. Only set up RAM, registers and the return trap.
local m=manager.machine
local cpu=m.devices[':maincpu']
local mem=cpu.spaces.program
local frame,checks,phase=0,0,'boot'
local function rb(a)return mem:read_u8(a)end
local function wb(a,x)mem:write_u8(a,x&255)end
local function check(ok,what)
 checks=checks+1
 assert(ok,phase..' '..what)
end
local function invoke(a)
 wb(0xc000,0);wb(0xc180,0)
 wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=a
 coroutine.yield()
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,'return')
end
local function clear()
 for a=0x9000,0x99ff do if a<0x9680 or a>=0x9780 then wb(a,0)end end
 for a=0x9e00,0x9eaf do wb(a,0)end
 for a=0x9500,0x953f do wb(a,255)end
 wb(0x9669,1);wb(0x9000,255);wb(0x9601,36);wb(0x91fe,6)
end
local function select_actor(actor,view)
 cpu.state.IX.value=actor;cpu.state.IY.value=view
end
local function shoot(view,n,pair)
 local a,v=0x9300+n*16,0x9900+n*8
 wb(a,pair and 254 or 255);wb(v,rb(view));wb(v+3,rb(view+3))
 if pair then wb(v+4,rb(view));wb(v+7,rb(view+3)+6)end
 invoke(0x590e)
 check(rb(a)<254 and rb(v)==0 and rb(v+4)==0,'consumed volley')
end
local co=coroutine.create(function()
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 -- Drive the actual PRNG to either side of each compiled threshold.
 for _,stage in ipairs({0,23,24,47,48,71,72,239,240,255})do
  local limit=rb(0x3e76+stage//24)
  for _,sample in ipairs({0,127,128,191,192,255})do
   phase='seed stage '..stage..' sample '..sample
   clear();wb(0x9609,stage);wb(0x9400,sample);wb(0x9780,1)
   invoke(0x39f7)
   for id=0,11 do
    local green=limit==255 or sample<limit
    local view=0x9860+4*id
    check(rb(0x9780+id*2)==(green and 255 or 1),'roll '..id)
    check(rb(view+1)~=0 and rb(view+2)&15==(green and 13 or 4),'initial art')
   end
  end
 end
 for _,actor in ipairs({0x90b0,0x9010,0x9e00})do
  for n=0,2 do for _,pair in ipairs({false,true})do
   phase=string.format('actor %04x volley %d twin %s',actor,n,tostring(pair))
   clear()
   local parked=actor==0x90b0
   local view=parked and 0x9860 or actor==0x9010 and 0x9810 or 0x9e80
   wb(actor,255);wb(actor+9,0);wb(actor+10,parked and 0 or 4)
   wb(view,parked and 240 or 128);wb(view+3,64)
   wb(0x9780,255);wb(0x9781,255)
   select_actor(actor,view);invoke(parked and 0x30db or 0x2d81)
   check(rb(view+2)&15==13,'green')
   shoot(view,n,pair)
   check(rb(actor)==255 and rb(0x9780)==1,'first hit')
   check(rb(view+2)&15==4 and (parked or rb(view+6)==rb(view+2)),'immediate damage tint')
   check(rb(0x9781)==255 and rb(0x9432)==0 and rb(0x91fe)==6,'no award or P2 damage')
   select_actor(actor,view);invoke(parked and 0x30db or 0x2d81)
   check(rb(view+2)&15==4,'native tint')
   shoot(view,n,pair)
   check(rb(actor)==240 and rb(0x9432)==2 and rb(0x9500)==4 and rb(0x9501)==(parked and 1 or 2),'single award')
  end end
 end
 for _,player in ipairs({0,1})do
  for _,id in ipairs({0,15,24,35})do
   phase='landing P'..(player+1)..' id '..id
   clear();wb(0x9662,player);wb(0x9609,48)
   local state=0x9780+id*2+player
   local actor,view=0x9010,0x9810
   local ring,out=0x90b0+id*16,0x9860+id*4
   wb(state,255);wb(state~1,1)
   select_actor(actor,view);cpu.state.AF.value=id<<8
   invoke(mem:read_u16(0x356c))
   check(rb(actor+9)==id and rb(state)==0 and rb(state~1)==1,'new entry reset')
   wb(actor,255);wb(view,128);wb(view+3,64)
   shoot(view,0,false)
   check(rb(actor)==240 and rb(0x9432)==2,'entry still one hit')
   for _,previous in ipairs({0,1,255})do
    wb(state,previous);wb(actor,255);wb(actor+10,6)
    select_actor(actor,view);invoke(0x50ed)
    wb(view,rb(actor+13));wb(view+3,rb(actor+12))
    invoke(0x27a4)
    local expected=previous
    if previous==0 then expected=rb(0x3e78)==0 and 1 or 255 end
    check(rb(ring)==255 and rb(ring+9)==id and rb(actor)==0,'park')
    check(rb(state)==expected and rb(state~1)==1,'once only')
    if expected==255 then check(rb(out+2)&15==13,'immediate landing tint')end
    select_actor(ring,out);invoke(0x30db)
    check(rb(out+2)&15==(expected==255 and 13 or 4+rb(0x3201+(id>>2))),'parked color')
   end
  end
 end
 phase='orb'
 clear();wb(0x9780,255);wb(0x9010,255);wb(0x901a,7);wb(0x9810,120);wb(0x9813,65)
 shoot(0x9810,0,false)
 check(rb(0x9010)==240 and rb(0x9780)==255,'spinner shares ID only')
end)
emu.register_frame_done(function()
 frame=frame+1;if frame<700 then return end
 local ok,e=coroutine.resume(co)
 if not ok or coroutine.status(co)=='dead'then
  local f=assert(io.open('result.txt','w'))
  f:write(ok and 'PASS '..checks..' checks' or phase..' '..tostring(e));f:close()
  m:exit()
 end
end)
