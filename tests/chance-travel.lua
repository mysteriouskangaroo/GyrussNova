-- Observer only: native joystick/fire input driver, no writes to ROM/RAM.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local taps={}
local frames,start,done,banner=nil,nil,nil,nil
frames=0
local trace,sounds,warps={},{},{}
local warp=nil
local label,erased=false,false
local erase_frame,banner_frame=-1,-1
local function tap(a,name,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,name,function()
  local pc=cpu.state["PC"].value;if pc==a or pc==a+1 then fn()end
 end)
end
local function playing()return mem:read_u8(0x9669)~=0 end
tap(0x404e,"warp-begin",function()
 if playing()and not start then warp={begin=frames,ticks=0} end
end)
tap(0xda2,"warp-done",function()
 if not warp then return end
 warps[#warps+1]={frames-warp.begin,warp.ticks}
 warp=nil
end)
tap(0xb71,"travel-begin",function()if playing()and not start then start=frames;machine.video:snapshot()end end)
tap(0x1be0,"native-travel-tick",function()
 if warp then warp.ticks=warp.ticks+1 end
 if not playing()or not start or done then return end
 trace[#trace+1]={mem:read_u8(0x900c),mem:read_u8(0x9810),mem:read_u8(0x9465),mem:read_u8(0x943b),mem:read_u8(0x9013),frames-start}
end)
tap(0x38,"travel-caption",function()
 if not playing()or not start or done then return end
 local de=cpu.state["DE"].value
 if de>=0x120 and de<=0x125 then label=true end
 if de==0x320 and not erased then erased=true;erase_frame=frames-start end
 if de==0x114 then banner_frame=frames-start end
end)
taps[#taps+1]=mem:install_write_tap(0xc100,0xc100,"travel-music",function(a,d,_)
 if playing()and start and not done then sounds[#sounds+1]=d end
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if not start then return end
 local mode=mem:read_u8(0x942c)
 if frames-start==5 or frames-start==40 or frames-start==(os.getenv("GYRUSS_FIRE_NOVA")=="1" and 100 or 200) then machine.video:snapshot()end
 if mode==15 and not done then done=frames;machine.video:snapshot()end
 if done and frames-done==25 then machine.video:snapshot()end
 if mode~=17 then return end
 local has29=false;for _,n in ipairs(sounds)do if n==0x29 then has29=true end end
 local f=assert(io.open("travel.json","w"))
 f:write(string.format('{"passed":%s,"travel_frames":%d,"banner_and_transition_frames":%d,"label":%s,"caption_erased":%s,"music29":%s,"erase_frame":%d,"banner_frame":%d,"trace":[',tostring(label and erased and has29 and #trace>150),done-start,frames-done,tostring(label),tostring(erased),tostring(has29),erase_frame,banner_frame))
 for i,t in ipairs(trace)do if i>1 then f:write(',')end;f:write('['..table.concat(t,',')..']')end
 f:write('],"warps":[')
 for i,t in ipairs(warps)do if i>1 then f:write(',')end;f:write('['..table.concat(t,',')..']')end
 f:write(']}');f:close();machine:exit()
end)
dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))
