-- Issue isolated board commands through the main latch. Do not write sound RAM.
local m=manager.machine
local cpu=m.devices[':maincpu']
local mem=cpu.spaces.program
local z=m.devices[':audiocpu']
local sound=z.spaces.program
local frame=0
local file=assert(io.open('tempo.txt','w'))
local function send(n)
 mem:write_u8(0xc100,n)
 mem:write_u8(0xc080,n)
end
local start=0
local function sample(a,d)
 if start==0 then return end
 file:write(string.format('%d %d %04x %02x %04x\n',start,frame-start,a,d,z.state.PC.value))
end
local taps={}
for _,a in ipairs({0x6000,0x6001,0x6002,0x6004,0x600a,0x600b,0x6080,0x60b2})do
 taps[#taps+1]=sound:install_write_tap(a,a,'tempo-'..a,sample)
end
-- A fresh credit uses a dedicated tag. Repeat the regular warp after
-- that to prove the exception cannot latch into the next transition.
local opening=os.getenv('GYRUSS_FIRE_NOVA')=='1' and 0x2b or 5
local commands={[730]=5,[2800]=opening,[3240]=5,[3700]=0x25,[5000]=0x25,[1200]=0x15,[1201]=0x29,[1700]=0x2a,[2300]=0x26,[2620]=0x13}
emu.register_frame_done(function()
 frame=frame+1
 if frame<700 then return end
 assert(#taps>0)
 mem:write_u8(0xc000,0)
 if frame==700 then
  mem:write_u8(0xc180,0)
  m.devices[':sub'].spaces.program:write_u8(0x2000,0)
  mem:write_u8(0x9fa0,0xc3)
  mem:write_u16(0x9fa1,0x9fa0)
  cpu.state.PC.value=0x9fa0
 end
 if commands[frame+30] and frame~=1171 then start=0;send(0) end
 if commands[frame] then
  if frame~=1201 then start=frame end
  send(commands[frame])
 end
 if frame==2799 or frame==3239 then send(0xff) end
 -- Interrupt the repeat during the second phrase. No delayed handoff
 -- may replace the two-warps track when the intro would have finished.
 if frame==5500 then send(0x27) end
 if frame==5970 then file:close();m:exit() end
end)
