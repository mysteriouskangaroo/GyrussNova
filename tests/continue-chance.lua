-- Continue on the last combat wave, then advance without choosing a new
-- planet. The next chance stage must still use that planet's sprite bank.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local sound=m.devices[":audiocpu"].spaces.program
local dev=dofile(assert(os.getenv("GYRUSS_DEV_CONTROLS")))({keyboard=false})
local sys=m.ioport.ports[":SYSTEM"].fields
local function r(a)return mem:read_u8(a)end
local function w(a,v)mem:write_u8(a,v)end
local frame,offer=0,0
local seeded,death,advanced=false,false,false
local taps,errors,seen={},{},{}
local log=assert(io.open("trace.log","w"))
local function trace(msg)
 log:write(frame," ",msg," stage ",r(0x9609)+1," phase ",r(0x960b)," batch ",r(0x960d)," state ",r(0x942c)," sound ")
 for i=0,6 do log:write(string.format("%02x",sound:read_u8(0x6000+i)))end
 log:write("\n");log:flush()
end
local function check(ok,msg)if not ok then errors[#errors+1]=msg;trace(msg)end end
local function tap(pc,fn)
 taps[#taps+1]=mem:install_read_tap(pc,pc,"continue-art"..pc,function()
  if cpu.state.PC.value==pc or cpu.state.PC.value==pc+1 then fn()end
 end)
end
tap(0x1fd9,function()
 if r(0x9669)==0 then return end
 if not seeded then
  seeded=true
  w(0x9629,14);w(0x962a,11);w(0x962b,14)
 end
 trace("restore "..r(0x962b))
end)
tap(0x910,function()
 if not seeded or death then return end
 death=true
 w(0x9600,1)
 -- Issue the real looping ray command and leave another in the backlog.
 w(0xc100,10);w(0xc080,10)
 w(0x9543,2);w(0x9544,10);w(0x9545,10)
 trace("last life")
end)
local stops,coins=0,0
local function checkCoin(count)
 check(coins==count,"credit command count "..coins.." expected "..count)
 check(sound:read_u8(0x6000)==1 or sound:read_u8(0x6002)==1,"credit sound missing on sound CPU")
end
taps[#taps+1]=mem:install_write_tap(0xc100,0xc100,"continue-sound",function(_,v)
 if frame>=600 and frame<680 or death and r(0x942c)==8 then
  trace("command "..v)
  if v==1 then coins=coins+1 end
  if death then
   check(v==0 or v==1,"unexpected audio during countdown")
   if v==0 and offer==0 then
    stops=stops+1
    check(sound:read_u8(0x6000)==10 or sound:read_u8(0x6002)==10,"fixture did not start the ray")
   end
  end
 end
end)
for _,pc in ipairs({0x2e0c,0x2e6c,0x2e72,0x2e76,0x2e80,0x2e8c})do
 tap(pc,function()
  if advanced and r(0x91ae)~=0 and not seen[r(0x960d)] then
   seen[r(0x960d)]=pc
   trace(string.format("renderer %04x",pc))
   check(pc==0x2e76,"wrong Jupiter sprite renderer")
  end
 end)
end
local function finish(done)
 local f=assert(io.open("result.json","w"))
 f:write('{"passed":',tostring(done and #errors==0),',"frames":',frame,',"errors":[')
 for i,msg in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',msg))end
 f:write(']}');f:close();m:exit()
end
local last=-1
emu.register_frame_done(function()
 assert(taps and dev.taps);frame=frame+1
 if frame==600 then sys["Coin 1"]:set_value(1) end
 if frame==606 then sys["Coin 1"]:set_value(0) end
 if frame==610 then checkCoin(1) end
 if frame==680 then sys["1 Player Start"]:set_value(1) end
 if frame==686 then sys["1 Player Start"]:set_value(0) end
 local state=r(0x942c)
 if seeded and last~=state then last=state;trace("state") end
 if death and state==8 then
  offer=offer+1
  if offer==1 or offer==10 then
   trace("offer")
   check(stops==1,"missing stop-all")
   -- Effect IDs, music selection and deferred effect. Odd offsets are
   -- initialization flags and can remain set for silent slots.
   for _,i in ipairs({0,2,4,6})do check(sound:read_u8(0x6000+i)==0,"stale audio "..i)end
  end
  if offer==10 then
   -- Fault injection: leave the stage intact but substitute Meptune's
   -- last combat wave for the cached planet in the active player's save.
   w(0x962b,2)
  elseif offer==12 then
   check(r(0x9406)==0,"expected no remaining credit")
   sys["Coin 1"]:set_value(1)
  elseif offer==18 then sys["Coin 1"]:set_value(0)
  elseif offer==22 then
   check(r(0x9406)==1,"coin did not credit")
   checkCoin(2)
  elseif offer==30 then sys["1 Player Start"]:set_value(1) end
 elseif offer>=30 and not advanced then
  sys["1 Player Start"]:set_value(0)
  if state==7 and r(0x9000)==255 then
   check(r(0x9609)==14 and r(0x960b)==14,"lost Jupiter on resume")
   advanced=dev.request()
  end
 elseif advanced and state==18 then
  check(r(0x9609)==15 and r(0x960b)==15,"wrong chance planet")
  check(seen[1] and seen[3],"missing special groups")
  finish(true);return
 end
 if frame==6000 then finish(false)end
end)
