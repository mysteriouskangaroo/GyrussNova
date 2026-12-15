-- Real cold boot, read-only title observer; no game memory or input changes.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces.program
local frames,checks,draws,failures=0,0,0,0;local errors,taps={},{}
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()
 local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end
end)end
tap(0x057f,'title-sum-entry',function()checks=checks+1 end)
tap(0x058f,'title-draw-passed',function()draws=draws+1 end)
tap(0x4876,'title-sum-failure',function()failures=failures+1 end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if frames~=600 then return end
 local f=assert(io.open('title-video.bin','wb'))
 for a=0x8000,0x87ff do f:write(string.char(mem:read_u8(a)))end;f:close()
 for column=0,27 do for row=0,6 do
  local a=0x8444+32*column+row;local code=mem:read_u8(0x3398+column*7+row)
  if mem:read_u8(a)~=code or mem:read_u8(a-1024)~=0x25 then
   if #errors<8 then errors[#errors+1]=string.format('logo cell%04X got%02X/%02X expected%02X/25',a,mem:read_u8(a),mem:read_u8(a-1024),code)end
  end
 end end
 m.video:snapshot()
 local passed=#errors==0 and checks>0 and draws>0 and failures==0
 f=assert(io.open('result.json','w'));f:write(string.format('{"passed":%s,"frames":%d,"logo_cells":196,"checksum_entries":%d,"draw_entries":%d,"failure_entries":%d,"errors":[',tostring(passed),frames,checks,draws,failures))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
 f:write(']}');f:close();m:exit()
end)
