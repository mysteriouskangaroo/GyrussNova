-- Actual native death/save/restore, per-life setup, completion and next-stage calls.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]

-- Support current five-byte scores and preserved source-built six-digit controls.
local wide_score=mem:read_u16(0x06c1)==0x9b30
local function score_addr(p)return wide_score and(0x9b30+p*5)or(0x9663+p*3)end

local cases={}
for player=0,1 do for other=0,1 do for _,lives in ipairs({1,2,255})do for pending=0,1 do for _,stage in ipairs({0,2,22,26,46,254,258})do
 cases[#cases+1]={player=player,other=other,lives=lives,pending=pending,stage=stage,flag=stage>=256 and 128 or 0}
end end end end end
local index,c,phase,returned=0,nil,0,false
local errors={};local completed,turns,resumes,next_groups,chances,gameovers=0,0,0,0,0,0
local replacements,pickups,suppressed=0,0,0
local taps={}
local function fail(s)if #errors<10 then errors[#errors+1]=string.format("case%d phase%d: %s",index,phase,s)end end
taps[1]=mem:install_read_tap(0x9fa0,0x9fa0,"orb-death-fixture-return",function()local p=cpu.state["PC"].value;if p==0x9fa0 or p==0x9fa1 then returned=true end end)
local wait_frames=0
local function call(pc,p)
 phase=p;returned=false;wait_frames=0
 mem:write_u8(0xc180,0)
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9432,0);mem:write_u8(0x9543,0)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state["SP"].value=0x9ff0;cpu.state["PC"].value=pc
end
local function setup(v)
 if wide_score then for a=0x9b30,0x9b39 do mem:write_u8(a,0)end end
 c=v
 -- Keep the installed encounter page and stop the second CPU while the
 -- fixture owns the game state. The return stub cannot overlap mover RAM.
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 for a=0x9000,0x97ff do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
 for a=0x9e00,0x9eaf do mem:write_u8(a,0)end
 for a=0x9800,0x993f do mem:write_u8(a,0)end
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u8(0x9669,1);mem:write_u8(0x9662,c.player);mem:write_u8(0x9000,255)
 mem:write_u8(0x9600,c.lives);mem:write_u8(0x9609,c.stage%256);mem:write_u8(0x960b,c.stage%24)
 -- 4 is a formation clear, not a death. Cover both first deaths
 -- and already-saturated states, including the old FF test input.
 local previous=({0,4,128,192,255})[(index-1)%5+1]
 c.marker=previous<128 and 128 or 192
 mem:write_u8(0x961d,previous)
 mem:write_u8(0x960e,1-c.pending)
 mem:write_u8(0x900f,3);mem:write_u8(0x930e,1);mem:write_u8(0x924e,c.pending)
 mem:write_u8(0x961e,c.flag+8)
 c.saved=c.player==0 and 0x9620 or 0x9640;c.other_saved=c.player==0 and 0x9640 or 0x9620
 mem:write_u8(c.other_saved,c.other==1 and 3 or 0)
 mem:write_u8(c.other_saved+9,4);mem:write_u8(c.other_saved+11,4)
 mem:write_u8(c.other_saved+30,5)
 mem:write_u8(score_addr(0),0x34);mem:write_u8(score_addr(0)+1,0x12);mem:write_u8(score_addr(1),0x78);mem:write_u8(score_addr(1)+1,0x56)
 call(0x0910,1)
end
local function restore_dead()mem:write_u8(0x9662,c.player);call(0x1fce,3)end
local function life_init()mem:write_u8(0x9465,1);call(0x2e10,4)end
local function request_next()
 if mem:read_u8(0x961d)~=0 then fail("next regular stage retained death marker")end
 -- Declare completed ship/formation entry for the focused native allocator call.
 mem:write_u8(0x9000,255);mem:write_u8(0x9601,0);mem:write_u8(0x9605,0);mem:write_u8(0x91ae,0)
 call(0x2305,10)
end
local function check()
 if not returned then
  wait_frames=wait_frames+1
  if phase==14 and wait_frames<10 then return false end
  fail(string.format("native call did not return, PC=%04X",cpu.state.PC.value));return true
 end
 if phase==1 then
  if mem:read_u8(0x961d)~=c.marker or mem:read_u8(c.saved+29)~=c.marker then fail("death marker not saturated or saved")end
  if mem:read_u8(0x9600)~=c.lives-1 or mem:read_u8(c.saved)~=c.lives-1 then fail("native life debit changed")end
  if mem:read_u8(0x900f)~=0 or mem:read_u8(0x930e)~=0 then fail("life counter/power-up reset")end
  if mem:read_u8(0x961e)~=c.flag or mem:read_u8(c.saved+30)~=c.flag or mem:read_u8(c.other_saved+30)~=5 then fail("progressive bonus death/save/player isolation")end
  if mem:read_u8(score_addr(0))~=0x34 or mem:read_u8(score_addr(0)+1)~=0x12 or mem:read_u8(score_addr(1))~=0x78 or mem:read_u8(score_addr(1)+1)~=0x56 then fail("score changed on death")end
  if mem:read_u8(c.other_saved+29)~=0 then fail("other player stage contaminated")end
  if c.lives==1 then gameovers=gameovers+1;return true end
  if c.other==1 then
   if mem:read_u8(0x9662)~=1-c.player then fail("native player turn did not change")end
   call(0x1fce,2)
  else restore_dead()end
 elseif phase==2 then
  if mem:read_u8(0x961d)~=0 or mem:read_u8(0x9609)~=4 then fail("other player restored suppressed stage")end
  if mem:read_u8(0x961e)~=5 then fail("other player's progressive bonus was not restored")end
  turns=turns+1;restore_dead()
 elseif phase==3 then
  if mem:read_u8(0x961d)~=c.marker or mem:read_u8(0x9609)~=c.stage%256 then fail("dead player stage restore lost marker")end
  if mem:read_u8(0x961e)~=c.flag then fail("dead player's progressive bonus was not reset")end
  life_init()
 elseif phase==4 then
  if mem:read_u8(0x961d)~=c.marker or mem:read_u8(0x924e)~=0 or mem:read_u8(0x960e)~=0 then fail("resume did not cancel pending group or preserve marker")end
  if mem:read_u8(0x961e)~=c.flag then fail("resume changed the reset formation bonus")end
  resumes=resumes+1
  mem:write_u8(0x9000,255);mem:write_u8(0x9601,0)
  mem:write_u8(0x9605,1);mem:write_u8(0x90b0,255)
  call(0x2305,5)
 elseif phase==5 then
  if c.marker==128 then
   if mem:read_u8(0x924e)~=1 then fail("missing first-respawn request with one enemy")end
   call(0x324b,13);return false
  end
  suppressed=suppressed+1
  if mem:read_u8(0x924e)~=0 then fail("same-stage replacement after second death")end
  mem:write_u8(0x90b0,0);mem:write_u8(0x9605,0)
  mem:write_u8(0x9400,1);mem:write_u8(0x918e,2);call(0x09a6,6)
 elseif phase==6 then
  if mem:read_u8(0x918e)~=1 then fail("suppressed wave completion stuck")end
  mem:write_u8(0x961e,c.flag+5);call(0x0dba,7)
 elseif phase==7 then
  if mem:read_u8(0x961e)~=c.flag+5 then fail("wave advance reset the formation bonus")end
  if mem:read_u8(0x91ae)~=0 then chances=chances+1;call(0x2305,8)else request_next()end
 elseif phase==8 then
  if mem:read_u8(0x924e)~=0 then fail("orbs requested in intervening bonus")end
  mem:write_u8(0x91ae,0);call(0x0dba,9)
 elseif phase==9 then
  if c.stage==254 then c.flag=128 end
  if mem:read_u8(0x9609)~=(c.stage+2)%256 or mem:read_u8(0x960b)~=(c.stage+2)%24 then fail("stage rollover")end
  if mem:read_u8(0x961e)~=c.flag+5 then fail("chance travel reset the formation bonus")end
  request_next()
 elseif phase==10 then
  if mem:read_u8(0x924e)~=1 then fail("next stage did not restore eligibility")end
  call(0x324b,11)
 elseif phase==11 then
  if mem:read_u8(0x960e)~=1 or mem:read_u8(0x9605)~=3 or mem:read_u8(0x924e)~=0 then fail(string.format("next stage group allocation failed: player%02X pop%d group%d pending%d entry%d slots%02X/%02X/%02X",mem:read_u8(0x9000),mem:read_u8(0x9605),mem:read_u8(0x960e),mem:read_u8(0x924e),mem:read_u8(0x9601),mem:read_u8(0x9070),mem:read_u8(0x9080),mem:read_u8(0x9090)))end
  for i=0,2 do if mem:read_u8(0x9070+i*16)~=254 or mem:read_u8(0x9079+i*16)~=i then fail("opening group identity changed")end end
  if mem:read_u8(0x961e)~=c.flag+5 then fail("next stage group changed the formation bonus")end
  next_groups=next_groups+1;mem:write_u8(0x961e,c.flag+8);call(0x2e96,12)
 elseif phase==12 then
  if mem:read_u8(0x961e)~=0 or mem:read_u8(0x961d)~=0 then fail("new game retained stage state")end
  return true
 elseif phase==13 then
  if mem:read_u8(0x9605)~=4 or mem:read_u8(0x960e)~=1 or mem:read_u8(0x924e)~=0 or mem:read_u8(0x900f)~=1 then fail("replacement group accounting")end
  for i=0,2 do
   local a=0x9070+16*i
   if mem:read_u8(a)~=254 or mem:read_u8(a+7)~=i or mem:read_u8(a+9)~=i then fail("replacement layout")end
  end
  replacements=replacements+1
  -- Let the actual middle orb finish approach and orbit. Use the native
  -- hit handler with its resulting identity, without injecting the pickup.
  cpu.state.IX.value=0x9080;cpu.state.IY.value=0x9848
  mem:write_u8(0x9e47,1)
  for i,b in ipairs({0x06,80,0xc5,0xcd,0x3a,0x46,0xc1,0x10,0xf9,
                    0x06,24,0xc5,0xcd,0x13,0x47,0xc1,0x10,0xf9,0xc9})do mem:write_u8(0x9faf+i,b)end
  call(0x9fb0,14)
 elseif phase==14 then
  if mem:read_u8(0x9089)~=0x28 or mem:read_u8(0x92f0)~=0 then fail("replacement middle orb cannot drop double shot")end
  call(0x2b69,15)
 elseif phase==15 then
  if mem:read_u8(0x92f0)~=255 then fail("middle orb did not release the pickup")end
  c.ticks=0
  call(0x2203,16)
 elseif phase==16 then
  -- Follow each live satellite in turn. The game handles travel, pickup
  -- collision and the switch to paired fire. Never write the power flag.
  if mem:read_u8(0x92f0)~=0 and c.ticks<120 then
   local angle=mem:read_u8(0x9904)~=0 and 0x9907 or 0x990f
   mem:write_u8(0x9001,mem:read_u8(angle))
   c.ticks=c.ticks+1;call(0x2203,16);return false
  end
  if mem:read_u8(0x930e)~=1 or mem:read_u8(0x92f0)~=0 then fail("double shot not recovered")end
  pickups=pickups+1
  -- Lose the replacement life on this same wave. Let 0910 and the
  -- ordinary player save/restore path mark and enforce the cutoff.
  c.marker=192;c.lives=c.lives-1
  mem:write_u8(0x9000,255)
  call(0x0910,1)
 end
 return false
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if c then if not check()then return end;completed=completed+1;c=nil end
 if #errors>0 or index==#cases then
  local f=assert(io.open("orb-stage-death.json","w"));f:write(string.format('{"passed":%s,"cases":%d,"resumes":%d,"other_player_restores":%d,"next_stage_groups":%d,"intervening_chance_stages":%d,"last_life_checks":%d,"replacements":%d,"pickups":%d,"suppressed":%d,"errors":[',tostring(#errors==0),completed,resumes,turns,next_groups,chances,gameovers,replacements,pickups,suppressed))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end;f:write(']}');f:close();m:exit();return
 end
 index=index+1;setup(cases[index])
end)
