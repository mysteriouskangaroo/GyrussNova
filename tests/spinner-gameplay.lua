-- Ordinary run is observer-only. Optional seed run writes only the new mapped
-- life counter, once before the first real group, to exercise later placement
-- during actual native game/NMI/collision/render work without waiting for luck.
local cpu=manager.machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local seed=tonumber(os.getenv("GYRUSS_SPINNER_SEED")or'0')or 0
local seeded=false
local groups,opening,randomized,circles,deaths,reset_checks,four_groups=0,0,0,0,0,0,0
local pending,last_group=nil,nil
local expected_reset=false
local errors={}
local wave_groups={}
local wave_deaths={}
local suppressed_clears,marker_checks,post_death_groups=0,0,0
local waves_checked,missing_groups=0,0
local minimum=256
local opening_after_death,four_samples=0,0
local four_snapshot_requested,four_snapshot=false,false
local forced_death=false
local taps={}
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function gap(a,b)local d=(a-b)%256;return math.min(d,256-d)end
local function readtap(addr,name,fn)
 taps[#taps+1]=mem:install_read_tap(addr,addr,name,function(a,d,m)
  local pc=cpu.state["PC"].value;if pc==addr or pc==addr+1 then fn()end
 end)
end
readtap(0x3481,"spinner-live-start",function()
 if mem:read_u8(0x9669)==0 or mem:read_u8(0x9000)~=255 then return end
 if mem:read_u8(0x9070)~=0 or mem:read_u8(0x9080)~=0 or mem:read_u8(0x9090)~=0 then return end
 if seed>0 and nova and not seeded then mem:write_u8(0x900f,seed);seeded=true end
 local count=mem:read_u8(0x900f)
 if count>=3 and mem:read_u8(0x9060)~=0 then return end
 pending={count=count,player=mem:read_u8(0x9001),slots=count>=3 and{0x9060,0x9070,0x9080,0x9090}or{0x9070,0x9080,0x9090}}
end)
readtap(0x3508,"spinner-live-ready",function()
 if not pending then return end
 groups=groups+1;last_group=pending;pending=nil
 local wave=mem:read_u8(0x9609);wave_groups[wave]=(wave_groups[wave]or 0)+1
 local losses=wave_deaths[wave]or 0
 if losses>=2 then fail("orbs spawned after the second death")end
 if wave_groups[wave]>1 then fail("duplicate orb group in one life on a wave")end
 if losses==1 then
  post_death_groups=post_death_groups+1
  if last_group.count~=0 or mem:read_u8(0x930e)~=0 then fail("first respawn did not get the power-up group")end
 end
 if nova then
  if mem:read_u8(0x900f)~=math.min(last_group.count+1,3)then fail("life counter increment")end
  if last_group.count<2 then
   opening=opening+1
   if reset_checks>0 then opening_after_death=opening_after_death+1 end
   for i=0,2 do if mem:read_u8(0x9076+16*i)~=last_group.player or mem:read_u8(0x9077+16*i)~=i or mem:read_u8(0x9079+16*i)~=i then fail("opening group placement/power-up identity")end end
  else
   randomized=randomized+1
   if #last_group.slots==4 then four_groups=four_groups+1 end
   local angles={}
   for i,p in ipairs(last_group.slots)do
    angles[i]=mem:read_u8(p+6)
    if mem:read_u8(p)~=254 or mem:read_u8(p+10)~=7 then fail("missing live orb")end
    for j=1,i-1 do if gap(angles[i],angles[j])<64 then fail("random spawn spacing")end end
    if #last_group.slots==4 and(angles[i]-angles[1])%256~=(i-1)*64 then fail("four-orb spawn not90 degrees apart")end
   end
  end
 end
end)
-- 22F6 follows the live 2339 mover update. 23A0 now copies boot data.
readtap(0x22f6,"spinner-live-circle",function()
 if not nova or not last_group or last_group.count<2 then return end
 for _,p in ipairs(last_group.slots)do
  local s=mem:read_u8(p+10)
  if mem:read_u8(p)==0 or(s~=7 and s~=8)then return end
 end
 local a={};local g=256
 for i,p in ipairs(last_group.slots)do
  a[i]=mem:read_u8(0x9813+(p-0x9010)//2)
  for j=1,i-1 do g=math.min(g,gap(a[i],a[j]))end
  if #last_group.slots==4 and(a[i]-a[1])%256~=(i-1)*64 then fail("four-orb live spacing changed")end
 end
 minimum=math.min(minimum,g);circles=circles+1
 if #last_group.slots==4 then
  four_samples=four_samples+1
  if mem:read_u8(0x906a)==8 and not four_snapshot then four_snapshot_requested=true end
 end
 if g<64 then fail("live circle spacing")end
end)
taps[#taps+1]=mem:install_write_tap(0x9000,0x9000,"spinner-live-death",function(a,d,m)
 if mem:read_u8(0x9669)~=0 and d==240 and mem:read_u8(a)==255 and mem:read_u8(0x91ae)==0 then deaths=deaths+1;expected_reset=true end
end)
readtap(0x0922,"spinner-stage-death-marker",function()
 if mem:read_u8(0x9669)==0 then return end
 local wave=mem:read_u8(0x9609)
 wave_deaths[wave]=(wave_deaths[wave]or 0)+1
 wave_groups[wave]=0
 if mem:read_u8(0x961d)~=(wave_deaths[wave]==1 and 128 or 192)then fail("wrong stage death count")end
 marker_checks=marker_checks+1
end)
readtap(0x0914,"spinner-live-reset",function()
 if not nova or not expected_reset then return end
 if mem:read_u8(0x900f)~=0 or mem:read_u8(0x930e)~=0 then fail("death reset lost")end
 reset_checks=reset_checks+1;expected_reset=false;last_group=nil
end)
taps[#taps+1]=mem:install_write_tap(0x9609,0x9609,"spinner-required-before-clear",function(a,d,m)
 if not nova or cpu.state["PC"].value~=0x0dcb or mem:read_u8(0x9669)==0 then return end
 -- The challenge result handler clears91AE before its later stage advance. Use the
 -- zero-based wave index instead. Indices 3,7,... are bonus stages.
 local wave=(d-1)%256;if wave%4==3 then return end
 waves_checked=waves_checked+1
 if (wave_deaths[wave]or 0)>=2 then suppressed_clears=suppressed_clears+1
 elseif(wave_groups[wave]or 0)==0 then missing_groups=missing_groups+1;fail("eligible life cleared a wave without its orb group")end
end)
local frames=0
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if four_snapshot_requested and not four_snapshot then manager.machine.video:snapshot();four_snapshot=true end
 -- Declared four-orb integration fixture: after observing an intact live group,
 -- invoke native death once so the same run must show the original next group.
 if seed==3 and not forced_death and four_samples>=30 and mem:read_u8(0x9000)==255 then
  forced_death=true;mem:write_u8(0x9000,240)
 end
 if frames%60==0 then
  local f=assert(io.open("spinner-observer.json","w"))
  f:write(string.format('{"opening_groups_after_death":%d,"four_orb_samples":%d,"four_orb_snapshot":%s,"forced_death_applied":%s,',opening_after_death,four_samples,tostring(four_snapshot),tostring(forced_death)))
  f:write(string.format('"valid":%s,"seed_requested":%s,"seed_applied":%s,"groups":%d,"opening_groups":%d,"random_groups":%d,"circle_samples":%d,"minimum_gap_units":%d,"deaths":%d,"death_reset_checks":%d,"four_orb_groups":%d,"errors":[',tostring(#errors==0),tostring(seed>0),tostring(seeded),groups,opening,randomized,circles,minimum,deaths,reset_checks,four_groups))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write('"'..e..'"')end
  f:write(string.format('],"regular_waves_checked":%d,"waves_missing_orbs":%d,"suppressed_wave_clears":%d,"stage_marker_checks":%d,"post_death_groups":%d}\n',waves_checked,missing_groups,suppressed_clears,marker_checks,post_death_groups));f:close()
 end
end)
dofile(assert(os.getenv("GYRUSS_SPINNER_GAMEPLAY_SCRIPT") or os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))
