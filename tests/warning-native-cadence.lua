-- Public native3530 entry, declared RAM/register fixtures; no ROM patches.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local clocks={0,42,121,254,255};local index=0;local frames=0;local cases={};local active=false
-- Prequeue the two five-ship streams at their native RAM destination.
local function queue_first_batch()
 mem:write_u8(0x97d0,10)
 for i=0,9 do
  local p=0x97d1+3*i
  mem:write_u8(p,i<5 and 0xd0 or 0xb0)
  mem:write_u8(p+1,i<5 and 0 or 128)
  mem:write_u8(p+2,(i<5 and 1 or 8)+14*(i%5))
 end
 mem:write_u16(0x9b0c,0x97d1)
end
local function setup(clock)
 mem:write_u8(0xc180,0)
 for a=0x9000,0x967f do mem:write_u8(a,0)end
 for a=0x9780,0x995f do mem:write_u8(a,0)end
 for a=0x9b00,0x9b2f do mem:write_u8(a,0)end
 for a=0x9e00,0x9eaf do mem:write_u8(a,0)end
 mem:write_u8(0x9000,255);mem:write_u8(0x942b,3);mem:write_u8(0x942c,7);mem:write_u8(0x9669,1)
 mem:write_u8(0x9b02,128);mem:write_u8(0x9b0e,3);mem:write_u8(0x9b2c,clock)
 queue_first_batch();mem:write_u16(0x9b10,0x85e0);mem:write_u8(0x9b19,0x74)
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=0x3530
end
emu.register_frame_done(function()
 frames=frames+1;if frames<700 then return end
 if active then
  cases[#cases+1]={clock=clocks[index],batch=mem:read_u8(0x960d),returned=cpu.state.PC.value==0x9fa0}
 end
 if index==#clocks then
  local passed=true;for _,c in ipairs(cases)do if c.batch~=1 or not c.returned then passed=false end end
  local f=assert(io.open('result.json','w'));f:write('{"passed":'..tostring(passed)..',"cases":[')
  for i,c in ipairs(cases)do if i>1 then f:write(',')end
   f:write(string.format('{"clock":%d,"batch":%d,"returned":%s}',c.clock,c.batch,tostring(c.returned)))
  end
  f:write(']}');f:close();m:exit();return
 end
 index=index+1;setup(clocks[index]);active=true
end)
