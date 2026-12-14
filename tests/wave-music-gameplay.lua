-- Read-only music observer layered on the complete ordinary-input gameplay scenario.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local taps,entries,delivered,errors={},{},{},{}
local pending=nil
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()
 local p=cpu.state["PC"].value;if p==a or p==a+1 then fn()end
end)end
tap(0x089a,"music-start",function()pending="start"end)
tap(0x08ad,"music-resume",function()pending="resume"end)
tap(0x5c5b,"music-selected",function()
 if not pending or mem:read_u8(0x9669)==0 then return end
 local stage=mem:read_u8(0x960b);local a=(cpu.state["AF"].value>>8)&255
 local phase=nova and stage%4 or(stage+1)%4
 local expected=pending=="start"and stage==0 and 0x25 or({0x26,0x27,0x28,0x25})[phase+1]
 if a~=expected then errors[#errors+1]="unexpected wave music command"end
 entries[#entries+1]={stage,pending,a};pending=nil
end)
taps[#taps+1]=mem:install_write_tap(0xc100,0xc100,"music-delivered",function(a,d)
 if mem:read_u8(0x9669)~=0 and d>=0x25 and d<=0x28 then delivered[#delivered+1]={mem:read_u8(0x960b),d}end
end)
emu.register_frame_done(function()
 assert(taps)
 local starts={}
 for _,e in ipairs(entries)do if e[2]=="start"then starts[#starts+1]=e end end
 local wanted=nova and{0x25,0x27,0x28}or{0x25,0x28}
 local passed=#errors==0 and #starts>=#wanted
 for i,v in ipairs(wanted)do if not starts[i]or starts[i][3]~=v then passed=false end end
 for _,v in ipairs(wanted)do local seen=false;for _,d in ipairs(delivered)do if d[2]==v then seen=true end end;if not seen then passed=false end end
 local f=assert(io.open("wave-music-observer.json","w"));f:write('{"passed":'..tostring(passed)..',"entries":[')
 for i,e in ipairs(entries)do if i>1 then f:write(',')end;f:write(string.format('[%d,%q,%d]',table.unpack(e)))end
 f:write('],"delivered":[');for i,e in ipairs(delivered)do if i>1 then f:write(',')end;f:write('['..table.concat(e,',')..']')end
 f:write('],"errors":[');for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end;f:write(']}');f:close()
end)
if nova then dofile(assert(os.getenv("GYRUSS_CHALLENGE_SCRIPT")))else dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))end
