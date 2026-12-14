-- Ordinary run is observer-only. Optional seed run writes only the new mapped
-- life counter, once before the first real group, to exercise later placement
-- during actual native game/NMI/collision/render work without waiting for luck.
local cpu=manager.machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local seed=os.getenv("GYRUSS_SPINNER_SEED")=="1"
local seeded=false
local groups,opening,randomized,circles,deaths,reset_checks=0,0,0,0,0,0
local pending,last_group=nil,nil
local expected_reset=false
local errors={}
local wave_groups={}
local wave_deaths={}
local suppressed_clears,marker_checks,post_death_groups=0,0,0
local waves_checked,missing_groups=0,0
local minimum=256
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
 if seed and nova and not seeded then mem:write_u8(0x900f,2);seeded=true end
 pending={count=mem:read_u8(0x900f),player=mem:read_u8(0x9001)}
end)
readtap(0x3508,"spinner-live-ready",function()
 if not pending then return end
 groups=groups+1;last_group=pending;pending=nil
 local wave=mem:read_u8(0x9609);wave_groups[wave]=(wave_groups[wave]or 0)+1
 if wave_deaths[wave]then post_death_groups=post_death_groups+1;fail("orbs spawned again on a stage after death")end
 if nova then
  if mem:read_u8(0x900f)~=math.min(last_group.count+1,2)then fail("life counter increment")end
  if last_group.count<2 then
   opening=opening+1
   for i=0,2 do if mem:read_u8(0x9076+16*i)~=last_group.player or mem:read_u8(0x9077+16*i)~=i then fail("opening group placement")end end
  else
   randomized=randomized+1
   local a,b,c=mem:read_u8(0x9076),mem:read_u8(0x9086),mem:read_u8(0x9096)
   if math.min(gap(a,b),gap(a,c),gap(b,c))<64 then fail("random spawn spacing")end
  end
 end
end)
readtap(0x23a0,"spinner-live-circle",function()
 if not nova or not last_group or last_group.count<2 then return end
 for i=0,2 do
  local p=0x9070+16*i;local s=mem:read_u8(p+10)
  if mem:read_u8(p)==0 or(s~=7 and s~=8)then return end
 end
 local a,b,c=mem:read_u8(0x9843),mem:read_u8(0x984b),mem:read_u8(0x9853)
 local g=math.min(gap(a,b),gap(a,c),gap(b,c));minimum=math.min(minimum,g);circles=circles+1
 if g<64 then fail("live circle spacing")end
end)
taps[#taps+1]=mem:install_write_tap(0x9000,0x9000,"spinner-live-death",function(a,d,m)
 if mem:read_u8(0x9669)~=0 and d==240 and mem:read_u8(a)==255 and mem:read_u8(0x91ae)==0 then deaths=deaths+1;expected_reset=true;wave_deaths[mem:read_u8(0x9609)]=true end
end)
readtap(0x0922,"spinner-stage-death-marker",function()
 if mem:read_u8(0x9669)==0 then return end
 if mem:read_u8(0x961d)~=128 then fail("stage death marker lost")end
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
 -- native stage cycle instead: old wave2,6,... is a challenge, not a failure.
 local wave=(d-1)%256;if wave%4==3 then return end
 waves_checked=waves_checked+1
 if wave_deaths[wave]then suppressed_clears=suppressed_clears+1
 elseif(wave_groups[wave]or 0)==0 then missing_groups=missing_groups+1;fail("death-free regular wave cleared without orb group")end
end)
local frames=0
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if frames%60==0 then
  local f=assert(io.open("spinner-observer.json","w"))
  f:write(string.format('{"valid":%s,"seed_requested":%s,"seed_applied":%s,"groups":%d,"opening_groups":%d,"random_groups":%d,"circle_samples":%d,"minimum_gap_units":%d,"deaths":%d,"death_reset_checks":%d,"errors":[',tostring(#errors==0),tostring(seed),tostring(seeded),groups,opening,randomized,circles,minimum,deaths,reset_checks))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write('"'..e..'"')end
  f:write(string.format('],"regular_waves_checked":%d,"waves_missing_orbs":%d,"suppressed_wave_clears":%d,"stage_marker_checks":%d,"post_death_groups":%d}\n',waves_checked,missing_groups,suppressed_clears,marker_checks,post_death_groups));f:close()
 end
end)
dofile(assert(os.getenv("GYRUSS_SPINNER_GAMEPLAY_SCRIPT") or os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))
