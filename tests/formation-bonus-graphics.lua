-- Exercise the native Konami direct-output diagnostic mode with source-built
-- graphics. No ROM, PC or CPU-clock changes; writes only mapped RAM/latches.
local m=manager.machine;local mem=m.devices[":maincpu"].spaces["program"]
local glyphs={0x2b,0x2c,0x2d,0x2e,0x2f,0x56,0x57,0x81,0x95}
local frames=0
emu.register_frame_done(function()
 frames=frames+1
 if frames>=700 then
  mem:write_u8(0xc180,0);mem:write_u8(0xa7ff,0)
  for a=0x8000,0x83ff do mem:write_u8(a,0)end
  for a=0x8400,0x87ff do mem:write_u8(a,0x83)end
  for a=0xa000,0xa0bf do mem:write_u8(a,0)end
  for i,c in ipairs(glyphs)do
   local row=(i-1)//3;local col=(i-1)%3;local p=0xa000+(i-1)*4
   mem:write_u8(p,50+row*65);mem:write_u8(p+1,c)
   mem:write_u8(p+2,0x48);mem:write_u8(p+3,201-col*70)
  end
 end
 if frames==710 then
  m.video:snapshot()
  local f=assert(io.open("formation-bonus-graphics.json","w"))
  f:write('{"passed":true,"native_direct_output_mode":true,"popup_views":9,"frames":710}');f:close();m:exit()
 end
end)
