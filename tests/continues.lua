-- Force last lives and qualifying scores, then drive actual cabinet inputs.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local sys=m.ioport.ports[":SYSTEM"].fields
local stick=m.ioport.ports[":P1"].fields
local function r(a)return mem:read_u8(a)end
local function w(a,v)mem:write_u8(a,v)end
local function bytes(a,n)
 local s=""
 for i=0,n-1 do s=s..string.format("%02x",r(a+i)) end
 return s
end
local frames,run,age,last,started,done=0,0,0,-1,false,false
local errors={}
local log=assert(io.open("transition.log","w"))
local function trace(s)
 log:write(frames," ",s," p",r(0x9662)+1," lives ",r(0x9600)," credits ",r(0x9406)," timer ",bytes(0x97c9,3)," score ",bytes(0x9b30,10)," best ",bytes(0x9b40,8),"\n")
 log:flush()
end
local function check(ok,msg)
 if not ok then errors[#errors+1]=msg;trace(msg) end
end
local function finish()
 local f=assert(io.open("result.json","w"))
 f:write('{"passed":',tostring(done and #errors==0),',"frames":',frames,',"runs":',run,',"errors":[')
 for i,msg in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',msg))end
 f:write(']}');f:close();m:exit()
end
local start={"1 Player Start","2 Players Start"}
local function pulse(port,key,now,at,n)
 if now==at then port[key]:set_value(1)elseif now==at+(n or 5)then port[key]:set_value(0)end
end
local taps={}
local function tap(pc,fn)
 taps[#taps+1]=mem:install_read_tap(pc,pc,"continue"..pc,function()
  if cpu.state.PC.value==pc or cpu.state.PC.value==pc+1 then fn()end
 end)
end
local saved,other,high,stage,offered,entered
local live={[0]=0,[1]=0}
local function ticks()return r(0x9606)+mem:read_u16(0x9607)*60 end
local function check_report(p)
 local cs=(live[p]*33+10)//20
 local time=string.format("%02d:%02d:%02d.%02d",cs//360000,(cs//6000)%60,(cs//100)%60,cs%100)
 for j=1,#time do
  local a=0x85eb-32*(j-1)
  local c=time:sub(j,j)
  local glyph=c==":" and 0xf9 or c=="." and 0xf8 or r(0x3362+tonumber(c))
  check(r(a)==glyph and r(a-0x400)==(tonumber(c) and 1 or 33),"time digit "..j)
 end
 for j=0,7 do
  local digit=({[0]=0x83,[1]=0x83,[2]=r(0x3364),[3]=r(0x3362+run)})[j] or r(0x3362)
  check(r(0x85c8-32*j)==digit,"score digit "..j)
 end
 check(ticks()==live[p],"countdown changed time")
 check(r(0xa600)==0x4d,"motion page missing")
end
tap(0x08b3,function()
 local p=r(0x9662)
 if r(0x9669)~=0 and r(0x9000)==255 then live[p]=live[p]+1 end
end)
local survivors,other_ring,armor
local function ring(offset)
 local s=""
 for i=0,35 do s=s..string.char(r(0x90b0+i*16+offset))end
 return s
end
tap(0x09d2,function()
 if not started then return end
 survivors=ring(0):gsub("[^\255]",string.char(0))
 other_ring=ring(6-r(0x9662))
 armor=bytes(0x9780,72)
end)
-- Let the normal restore select a later loop for P1.
local seeded=false
tap(0x1fd9,function()
 if not seeded and r(0x9669)~=0 then
  seeded=true;w(0x9629,29);w(0x962a,10);w(0x962b,5)
 end
end)
tap(0x910,function()
 if not started then return end
 run=run+1
 w(0x9600,1)
 local p=r(0x9662)
 check(ticks()==live[p],"active timer "..ticks().." expected "..live[p])
 local score=0x9b30+5*p
 for i=0,4 do w(score+i,0)end
 w(score+2,0x20+run)
 w(0x9604,0x25)
 w(0x940d,0x50)
 stage=r(0x9609)
 other=bytes(0x9b35-5*p,5)
 high=bytes(0x940b,5)
 trace("death "..run)
end)
tap(0x4ea,function()if started then check(false,"reset")end end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 pulse(sys,"Coin 1",frames,600)
 pulse(sys,"Coin 1",frames,635)
 pulse(sys,start[2],frames,680)
 local state=r(0x942c)
 if r(0x9669)~=0 and r(0x942b)==3 then
  if state~=last then age=0;last=state;trace("state "..state)end
  age=age+1
  if age==1 and state~=8 then
   for _,key in ipairs(start)do sys[key]:set_value(0)end
   stick["P1 Up"]:set_value(0)
   stick["P1 Button 1"]:set_value(0)
  end
  local p=r(0x9662)
  if state==7 then
   started=true
   if age==1 and (run==1 or run==3 or run==4)then
    check(p==(run==1 and 0 or 1),"wrong player")
    check(r(0x9600)==r(0x9441) and r(0x9604)==0,"lives and milestone")
    check(r(0x9609)==stage,"stage changed")
    check(ring(0)==survivors and ring(5+p)==survivors,"parked enemies changed")
    check(ring(6-p)==other_ring,"other player ring changed")
    check(bytes(0x9780,72)==armor,"armor changed")
    check(bytes(0x9b30+5*p,5)=="0000000000","score reset")
    check(bytes(0x9b35-5*p,5)==other and bytes(0x940b,5)==high,"other score or high score")
    check(bytes(0x9b45,3)=="838383" and r(0x9b42)==0x20+run and r(0x9b3a)==stage+1,"blank rank")
    check(r(0x9406)==0,"charge")
    m.video:snapshot()
   end
   if run==2 and age==1 then check(p==1,"P2 handoff")end
   if age==80 and run==0 then sys[start[1]]:set_value(1) end
   if age==80 and run==3 then w(0x9440,255);sys[start[2]]:set_value(1)end
  elseif state==8 then
   if age==1 then
    saved=bytes(0x9620+p*32,32)
    offered=frames
   end
   if age==15 then
    check_report(p)
    check(bytes(0x9620+p*32,32)==saved,"offer changed turn save")
    check(r(0x8755)==0xc3 and r(0x8776)==r(0x3363+p) and r(0x8719)==0x29,"two-line cancel label")
    check(r(0x85d6)==(run>=4 and r(0x3363+p) or 0x34),"payment label")
   end
   if age==15 then trace("offer");m.video:snapshot()end
   if run==1 then
    if age==2 then w(0x9449,0x11);w(0x9448,0)end
    pulse(sys,start[2],age,17)
    if age==28 then sys[start[1]]:set_value(0)end
    pulse(sys,start[1],age,36)
    pulse(sys,"Coin 1",age,72,12)
    if age==78 then check(r(0x97ca)==16 and r(0x97c9)>50 and r(0x9406)==0,"partial coin")end
    pulse(sys,"Coin 1",age,108,20)
    if age==116 then check_report(p);trace("coin");m.video:snapshot();check(r(0x97ca)==16 and r(0x9406)==1,"coin refill")end
    if age==127 then check(r(0x97c9)<48,"held coin")end
    if age==129 then w(0x9449,0x01);w(0x9448,0)end
    pulse(sys,start[2],age,135)
    pulse(sys,start[1],age,154)
   elseif run==2 then
    pulse(stick,"P1 Up",age,22,12)
    pulse(sys,start[1],age,25)
   elseif run==3 then
    pulse(sys,"Coin 1",age,25)
    pulse(sys,start[1],age,42)
    pulse(sys,start[2],age,60)
   elseif run==4 then
    if age==26 then sys[start[2]]:set_value(0)end
    pulse(sys,start[2],age,42)
   elseif run==5 then
    if age==599 then check(r(0x97ca)==1,"expiry")end
   end
  elseif state==2 and age==1 and run>0 then
   local expected=({154,0,60,42})[run]
   if run~=2 then
    check(frames-offered==expected,"held or incorrect Start accepted")
    local turn=bytes(0x9620+p*32,32)
    check(turn:sub(3,8)==saved:sub(3,8) and turn:sub(11)==saved:sub(11),"progress changed")
   end
  elseif state==9 and age==1 then
   check(frames-offered==(run==2 and 25 or 600),"cancel or expiry time")
  elseif state==10 then
   if age==1 then entered=frames;check(run==2 or run==5,"unexpected initials")end
   if age==12 then m.video:snapshot()end
   if run==2 then
    pulse(stick,"P1 Up",age,16)
    pulse(stick,"P1 Button 1",age,26,10)
    pulse(stick,"P1 Down",age,40)
    if age==46 then check(r(0x9419)==27,"back option");m.video:snapshot()end
    pulse(stick,"P1 Button 1",age,56)
    if age==62 then check(r(0x941a)==3,"back one")end
    pulse(stick,"P1 Down",age,66)
    pulse(sys,start[2],age,76)
    pulse(stick,"P1 Up",age,84,34)
    pulse(sys,start[1],age,120)
    pulse(stick,"P1 Button 1",age,130)
   else
    pulse(sys,start[1],age,20)
    pulse(stick,"P1 Down",age,30)
    if age==40 then check(r(0x9419)==27,"timeout setup")end
   end
  elseif state==11 and age==1 then
   if run==5 then check(frames-entered==3600,"absolute initials deadline")end
   check(bytes(0x9b45,3)==(run==2 and "83c434" or "348383"),"confirmed letters")
  end
 elseif started then
  done=run==5
  trace("exit")
  finish()
 end
 if frames==11500 then finish()end
end)
