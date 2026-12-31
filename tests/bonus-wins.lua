-- Exercise the real banner, dual-CPU transfer, results queue and cleanup.
-- Only the board selection and earned hit count are test inputs.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local dev=dofile(assert(os.getenv("GYRUSS_DEV_CONTROLS")))({keyboard=false})
local cases=dofile(assert(os.getenv("NOVA_WINS")))
local taps,frame,index,age={},0,1,0
local requested,entered,checked=false,false,false
local log=assert(io.open("wins.log","w"))
local function r(a) return mem:read_u8(a) end
local function info(msg)
 log:write(frame," ",index," ",msg,"\n")
 log:flush()
end
local function check(ok,msg)
 if not ok then info("FAIL "..msg) m:exit() end
end
local function tap(pc,fn)
 taps[#taps+1]=mem:install_read_tap(pc,pc,"win"..pc,function()
  if cpu.state.PC.value==pc or cpu.state.PC.value==pc+1 then fn() end
 end)
end
tap(0x4ea,function() check(not requested,"reset") end)
local seen,groups,targets={},{},0
local renderers={0x2e0c,0x2e6c,0x2e72,0x2e76,0x2e80,0x2e8c}
local pending,painted=nil,{}
-- Follow each chance paint through dispatch. Intermediate ticks that
-- skip painting do not count as evidence for the released group.
tap(0x3171,function()
 if requested and r(0x91ae)~=0 then pending=r(0x960d) end
end)
local function paintedBy(pc)
 if not pending then return end
 local batch=pending
 pending=nil
 local board=cases[index].board
 local special=(r(0x9ead)&64)~=0 or batch%2==1
 local expected=special and renderers[((board-1)%24)//4+1] or 0x2d81
 check(pc==expected,string.format("board %d batch %d renderer %04x expected %04x",board,batch,pc,expected))
 painted[batch]=true
end
for _,pc in ipairs(renderers)do tap(pc,function()paintedBy(pc)end)end
tap(0x2d81,function()paintedBy(0x2d81)end)
local started,peak,updates,late=nil,0,0,0
tap(0x103,function()
 if requested and r(0x91ae)~=0 then
  check(not started,"nested chance update")
  started=emu.time()
 end
end)
tap(0x1a8,function()
 if started then
  local elapsed=emu.time()-started
  started=nil
  peak=math.max(peak,elapsed)
  updates=updates+1
  if elapsed>0.0165 then late=late+1 end
 end
end)
tap(0x0464,function()
 if not requested or r(0x91ae)==0 then return end
 local id,policy=r(0x9b2f),r(0x9ead)
 local planet=(id%24)//4
 check(id<48 and (id>=24 or (id<20 and policy&192==192)),"illegal chance source "..id)
 if policy&128~=0 then
  check(not seen[planet],"repeated source planet")
  seen[planet]=true
 end
 groups[#groups+1]=id
 local count=cpu.state.AF.value>>8
 check(count==10 and r(0x97d0)==10,"incomplete group")
 targets=targets+count
end)
tap(0xc2a,function()
 if requested then
  local c=cases[index]
  check(r(0x9609)+1==c.board,"wrong board")
  check(#groups==4 and targets==40,"wrong target count "..targets)
  for batch=1,4 do check(painted[batch],"missing sprite group "..batch) end
  pending,painted=nil,{}
  info("catalog "..table.concat(groups,","))
  seen,groups,targets={},{},0
  check(r(0xa7f6)==0,"unfinished transfer")
  mem:write_u8(0x917e,c.partial and 0x14 or 0x40)
  entered=true
 end
end)
local function row(y,expected)
 for i=1,24 do
  local addr=0x8760+y-(i-1)*32
  local code=expected and expected[i] or 0x83
  check(r(addr)==code and (code==0x83 or r(addr-0x400)==1),
   string.format("tile %04X got %02X palette %02X expected %02X",addr,r(addr),r(addr-0x400),code))
 end
end
local sys=m.ioport.ports[":SYSTEM"].fields
emu.register_frame_done(function()
 assert(taps and dev.taps)
 frame=frame+1
 if frame==600 then sys["Coin 1"]:set_value(1) elseif frame==606 then sys["Coin 1"]:set_value(0)
 elseif frame==640 then sys["1 Player Start"]:set_value(1) elseif frame==646 then sys["1 Player Start"]:set_value(0) end
 local c=cases[index]
 local state=r(0x942c)
 if not requested and r(0x9669)~=0 and r(0x942b)==3 and state==7 and r(0x9000)==255 then
  info("board "..c.board)
  requested=dev.request(c.board)
  check(requested,"request")
 end
 if entered and state==18 then
  age=age+1
  if age==12 or age==225 then
   if age==12 then m.video:snapshot() end
   row(14,c.first)
   row(16,c.second)
   if not c.partial then check(r(0x8692)==r(0x3362+math.min(3,(c.board+23)//24)),"tier") end
   checked=true
  end
 elseif checked then
  check(age==255,"results duration "..age)
  row(14)
  row(16)
  info("cleared")
  index=index+1
  if not cases[index] then
   info(string.format("updates %d peak %.3f ms late %d",updates,peak*1000,late))
   check(updates>0 and late==0,"chance update timing")
   info("PASS") m:exit() return
  end
  requested,entered,checked,age=false,false,false,0
 end
 check(frame<32000,"timeout in state "..state)
end)
