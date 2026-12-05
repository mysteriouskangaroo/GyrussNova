-- Add a read-only speed observer to the existing real-input gameplay scenario.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local frames,shots,fast=0,0,0
local minimum,maximum=1000,0
local bins={0,0,0,0}
local observer=mem:install_write_tap(0x9330,0x93a0,"live-speed-range",function(a,d,m)
 local pc=cpu.state["PC"].value
 if frames<=700 or a%16~=0 or d~=255 or pc<0x2cfc or pc>0x2d04 or mem:read_u8(0x9669)==0 then return end
 local base=65536-mem:read_u16(0x4474+2*mem:read_u8(0x960a))
 local speed=65536-(mem:read_u8(a+7)*256+mem:read_u8(a+8))
 local percent=100*speed/base
 shots=shots+1;minimum=math.min(minimum,percent);maximum=math.max(maximum,percent)
 if percent>=130 then fast=fast+1 end
 local bin=percent<110 and 1 or(percent<120 and 2 or(percent<130 and 3 or 4))
 bins[bin]=bins[bin]+1
end)
emu.register_frame_done(function()
 assert(observer) -- retain the tap across Lua garbage collection
 frames=frames+1
 if frames>=15000 then
  local passed=shots>20 and fast>0 and minimum>=100 and maximum<=133
  local f=assert(io.open("live-speed.json","w"))
  f:write(string.format('{"passed":%s,"frames":%d,"shots":%d,"minimum_percent":%.6f,"maximum_percent":%.6f,"shots_at_least_130_percent":%d,"bins_100_110_120_130_133":[%s]}\n',tostring(passed),frames,shots,minimum,maximum,fast,table.concat(bins,",")))
  f:close()
 end
end,"frame")
-- Keep the observer alive, and use exactly the shared scenario's controls.
assert(observer)
dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))
