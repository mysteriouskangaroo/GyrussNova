-- Real inputs and native DIP settings only; observer taps never alter memory.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local expanded=mem:read_u16(0x08c6)==0x9a00
local bullet_slots=expanded and mem:read_u8(0x21a5)or 8
local bullet_last=0x9330+(bullet_slots-1)*16
local difficulty=tonumber(os.getenv("GYRUSS_DIFFICULTY")or "5")
local system=machine.ioport.ports[":SYSTEM"].fields
local p1=machine.ioport.ports[":P1"].fields
machine.ioport.ports[":DSW2"].fields["Lives"].user_value=0
machine.ioport.ports[":DSW2"].fields["Difficulty"].user_value=(8-difficulty)*16
local dirs={p1["P1 Left"],p1["P1 Right"],p1["P1 Up"],p1["P1 Down"]}
local patterns={{1,0,0,0},{1,0,1,0},{0,0,1,0},{0,1,1,0},{0,1,0,0},{0,1,0,1},{0,0,0,1},{1,0,0,1}}
local frames,clears,returns,resets,deaths,shots,max_active,bad_speed=0,0,0,0,0,0,0,0
local started,challenge=false,false
local nmi_start,nmi_max,nmi_overruns,nmi_count=nil,0,0,0
local play_nmi_max,dense_nmi_max,dense_nmi_count=0,0,0
local nmi_in_play,nmi_dense=false,false
local stage_list={}
local aim_lanes={0,0,0}
local invalid_aim=0
local configurable_shots=mem:read_u8(0x2c7c)==0xcd
-- At target consumption and bullet activation, IX points at the bullet.
-- The firing actor's saved IX is above the saved view on the stack.
local split_speed=configurable_shots and mem:read_u8(0x3cd6)==0xd5
local split_aim=configurable_shots and mem:read_u16(0x3cc3)==0xdd4f
local function formation_launch()
 local actor=mem:read_u16(cpu.state.SP.value+2)
 return mem:read_u8(actor+10)==1
end
local function launch_speed()
 if split_speed and formation_launch() then
  local trip=mem:read_u8(0x961e)>=128 and 10 or mem:read_u8(0x9609)//24
  return mem:read_u8(0x3cf7+trip)
 end
 return mem:read_u8(0x9e35)
end
local extra_spread_seen=false
local taps={}
local events=assert(io.open("events.txt","w"))
local function tap(kind,a,b,name,fn)
 taps[#taps+1]=mem[kind](mem,a,b,name,fn)
end
if nova then
 tap("install_read_tap",0x2cb5,0x2cb5,"coordinated-target",function(a,d,m)
  local pc=cpu.state["PC"].value
  if not started or(pc~=0x2cb5 and pc~=0x2cb6)then return end
  local target=(cpu.state["AF"].value>>8)&255
  if configurable_shots then
   local base=mem:read_u8(mem:read_u8(0x943c)&15==15 and 0x900d or 0x9001)
   local bound=mem:read_u8(0x92ae)*mem:read_u8(split_aim and formation_launch() and 0x9e3f or 0x9e36)//256
   local delta=(target-base+128)%256-128
   if math.abs(delta)>bound then invalid_aim=invalid_aim+1 end
   if bound>0 then extra_spread_seen=true end
   aim_lanes[delta<0 and 1 or delta>0 and 3 or 2]=aim_lanes[delta<0 and 1 or delta>0 and 3 or 2]+1
   return
  end
  local delta=(target-mem:read_u8(0x9001)+128)%256-128
  if delta==-21 then aim_lanes[1]=aim_lanes[1]+1
  elseif delta==0 then aim_lanes[2]=aim_lanes[2]+1
  elseif delta==21 then aim_lanes[3]=aim_lanes[3]+1
  else invalid_aim=invalid_aim+1 end
 end)
end
tap("install_write_tap",0x9609,0x9609,"wave-advance",function(a,d,m)
 if cpu.state["PC"].value==0x0dcb and mem:read_u8(0x9669)~=0 then
  clears=clears+1;stage_list[#stage_list+1]=d
  events:write(string.format("frame=%d clear=%d stage=%d\n",frames,clears,d));events:flush()
 end
end)
tap("install_read_tap",0x0db9,0x0db9,"round-integrity-return",function(a,d,m)
 local pc=cpu.state["PC"].value
 if pc==0x0db9 or pc==0x0dba then returns=returns+1 end
end)
tap("install_read_tap",0x04ea,0x04ea,"reset",function(a,d,m)
 local pc=cpu.state["PC"].value
 if started and(pc==0x04ea or pc==0x04eb)then resets=resets+1 end
end)
tap("install_write_tap",0x9000,0x9000,"death",function(a,d,m)
 if started and d==0xf0 and mem:read_u8(a)==0xff and mem:read_u8(0x91ae)==0 then deaths=deaths+1 end
end)
tap("install_write_tap",0x9330,bullet_last,"bullet-launch",function(a,d,m)
 if a%16~=0 or d~=0xff or not started then return end
 -- Other enemy effects also reuse this pool. Observe the edited launch path
 -- at its activation instruction, rather than assuming every FF is a shot.
 local pc=cpu.state["PC"].value
 -- The current DD 36 00 FF at 2CF7 writes after fetching its immediate.
 -- The older PC window started one byte too late and counted zero launches.
 if configurable_shots and mem:read_u16(0x2cf7)==0x36dd then
  if pc~=0x2cfb then return end
 elseif pc<0x2cfc or pc>0x2d04 then return end
 shots=shots+1
 local stage=mem:read_u8(0x960a)
 local base=65536-mem:read_u16(0x4474+stage*2)
 local speed=65536-(mem:read_u8(a+7)*256+mem:read_u8(a+8))
 local limit=configurable_shots and math.floor(base*(256+launch_speed())/256)or math.floor(base*(nova and 1.33 or 1))
 if speed<base or speed>limit then
  bad_speed=bad_speed+1
  if bad_speed<5 then events:write(string.format("invalid speed PC=%04X stage=%d base=%d speed=%d\n",pc,stage,base,speed));events:flush()end
 end
end)
-- Scheduler time includes CPU instruction progress. Measure complete observed
-- NMI service0103..01A8, including native main/sub shared-memory waits.
tap("install_read_tap",0x0103,0x0103,"nmi-entry",function(a,d,m)
 local pc=cpu.state["PC"].value
 if pc==0x0103 or pc==0x0104 then
  if nmi_start then nmi_overruns=nmi_overruns+1 end
  nmi_start=emu.time()
  nmi_in_play=started;nmi_dense=false
  if started then
   local active=0
   for a=0x9330,bullet_last,16 do if mem:read_u8(a)==255 then active=active+1 end end
   nmi_dense=active>=6
  end
 end
end)
tap("install_read_tap",0x01a8,0x01a8,"nmi-return",function(a,d,m)
 local pc=cpu.state["PC"].value
 if nmi_start and(pc==0x01a8 or pc==0x01a9)then
  local elapsed=emu.time()-nmi_start
  nmi_max=math.max(nmi_max,elapsed);nmi_count=nmi_count+1;nmi_start=nil
  if nmi_in_play then play_nmi_max=math.max(play_nmi_max,elapsed)end
  if nmi_dense then dense_nmi_max=math.max(dense_nmi_max,elapsed);dense_nmi_count=dense_nmi_count+1 end
 end
end)
emu.register_frame_done(function()
 frames=frames+1
 if frames==600 then system["Coin 1"]:set_value(1)end
 if frames==606 then system["Coin 1"]:set_value(0)end
 if frames==640 then system["1 Player Start"]:set_value(1)end
 if frames==646 then system["1 Player Start"]:set_value(0)end
 if frames>700 and mem:read_u8(0x942b)==3 then started=true end
 if started and mem:read_u8(0x91ae)~=0 then challenge=true end
 if frames>700 then
  -- Current-position shots can all miss a continuously circling player on
  -- easy. Hold still until one real death so respawn is exercised reliably.
  -- The bounded input segment never injects a death or changes game memory.
  local death_probe=os.getenv("GYRUSS_BONUS_PERFECT_FIXTURE")~="1"and started and frames>=1800 and frames<=6000 and deaths==0
  local pattern=death_probe and {0,0,0,0}or patterns[(math.floor((frames-700)/20)%8)+1]
  for i,field in ipairs(dirs)do field:set_value(pattern[i])end
  p1["P1 Button 1"]:set_value(not death_probe and frames%6<3 and 1 or 0)
 end
 local active=0
 for a=0x9330,bullet_last,16 do if mem:read_u8(a)==0xff then active=active+1 end end
 max_active=math.max(max_active,active)
 -- The checksum and stage-advance callbacks are separate state-machine paths;
 -- do not stop at the clear before the next observed checksum return.
 if frames>=15000 and((clears>=4 and returns>=3)or frames==24000)then
  local spread_ok=not nova or(invalid_aim==0 and aim_lanes[2]>0 and(configurable_shots and not extra_spread_seen or aim_lanes[1]>0 and aim_lanes[3]>0))
  local passed=started and clears>=4 and challenge and returns>=3 and resets==0 and bad_speed==0 and max_active<=bullet_slots and shots>0 and deaths>0 and nmi_count>1000 and nmi_max<1/60.606 and nmi_overruns==0 and spread_ok
  local f=assert(io.open("result.json","w"))
  f:write(string.format('{"passed":%s,"difficulty":%d,"frames":%d,"wave_clears":%d,"stages":[%s],"challenge_seen":%s,"round_check_returns":%d,"unexpected_resets":%d,"player_deaths":%d,"shots":%d,"max_active_bullets":%d,"invalid_speeds":%d,"nmi_count":%d,"max_nmi_us":%.3f,"nested_nmi_entries":%d,"lives_dip":255}\n',tostring(passed),difficulty,frames,clears,table.concat(stage_list,","),tostring(challenge),returns,resets,deaths,shots,max_active,bad_speed,nmi_count,nmi_max*1000000,nmi_overruns))
  f:close();events:close()
  -- Add aim observations without obscuring the existing scenario assertions.
  local r=assert(io.open("result.json","r"));local payload=r:read("*a");r:close()
  local w=assert(io.open("result.json","w"))
  local extra=string.format(',"max_play_nmi_us":%.3f,"max_dense_nmi_us":%.3f,"dense_nmi_count":%d',play_nmi_max*1000000,dense_nmi_max*1000000,dense_nmi_count)
  w:write((payload:gsub("}%s*$",',"aim_lane_counts":['..table.concat(aim_lanes,",")..'],"invalid_aim_targets":'..invalid_aim..extra..'}\n')));w:close()
  for _,t in ipairs(taps)do t:remove()end
  machine:exit()
 end
end,"frame")
