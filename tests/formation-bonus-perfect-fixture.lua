-- Test-only protection until ten perfect-entry awards have exercised the cap.
-- No ROM/register/counter/score writes. The observer separately declares its
-- entry-cohort hit states and one native death after the cap is reached.
local cpu=manager.machine.devices[":maincpu"];local mem=cpu.spaces["program"]
local awards=0;local blocked=0;local taps={};local frames=0;local captures={};local pending=nil
taps[1]=mem:install_read_tap(0x2a8d,0x2a8d,"bonus-fixture-award-count",function()
 local pc=cpu.state["PC"].value
 if(pc==0x2a8d or pc==0x2a8e)and mem:read_u8(0x9669)~=0 then awards=awards+1 end
end)
taps[2]=mem:install_write_tap(0x9000,0x9000,"bonus-fixture-temporary-protection",function(a,d)
 if awards<10 and d==240 and mem:read_u8(a)==255 and mem:read_u8(0x9669)~=0 then
  blocked=blocked+1;return 255
 end
end)
taps[3]=mem:install_read_tap(0x2b31,0x2b31,"bonus-fixture-render-capture",function()
 local pc=cpu.state["PC"].value
 if pc~=0x2b31 and pc~=0x2b32 then return end
 local iy=cpu.state["IY"].value;local code=mem:read_u8(iy+1)
 if(code==0x56 or code==0x57 or code==0x81 or code==0x95)and not captures[code]then
  captures[code]=true;pending=frames+6
 end
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if pending and frames>=pending then manager.machine.video:snapshot();pending=nil end
end)
dofile(assert(os.getenv("GYRUSS_BONUS_OBSERVER")))
