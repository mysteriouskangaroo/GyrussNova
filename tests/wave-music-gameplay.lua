-- Read-only music observer layered on the complete ordinary-input gameplay scenario.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local taps,entries,delivered,errors={},{},{},{}
local pending=nil
local audio=m.devices[":audiocpu"]
local intro,switched,second=false,false,false
taps[#taps+1]=audio.spaces.program:install_write_tap(0x6004,0x6004,"sound-song",function(_,v)
 if not nova or mem:read_u8(0x9669)==0 then return end
 if v==1 then intro=true end
 if v==2 and intro and audio.state.PC.value==0x03a2 then switched=true end
 if v==3 and mem:read_u8(0x960b)==1 then second=true end
end)
local travel=nil
local stops={opening=0,regular=0,planet=0}
local function expect_travel(kind,commands)
 if nova and mem:read_u8(0x9669)~=0 then
  travel={kind=kind,commands=commands,index=1}
 end
end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()
 local p=cpu.state["PC"].value;if p==a or p==a+1 then fn()end
end)end
-- The new-credit initializer is the only caller of the slow sweep.
tap(0x5f50,"credit-warp-start",function()expect_travel('opening',{0xff,0x2b})end)
tap(0x0dfa,"regular-warp-start",function()expect_travel('regular',{0x24,0xff,5})end)
tap(0x0e69,"planet-warp-start",function()expect_travel('planet',{0,0x15})end)
tap(0x089a,"music-start",function()pending="start"end)
tap(0x08ad,"music-resume",function()pending="resume"end)
tap(0x5c5b,"music-selected",function()
 if not pending or mem:read_u8(0x9669)==0 then return end
 local stage=mem:read_u8(0x960b);local a=(cpu.state["AF"].value>>8)&255
 local phase=nova and stage%4 or(stage+1)%4
 local expected=pending=="start"and stage==0 and (not nova or mem:read_u8(0x9609)==0) and 0x25 or({0x26,0x27,0x28,0x25})[phase+1]
 if a~=expected then errors[#errors+1]="unexpected wave music command"end
 entries[#entries+1]={stage,pending,a};pending=nil
end)
taps[#taps+1]=mem:install_write_tap(0xc100,0xc100,"music-delivered",function(a,d)
 if travel then
  local expected=travel.commands[travel.index]
  if d~=expected then errors[#errors+1]=string.format('%s travel expected %02x got %02x',travel.kind,expected,d)end
  travel.index=travel.index+1
  if travel.index>#travel.commands then
   stops[travel.kind]=stops[travel.kind]+1
   travel=nil
  end
 end
 if mem:read_u8(0x9669)~=0 and d>=0x25 and d<=0x28 then delivered[#delivered+1]={mem:read_u8(0x960b),d}end
end)
emu.register_frame_done(function()
 assert(taps)
 local starts={}
 for _,e in ipairs(entries)do if e[2]=="start"then starts[#starts+1]=e end end
 local wanted=nova and{0x25,0x27,0x28}or{0x25,0x28}
 local passed=#errors==0 and #starts>=#wanted and (not nova or (switched and second and stops.opening==1 and stops.regular>=2 and stops.planet>=1))
 for i,v in ipairs(wanted)do if not starts[i]or starts[i][3]~=v then passed=false end end
 for _,v in ipairs(wanted)do local seen=false;for _,d in ipairs(delivered)do if d[2]==v then seen=true end end;if not seen then passed=false end end
 local f=assert(io.open("wave-music-observer.json","w"));f:write('{"passed":'..tostring(passed)..',"entries":[')
 for i,e in ipairs(entries)do if i>1 then f:write(',')end;f:write(string.format('[%d,%q,%d]',table.unpack(e)))end
 f:write('],"delivered":[');for i,e in ipairs(delivered)do if i>1 then f:write(',')end;f:write('['..table.concat(e,',')..']')end
 f:write(string.format('],"intro_to_26":%s,"neptune_27":%s,"opening_stops":%d,"regular_stops":%d,"planet_stops":%d,"errors":[',tostring(switched),tostring(second),stops.opening,stops.regular,stops.planet));for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end;f:write(']}');f:close()
end)
if nova then dofile(assert(os.getenv("GYRUSS_CHALLENGE_SCRIPT")))else dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))end
