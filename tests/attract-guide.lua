-- Observe real attract states, video cells, paired views and cabinet inputs.
local m=manager.machine
local mem=m.devices[":maincpu"].spaces.program
local sys=m.ioport.ports[":SYSTEM"].fields
local mode=assert(os.getenv("GUIDE_CASE"))
local free=mode=="free" or mode=="free-scores"
local minutes=assert(tonumber(os.getenv("GUIDE_MINUTES")))
local rate=assert(tonumber(os.getenv("GUIDE_RATE")))
if free then m.ioport.ports[":DSW1"].fields["Coin A"].user_value=0 end
local function r(a)return mem:read_u8(a)end
local function block(a,n)
 local b={}
 for i=0,n-1 do b[#b+1]=r(a+i)end
 return string.char(table.unpack(b))
end
local function cell(x,y)return 0x87a0-x*32+y end
local function drawn(x,y,g,c)
 local a=cell(x,y)
 return r(a)==g and r(a-0x400)==c
end
local frames,age,visits=0,0,0
local first,firstFull,second,full,pressed,exit,play,stars,resident
local last=-1
local log=assert(io.open("guide.log","w"))
local function trace(msg)
 log:write(frames," ",msg," state ",r(0x942b),"/",r(0x942c)," age ",age," free ",r(0x9440)," credits ",r(0x9406),"\n")
 log:flush()
end
local function finish(err)
 trace(err or "pass")
 local f=assert(io.open("result.json","w"))
 f:write(string.format('{"passed":%s,"frames":%d,"visits":%d,"error":%q}',tostring(not err),frames,visits,err or ""))
 f:close()
 m:exit()
end
local function check(v,msg)if not v then error(msg,0)end end
local function ships()
 for _,row in ipairs({{2,4,0xfa,6},{2,18,0x93,6},
   {10,7,0x93,5},{21,7,0x17,5},{22,7,0x6e,5},{23,7,0x6e,5},
   {10,9,0xfa,5},{22,9,0x76,5},{23,9,0x6e,5},
   {10,12,0x37,5},{19,12,0x0f,5},{25,12,0x37,5},
   {10,14,0x39,5},{15,14,0x73,5},{20,14,0x37,5},
   {3,21,1,33},{5,21,4,33},{7,21,16,33},{10,21,0x93,5},
   {3,24,105,33},{6,24,26,33},{10,24,0x0f,5},{10,26,0xee,5}})do
  check(drawn(table.unpack(row)),"wrong cell at "..row[1]..","..row[2])
 end
 for i,p in ipairs({4,7,13,12,4})do
  local a=0x9810+(i-1)*8
  check(r(a)>0 and r(a+1)==0xe4 and r(a+5)==0xe5 and r(a+2)%16==p and r(a+6)%16==p,"ship "..i)
 end
end
local function scores()
 for _,row in ipairs({{2,4,0xdc,6},{2,7,0xdc,1},{6,9,0x35,5},{12,9,0x35,5},
   {14,9,0xd3,5},{15,9,0xd3,5},{16,9,0xd3,5},{17,9,0x35,5},
   {2,11,0x6d,5},{2,18,0x93,6},{13,18,0x73,6},{21,18,0xb5,6},{25,18,0x37,6},
   {2,20,0xee,34},{3,20,0xf2,34},{2,21,0xf3,34},{3,21,0xf4,34}})do
  check(drawn(table.unpack(row)),"wrong score cell at "..row[1]..","..row[2])
 end
 local function digits(x,y,n,c)
  local value=tostring(n)
  for i=1,#value do
   check(drawn(x+i-1,y,r(0x3362+tonumber(value:sub(i,i))),c),"wrong award "..n)
  end
 end
 digits(2,9,1000,5)
 digits(8,9,1500,5)
 digits(19,9,5000,5)
 digits(6,21,25000,5)
 if rate>0 then
  for i,code in ipairs({0x97,0x9b})do
   check(drawn(2,23+i,code,0x22) and drawn(3,23+i,code,0xa2),"clock halves "..i)
  end
  digits(6,28,minutes,5)
  digits(6,24,rate,5)
  local dot=rate==1 and 18 or 19
  check(drawn(dot,24,0xd3,5) and drawn(dot+1,24,0x17,5) and r(cell(dot+2,24))==0x83,"tenths")
  check(drawn(6,26,0x37,5),"seconds caption")
 else
  check(drawn(2,26,0x39,1) and r(cell(2,24))==0x83,"disabled time bonus")
 end
 for a=0x9810,0x9837,8 do check(r(a)==0,"ship leaked onto score page")end
end
local function tick()
 frames=frames+1
 local state=mem:read_u16(0x942b)
 if last~=state then
  age=0;last=state;trace("phase")
  if state==0x601 then
   check(resident,"no scores before guide")
   visits=visits+1;first=nil;firstFull=nil;second=nil;full=nil
   if visits==2 then
    check(mode=="cycle" and play,"second guide without a demo")
   end
  elseif state==0x701 and visits>0 then
   check(mode=="cycle" and full and frames-full==909,"full page hold")
   exit=frames
  end
 end
 age=age+1
 if state==0x401 and age==40 then
  check(r(cell(2,17))==0x17,"rank 1")
  resident=block(0xa600,256)
  check(r(0xa600)==0x4d,"motion page before guide")
 end
 if state==0x601 then
  if not first and drawn(2,4,0xfa,6)then first=frames;trace("first")end
  if first and not second then
   local dt=frames-first
   if dt==120 then check(not drawn(2,18,0x93,6),"early formation reveal")end
   if dt==150 then check(drawn(2,18,0x93,6),"late formation reveal")end
   if dt==240 then
    ships();firstFull=frames;trace("ships");stars=block(0x9938,32)
   elseif dt==265 then m.video:snapshot()
   elseif dt==600 then
    ships();check(stars~=block(0x9938,32),"stars frozen")
   end
   if drawn(2,4,0xdc,6)then
    check(firstFull and frames-firstFull==937,"first hold plus page change")
    second=frames;trace("chain")
   end
  end
  if second then
   local dt=frames-second
   if dt==120 then check(drawn(2,18,0x93,6),"ending timing")end
   if dt==(rate>0 and 240 or 180) then
    scores();full=frames;trace("complete");stars=block(0x9938,32)
   end
   if full and frames-full==25 then
    m.video:snapshot()
    if visits==2 then finish();return end
   end
   if dt==600 then
    scores();check(stars~=block(0x9938,32),"score stars frozen")
   end
  end
  if not pressed and (mode=="coin" and age==650 or mode=="early" and age==3
      or mode=="free" and age==155 or mode=="between" and age==1187
      or mode=="scores" and age==1675 or mode=="free-scores" and age==1360)then
   check((r(0x9440)~=0)==free,"free play setting")
   pressed=frames;sys[free and "1 Player Start" or "Coin 1"]:set_value(1)
  end
 elseif pressed and not exit then
  exit=frames;check(exit-pressed<=10,"slow interruption")
 end
 if exit and frames-exit==6 then
  check(block(0xa600,256)==resident,"motion page not restored")
  for a=0x9810,0x9837,8 do check(r(a)==0,"stale demo ship")end
 end
 if pressed then
  local dt=frames-pressed
  if dt==6 then sys[free and "1 Player Start" or "Coin 1"]:set_value(0)end
  if not free and dt==90 then
   check(r(0x9406)==1 and r(0x942b)==2,"missing paid start")
   check(not drawn(2,4,0xfa,6) and not drawn(3,24,105,33) and not drawn(2,20,0xee,34) and not drawn(2,24,0x97,34),"stale guide")
   m.video:snapshot();sys["1 Player Start"]:set_value(1)
  end
  if dt==96 then sys["1 Player Start"]:set_value(0)end
 end
 if state==0x703 and age==20 and visits>0 then
  check(block(0xa600,256)==resident,"motion page at gameplay")
  if mode=="cycle" then
   check(r(0x9669)==0,"expected demo");play=true
  else
   check(pressed and exit and r(0x9669)~=0,"expected real player")
   finish();return
  end
 end
 if frames>8500 then finish("timeout")end
end
emu.register_frame_done(function()
 local ok,err=pcall(tick)
 if not ok then finish(err) end
end)
