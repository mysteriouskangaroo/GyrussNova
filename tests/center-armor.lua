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
-- Drive the real NMI sound tail and watch what reaches the board.
local sounds={}
local soundtap=mem:install_write_tap(0xc100,0xc100,'armor-sound',function(_,data)
 sounds[#sounds+1]=data
end)
local function sound_frame(expected)
 sounds={}
 invoke(0x56e1)
 check(soundtap and #sounds==(expected and 1 or 0) and sounds[1]==expected,
       string.format('sound expected %s got %s',tostring(expected),tostring(sounds[1])))
end
-- Drain the native score queue up to its return to the foreground loop.
local committing=false
local tap=mem:install_read_tap(0x05f4,0x05f4,'armor-score-commit',function()
 if committing and (cpu.state.PC.value==0x05f4 or cpu.state.PC.value==0x05f5)then
  cpu.state.PC.value=0x9fa0;cpu.state.SP.value=0x9ff2
 end
end)
local function commit(player,expected)
 check(tap and rb(0x9432)==(rb(0x9433)+2)%64,'one score packet')
 committing=true
 invoke(0x05f7)
 committing=false
 local score=0x9b30+5*player
 check(rb(0x9433)==rb(0x9432),'packet processed')
 check(mem:read_u16(score)==expected,'BCD award '..string.format('%04x',mem:read_u16(score)))
 check(mem:read_u16(0x9b30+5*(1-player))==0,'other player score')
end
local function clear()
 for a=0x9000,0x99ff do if a<0x9680 or a>=0x9780 then wb(a,0)end end
 for a=0x9e00,0x9eaf do wb(a,0)end
 for a=0x9b30,0x9b39 do wb(a,0)end
 wb(0x942b,3);wb(0x942c,7)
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
 phase='sound boot'
 check(rb(0x97c8)==0,'idle countdown')
 phase='sound queue'
 clear()
 -- Backlog, retrigger, and an unrelated sound on the cutoff frame.
 wb(0x9543,3);wb(0x9544,0x26);wb(0x9545,0x79);wb(0x9546,0x72)
 sound_frame(0x26)
 sound_frame(0x13)
 check(rb(0x97c8)==9,'dive timer starts on delivery')
 sound_frame(0x13)
 check(rb(0x97c8)==2,'parked hit rearms timer')
 sound_frame(nil)
 wb(0x9543,1);wb(0x9544,0x19)
 sound_frame(0x93)
 sound_frame(0x19)
 sound_frame(nil)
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
    check(rb(0x9780+id*2)==(green and 0x81 or 1),'roll '..id)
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
   local player=n%2
   local id=parked and 0 or (pair and 35 or 24)
   local state=0x9780+id*2+player
   wb(0x9662,player)
   wb(actor,255);wb(actor+9,id);wb(actor+10,parked and 0 or 4)
   wb(view,parked and 240 or 128);wb(view+3,64)
   wb(state,0x81);wb(state~1,0x81)
   local function refresh()
    select_actor(actor,view);invoke(parked and 0x30db or 0x2d81)
   end
   refresh()
   check(rb(view+2)&15==13,'bright green')
   local flags=rb(view+2)&0xf0
   for layer=1,2 do
    shoot(view,n,pair)
    local color=layer==1 and 12 or 4+rb(0x3201+(id>>2))
    check(rb(actor)==255 and rb(state)==0x81-layer,'armor layer '..layer)
    check(rb(view+2)==flags+color and (parked or rb(view+6)==rb(view+2)),'immediate damage tint')
    check(rb(state~1)==0x81 and rb(0x91fe)==6,'isolated armor and kill counter')
    check(rb(0x9500+2*layer-2)==4 and rb(0x9500+2*layer-1)==(parked and 1 or 2),'one armor award at the current location')
    check(rb(0x9543)==1 and rb(0x9544)==(parked and 0x72 or 0x79),'armor cue')
    sound_frame(0x13)
    for i=1,(parked and 2 or 9)-1 do sound_frame(nil)end
    sound_frame(0x93)
    check(rb(0x97c8)==0,'stopped effect')
    commit(player,parked and (layer==1 and 0x50 or 0x100) or layer*0x100)
    refresh()
    check(rb(view+2)==flags+color,'persistent tint')
   end
   shoot(view,n,pair)
   check(rb(actor)==240 and rb(0x9504)==4 and rb(0x9505)==(parked and 1 or 2),'single kill award')
   check(rb(0x9543)==0,'no armor cue on kill')
   commit(player,parked and 0x150 or 0x300)
  end end
 end
 for _,player in ipairs({0,1})do
  for _,id in ipairs({0,15,24,35})do
   phase='landing P'..(player+1)..' id '..id
   clear();wb(0x9662,player);wb(0x9609,48)
   local state=0x9780+id*2+player
   local actor,view=0x9010,0x9810
   local ring,out=0x90b0+id*16,0x9860+id*4
   wb(state,0x81);wb(state~1,1)
   select_actor(actor,view);cpu.state.AF.value=id<<8
   invoke(mem:read_u16(0x356c))
   check(rb(actor+9)==id and rb(state)==0 and rb(state~1)==1,'new entry reset')
   wb(actor,255);wb(view,128);wb(view+3,64)
   shoot(view,0,false)
   check(rb(actor)==240 and rb(0x9432)==2,'entry still one hit')
   for _,previous in ipairs({0,1,0x7f,0x80,0x81})do
    wb(state,previous);wb(actor,255);wb(actor+10,6)
    select_actor(actor,view);invoke(0x50ed)
    wb(view,rb(actor+13));wb(view+3,rb(actor+12))
    invoke(0x27a4)
    local expected=previous
    if previous==0 then expected=rb(0x3e78)==0 and 1 or 0x81 end
    check(rb(ring)==255 and rb(ring+9)==id and rb(actor)==0,'park')
    check(rb(state)==expected and rb(state~1)==1,'once only')
    local tint=expected>=0x80 and (expected-0x80+12) or 4+rb(0x3201+(id>>2))
    if expected>=0x80 then check(rb(out+2)&15==tint,'immediate landing tint')end
    select_actor(ring,out);invoke(0x30db)
    check(rb(out+2)&15==tint,'parked color')
   end
  end
 end
 -- Follow the same identity through a dive and return between hits.
 -- Transfer the record in the fixture, then use the actual pose and shot code.
 for _,player in ipairs({0,1})do
  phase='mixed armor P'..(player+1)
  clear();wb(0x9662,player);wb(0x9780+player,0x81)
  local flying=player==1
  for hit=1,3 do
   local actor,view=flying and 0x9010 or 0x90b0,flying and 0x9810 or 0x9860
   wb(actor,255);wb(actor+9,0);wb(actor+10,flying and 4 or 0)
   wb(view,flying and 128 or 240);wb(view+3,64)
   select_actor(actor,view);invoke(flying and 0x2d81 or 0x30db)
   shoot(view,hit-1,hit==2)
   check(rb(actor)==(hit==3 and 240 or 255),'mixed hit status')
   local totals=player==1 and {0x100,0x150,0x250} or {0x50,0x150,0x200}
   commit(player,totals[hit])
   wb(actor,0);wb(view,0)
   flying=not flying
  end
 end
 phase='attract sound gate'
 clear()
 wb(0x9669,0);wb(0x9446,0)
 wb(0x9780,0x81);wb(0x90b0,255);wb(0x9860,240);wb(0x9862,13);wb(0x9863,64)
 shoot(0x9860,0,false)
 check(rb(0x9780)==0x80 and rb(0x9543)==0,'muted demo still removes armor')
 sound_frame(nil)
 wb(0x9446,1)
 shoot(0x9860,0,false)
 sound_frame(0x13)
 sound_frame(nil)
 sound_frame(0x93)
 phase='orb'
 clear();wb(0x9780,0x81);wb(0x9010,255);wb(0x901a,7);wb(0x9810,120);wb(0x9813,65)
 shoot(0x9810,0,false)
 check(rb(0x9010)==240 and rb(0x9780)==0x81,'spinner shares ID only')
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
