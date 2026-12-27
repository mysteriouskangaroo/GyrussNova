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
local board=tonumber(os.getenv("NOVA_INPUT_BOARD") or "1")
local dev=nil
local requested=false
if board>1 then
 dev=dofile(assert(os.getenv("GYRUSS_DEV_CONTROLS")))({keyboard=false})
end
local first={}
-- The paired fixture supplies only the power-up flag. Controls, allocation,
-- firing, motion, conversion and video writes still run in the game.
local paired=os.getenv("NOVA_PAIRED")=="1"
local count=paired and 2 or 1
local observed,requests={},{}
local errors=0
local function check(v) if not v then errors=errors+1 end end
local function r(a) return mem:read_u8(a) end
local function seen(k,video)
 if start and not first[k] then first[k]=frame-start+(video and 1 or 0) end
end
local taps={}
taps[2]=mem:install_write_tap(0xa701,0xa701,"fire-publish",function(_,d)
 if not start or d==0 then return end
 requests[frame-start]=d
 if d>=128 then
  local offset=d&24
  local slot=0xa300-r(0xa700)*512+offset
  for i=0,count-1 do
   local a=slot+i*4
   check(r(a+1)==0x5b and r(a+2)==8)
   check(r(a+3)==((r(0x9001)+(paired and (i*6-3) or 0))&255))
  end
 end
end)
-- Observe all 48 hardware slots, including replacements within a frame.
taps[1]=sub:install_write_tap(0x4040,0x40ff,"player-video",function(a,d)
 if not start or a%4~=3 then return end
 local code=sub:read_u8(a-2)
 if code==0x5b and sub:read_u8(a-1)==8 then
  seen("shot_video",true)
  local key=(sub:read_u8(a-3)<<8)|d
  observed[key]=(observed[key] or 0)+1
 end
 if code==4 and (sub:read_u8(a-1)&0xfc)==0x40 and d~=0x7b then seen("ship_video",true) end
end)
emu.register_frame_done(function()
 assert(taps)
 frame=frame+1
 if frame==600 or frame==606 then system["Coin 1"]:set_value(frame==600 and 1 or 0)end
 if frame==640 or frame==646 then system["1 Player Start"]:set_value(frame==640 and 1 or 0)end
 if dev and not requested and r(0x9669)~=0 and r(0x942b)==3 and r(0x942c)==7 and r(0x9000)==255 then
  requested=dev.request(board)
 end
 if not start and frame>760 and r(0x9609)+1==board and r(0x942b)==3 and r(0x942c)==target and r(0x9000)==255 and r(0x943f)==0 then
  if dev then
   assert(requested and not dev.pending() and r(0x9b2d)==r(0x4122+math.floor((board-1)/24)))
  end
  start=frame
  angle=r(0x9001)
  assert(angle==0x40 and r(0x9803)==0x7b and r(0x9300)==0)
  if paired then mem:write_u8(0x930e,1) end
  p["P1 Button 1"]:set_value(1)
  p["P1 "..dir]:set_value(1)
 elseif start then
  local bank=0xa000+r(0xa700)*512
  -- Three rising edges fill all slots. The fourth must not create a ghost.
  local n=frame-start
  p["P1 Button 1"]:set_value(n%2==0 and 1 or 0)
  local new=n%2==1 and n<=5
  check(requests[n-1]==(new and (128+(n-1)*4+count) or 1))
  if new then
   local o=(n-1)*4
   check(r(0x9300+2*o)==256-count)
   for i=0,count-1 do
    local a=0xa300-r(0xa700)*512+o+i*4
    check(observed[(r(a)<<8)|r(a+3)]==1)
    check(r(0x9900+o+i*4)==45)
   end
  end
  observed={}
  if n==2 then check(r(0x9900)==50) end
  if frame==start+2 then p["P1 "..dir]:set_value(0) end
  if r(0x942f)&16~=0 then seen("button") end
  if r(0x942f)&3~=0 then seen("stick") end
  if r(0x9001)~=angle then seen("turn") end
  if r(0x9300)~=0 then seen("fire") end
  if r(bank+3)~=0x7b then seen("ship_copy") end
  if r(bank+0x101)==0x5b then seen("shot_copy") end
  if frame==start+7 then
   local f=assert(io.open("input-latency.txt","w"))
   for _,k in ipairs({"button","fire","shot_copy","shot_video","stick","turn","ship_copy","ship_video"})do
    f:write(k,"=",first[k] or 0," ")
   end
   f:write("errors=",errors)
   f:close()
   m:exit()
  end
 end
end)
