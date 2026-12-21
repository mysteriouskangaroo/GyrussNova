-- Source-built launch and movement code, exercised with mapped-RAM fixtures.
-- No ROM writes. This test proves radial travel and time to the ship's orbit.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local view=nova and 0x9e50 or 0x9918
local index,total,returned,waiting=0,18*32,false,0
local current=nil
local errors={}
local faster_arrivals,fast_samples=0,0
local min_ratio,max_ratio=10,0
local function fail(message)
 if #errors<8 then errors[#errors+1]="case"..index..": "..message end
end
local done=mem:install_read_tap(0x9fa0,0x9fa0,"travel-return",function(a,d,m)
 if current then returned=true end
end)
local travel=mem:install_write_tap(view,view,"travel-position",function(a,d,m)
 if not current or current.phase=="spawn"then return end
 local pc=cpu.state["PC"].value
 if pc<0x21c5 or pc>0x21c8 then return end
 current.ticks=current.ticks+1
 local position=d*256+(cpu.state["HL"].value&255)
 if position<=0x2800 and not current.orbit_tick then current.orbit_tick=current.ticks end
end)
local function call_loop(count)
 -- LD B,count; PUSH BC; CALL2190; POP BC; DJNZ back; JP9FA0.
 local bytes={0x06,count,0xc5,0xcd,0x90,0x21,0xc1,0x10,0xf9,0xc3,0xa0,0x9f}
 for i,b in ipairs(bytes)do mem:write_u8(0x9fa8+i-1,b)end
 returned=false;waiting=0;cpu.state["SP"].value=0x9ff0;cpu.state["PC"].value=0x9fa8
end
local function setup()
 local stage=math.floor((index-1)/32)
 local angle=((index-1)*17)%256
 mem:write_u8(0xc180,0)
 mem:write_u8(0xa7fd,0) -- native bullet-update pause flag
 for a=0x9000,0x901f do mem:write_u8(a,0)end
 for a=0x9330,(nova and 0x93cf or 0x93af) do mem:write_u8(a,0)end
 for a=0x9800,0x981f do mem:write_u8(a,0)end
 for a=view,view+(nova and 39 or 31) do mem:write_u8(a,0)end
 if nova then
  -- The relocated views and the real-frame firing clock are set by
  -- the combat dispatcher in live play. This fixture enters at 2BB3.
  mem:write_u8(0x9e40,1);mem:write_u8(0x9e41,0)
  mem:write_u8(0x9eaf,10);mem:write_u8(0x9e35,84);mem:write_u8(0x9e36,0)
 end
 for a,d in pairs({[0x9000]=255,[0x9001]=angle,[0x900d]=angle,[0x9010]=255,[0x901f]=1,
   [0x9810]=160,[0x9813]=angle,[0x939e]=1,[0x91ae]=0,[0x90be]=0,[0x92ae]=40,[0x911e]=2,
   [0x908e]=8,[0x9605]=20,[0x960a]=stage,[0x905e]=14,[0x943c]=0,[0x9444]=4,[0x9400]=1})do mem:write_u8(a,d)end
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa3);mem:write_u8(0x9fa3,0xc3);mem:write_u16(0x9fa4,0x9fa3)
 mem:write_u16(0x9ff0,0x9fa0)
 current={phase="spawn",stage=stage,ticks=0};returned=false;waiting=0
 cpu.state["SP"].value=0x9ff0;cpu.state["IX"].value=0x9010;cpu.state["IY"].value=0x9810;cpu.state["PC"].value=0x2bb3
end
local function finish()
 done:remove();travel:remove()
 if nova and(faster_arrivals==0 or fast_samples==0)then errors[#errors+1]="no measured fast arrivals or30percent samples"end
 local f=assert(io.open("result.json","w"))
 f:write(string.format('{"passed":%s,"cases":%d,"nova":%s,"updates_per_distance_sample":10,"faster_arrivals":%d,"samples_at_least_130_percent":%d,"min_measured_speed_percent":%.6f,"max_measured_speed_percent":%.6f,"errors":[',tostring(#errors==0),index,tostring(nova),faster_arrivals,fast_samples,min_ratio*100,max_ratio*100))
 for i,e in ipairs(errors)do if i>1 then f:write(",")end;f:write(string.format('%q',e))end
 f:write(']}\n');f:close();machine:exit()
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 if current then
  if not returned then
   waiting=waiting+1
   if waiting>8 then fail("machine-code call did not return");finish()end
   return
  end
  if current.phase=="spawn"then
   if mem:read_u8(0x9330)~=255 then fail("bullet did not launch");finish();return end
   current.base=65536-mem:read_u16(0x4474+2*current.stage)
   current.speed=65536-(mem:read_u8(0x9337)*256+mem:read_u8(0x9338))
   current.start=mem:read_u8(view)*256+mem:read_u8(0x9333)
   current.phase="distance";call_loop(10);return
  elseif current.phase=="distance"then
   local after=mem:read_u8(view)*256+mem:read_u8(0x9333)
   local distance=current.start-after
   if distance~=10*current.speed or distance<=0 then fail("actual inward displacement disagrees with launch velocity")end
   local ratio=distance/(10*current.base)
   min_ratio=math.min(min_ratio,ratio);max_ratio=math.max(max_ratio,ratio)
   if ratio<1 or distance*100>10*current.base*(nova and 133 or 100)then fail("actual inward travel outside requested speed range")end
   if ratio>=1.30 then fast_samples=fast_samples+1 end
   current.phase="arrival";call_loop(70);return
  elseif current.phase=="arrival"then
   local gap=current.start-0x2800
   local expected=math.ceil(gap/current.speed)
   local normal=math.ceil(gap/current.base)
   if current.orbit_tick~=expected then fail("actual ticks to ship orbit disagree with travel speed")end
   if not current.orbit_tick or current.orbit_tick>normal then fail("bullet reaches ship orbit later than native")
   elseif current.orbit_tick<normal then faster_arrivals=faster_arrivals+1 end
  end
 end
 if #errors>0 or index==total then finish();return end
 index=index+1;setup()
end,"frame")
