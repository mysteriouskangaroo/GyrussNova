-- Inject a two-frame turn and a single fire edge through the normal controls.
-- Frame 1 is the first completed frame after the frame-done input request.
local m=manager.machine
local mem=m.devices[":maincpu"].spaces.program
local sub=m.devices[":sub"].spaces.program
local system=m.ioport.ports[":SYSTEM"].fields
local p=m.ioport.ports[":P1"].fields
local dir=os.getenv("NOVA_TURN") or "Left"
local target=tonumber(os.getenv("NOVA_INPUT_STATE") or "7")
local frame,start,angle=0,nil,nil
local first={}
local function r(a) return mem:read_u8(a) end
local function seen(k,video)
 if start and not first[k] then first[k]=frame-start+(video and 1 or 0) end
end
local taps={}
-- Observe all 48 hardware slots, including replacements within a frame.
taps[1]=sub:install_write_tap(0x4040,0x40ff,"player-video",function(a,d)
 if not start or a%4~=3 then return end
 local code=sub:read_u8(a-2)
 if code==0x5b and sub:read_u8(a-1)==8 then seen("shot_video",true) end
 if code==4 and (sub:read_u8(a-1)&0xfe)==0x40 and d~=0x7b then seen("ship_video",true) end
end)
emu.register_frame_done(function()
 assert(taps)
 frame=frame+1
 if frame==600 or frame==606 then system["Coin 1"]:set_value(frame==600 and 1 or 0)end
 if frame==640 or frame==646 then system["1 Player Start"]:set_value(frame==640 and 1 or 0)end
 if not start and frame>760 and r(0x942b)==3 and r(0x942c)==target and r(0x9000)==255 and r(0x943f)==0 then
  start=frame
  angle=r(0x9001)
  assert(angle==0x40 and r(0x9803)==0x7b and r(0x9300)==0)
  p["P1 Button 1"]:set_value(1)
  p["P1 "..dir]:set_value(1)
 elseif start then
  local bank=0xa000+r(0xa700)*512
  if frame==start+1 then p["P1 Button 1"]:set_value(0) end
  if frame==start+2 then p["P1 "..dir]:set_value(0) end
  if r(0x942f)&16~=0 then seen("button") end
  if r(0x942f)&3~=0 then seen("stick") end
  if r(0x9001)~=angle then seen("turn") end
  if r(0x9300)~=0 then seen("fire") end
  if r(bank+3)~=0x7b then seen("ship_copy") end
  if r(bank+0x101)==0x5b then seen("shot_copy") end
  if frame==start+6 then
   local f=assert(io.open("input-latency.txt","w"))
   for _,k in ipairs({"button","fire","shot_copy","shot_video","stick","turn","ship_copy","ship_video"})do
    f:write(k,"=",first[k] or 0," ")
   end
   f:close()
   m:exit()
  end
 end
end)
