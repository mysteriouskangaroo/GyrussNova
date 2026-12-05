-- Real input only. The native 255-lives DIP sustains a long wave-transition test.
-- No RAM/ROM writes, invulnerability, enemy removal or injected game state.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local system=machine.ioport.ports[":SYSTEM"].fields
local fields=machine.ioport.ports[":P1"].fields
local fire=assert(fields["P1 Button 1"])
local directions={assert(fields["P1 Left"]),assert(fields["P1 Right"]),assert(fields["P1 Up"]),assert(fields["P1 Down"])}
machine.ioport.ports[":DSW2"].fields["Lives"].user_value=0
local patterns={{1,0,0,0},{1,0,1,0},{0,0,1,0},{0,1,1,0},{0,1,0,0},{0,1,0,1},{0,0,0,1},{1,0,0,1}}
local frames,clears,returns,restarts,started=0,0,0,0,false
local unused_coordinate_reads=0
local trace=assert(io.open("gameplay.bin","wb"))
local events=assert(io.open("events.txt","w"))
-- 35AE indexes a36-entry coordinate table with challenge IDs36..39 too.
-- Those entries overlap copyright data. Challenge routes do not use formation
-- coordinates. Audit every reconstructed native coordinate consumer, including
-- formation transfer, so a future consumption of those bytes fails this test.
local consumers={{0x2402,0x240e},{0x2771,0x27e9},{0x330e,0x3317}}
local coordinate_audit=mem:install_read_tap(0x9010,0x90af,"unused-challenge-coordinates",function(a,d,m)
 local offset=a%16
 if offset~=12 and offset~=13 then return end
 local base=a-offset
 local id=mem:read_u8(base+9)
 if id<36 or id>39 then return end
 local pc=cpu.state["PC"].value
 for _,range in ipairs(consumers)do
  if pc>=range[1]and pc<=range[2]then
   unused_coordinate_reads=unused_coordinate_reads+1
   events:write(string.format("UNEXPECTED coordinate read frame=%d address=%04X PC=%04X id=%d\n",frames,a,pc,id));events:flush()
  end
 end
end)
local advance=mem:install_write_tap(0x9609,0x9609,"wave-advance",function(a,d,m)
 local pc=cpu.state["PC"].value
 if pc==0x0dcb and mem:read_u8(0x9669)~=0 then
  clears=clears+1;events:write(string.format("frame=%d wave=%d stage=%02X\n",frames,clears,d));events:flush()
 end
end)
local returned=mem:install_read_tap(0x0db9,0x0db9,"round-integrity-return",function(a,d,m)
 local pc=cpu.state["PC"].value
 if pc==0x0db9 or pc==0x0dba then returns=returns+1 end
end)
local reset=mem:install_read_tap(0x04ea,0x04ea,"unexpected-native-reset",function(a,d,m)
 local pc=cpu.state["PC"].value
 if started and (pc==0x04ea or pc==0x04eb)then
  restarts=restarts+1;events:write(string.format("frame=%d RESET\n",frames));events:flush()
 end
end)
emu.register_frame_done(function()
 frames=frames+1
 if frames==600 then system["Coin 1"]:set_value(1)end
 if frames==606 then system["Coin 1"]:set_value(0)end
 if frames==640 then system["1 Player Start"]:set_value(1)end
 if frames==646 then system["1 Player Start"]:set_value(0)end
 if frames>700 and mem:read_u8(0x942b)==3 then started=true end
 if frames>700 then
  local pattern=patterns[(math.floor((frames-700)/20)%8)+1]
  for i,field in ipairs(directions)do field:set_value(pattern[i])end
  fire:set_value(frames%6<3 and 1 or 0)
 end
 -- Include rule state, score, all logical actors and output shadows every frame.
 for a=0x9000,0x99ff do trace:write(string.char(mem:read_u8(a)))end
 if frames==15000 then
  trace:close();events:close();advance:remove();returned:remove();reset:remove();coordinate_audit:remove()
  machine.video:snapshot()
  local f=assert(io.open("result.json","w"))
  f:write(string.format('{"passed":%s,"frames":%d,"wave_clears":%d,"round_check_returns":%d,"unexpected_restarts":%d,"unused_coordinate_reads":%d,"game_started":%s,"lives_dip":255}\n',tostring(started and clears>=2 and returns>=1 and restarts==0 and unused_coordinate_reads==0),frames,clears,returns,restarts,unused_coordinate_reads,tostring(started)))
  f:close();machine:exit()
 end
end,"frame")
