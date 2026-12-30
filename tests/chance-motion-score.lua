-- Source-built movement and score calls; test state/stubs use mapped RAM only.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]

-- Support current five-byte scores and preserved source-built six-digit controls.
local wide_score=mem:read_u16(0x06c1)==0x9b30
local function score_addr(p)return wide_score and(0x9b30+p*5)or(0x9663+p*3)end

local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local batches=nova and dofile(assert(os.getenv("GYRUSS_BATCHES")))
local cases,selectors={},{}
for _,stage in ipairs({2,6,10,14,18,22})do for batch=0,3 do
 local p=mem:read_u16(0x5152+2*(stage*4+batch))
 if nova then
  for _,record in ipairs(batches[p]) do selectors[record[2]&127]=true end
 else
  for i=0,mem:read_u8(p)-1 do selectors[mem:read_u8(p+2+3*i)&127]=true end
 end
end end
for route in pairs(selectors)do for side=0,1 do for _,speed in ipairs(nova and {0,50} or {0})do cases[#cases+1]={kind="motion",route=route,side=side,speed=speed}end end end
table.sort(cases,function(a,b)return a.route*200+a.side*100+a.speed<b.route*200+b.side*100+b.speed end)
if nova then for player=0,1 do for tier=1,4 do for hits=0,40 do
 cases[#cases+1]={kind="award",player=player,hits=hits,tier=tier}
end end end end
-- Start just short of each life milestone. A 30k award must pay twice
-- at 25k and once at 75k even when the score passes 100k.
if nova then for player=0,1 do for dip=0,3 do
 cases[#cases+1]={kind="award",player=player,hits=40,tier=3,dip=dip}
end end end
local current,index,returned=nil,0,false
local errors,traces={},{}
local score_checks=0
local taps={}
local function fail(s)if #errors<12 then errors[#errors+1]=string.format("case%d:%s",index,s)end end
taps[#taps+1]=mem:install_read_tap(0x9e00,0x9e00,"chance-return",function()returned=true end)
local function call(address,a)
 mem:write_u16(0x9ef0,0x9e00);cpu.state["SP"].value=0x9ef0
 cpu.state["IX"].value=0x9010;cpu.state["IY"].value=0x9810
 if a then cpu.state["AF"].value=a*256 end
 returned=false;cpu.state["PC"].value=address
end
local function bcd(v)return(v>>4)*10+(v&15)end
local function score(a)return bcd(mem:read_u8(a))+100*bcd(mem:read_u8(a+1))+10000*bcd(mem:read_u8(a+2))end
local function setup(c)
 if wide_score then for a=0x9b30,0x9b39 do mem:write_u8(a,0)end end
 mem:write_u8(0xc180,0)
 for a=0x9000,0x93ef do mem:write_u8(a,0)end
 for a=0x9800,0x9937 do mem:write_u8(a,0)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 for a=0x9663,0x9668 do mem:write_u8(a,0)end
 mem:write_u8(0x9432,0);mem:write_u8(0x9433,0)
 mem:write_u8(0x9669,1);mem:write_u8(0x9662,c.player or 0)
 mem:write_u8(0x9000,255);mem:write_u8(0x91ae,51)
 mem:write_u8(0x9010,255);mem:write_u8(0x9605,10)
 mem:write_u8(0x960b,nova and 3 or 2);mem:write_u8(0x960d,1)
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00)
 current=c
 mem:write_u8(0x9b2d,c.speed==50 and 128 or 0) -- Chance profile 2 is +50%.
 if nova and c.kind=="motion" then
  -- Call the compiled frame clock and actor dispatcher together. Direct
  -- 26CF is a single native tick and bypasses Nova's movement budget.
  for a=0x9e40,0x9e49 do mem:write_u8(a,0)end
  mem:write_u8(0x9fa0,0xcd);mem:write_u16(0x9fa1,mem:read_u16(0x233a))
  mem:write_u8(0x9fa3,0xc3);mem:write_u16(0x9fa4,mem:read_u16(0x2360))
 end
 if c.kind=="motion"then
  c.phase="route";c.step=0;c.samples={}
  local p=mem:read_u16(0x577e+c.route*2);local ticks=0
  while mem:read_u8(p)<254 do
   local n=mem:read_u8(p+1);ticks=ticks+(n==0 and 256 or n);p=p+2
  end
  c.samples_needed=math.floor(ticks/3);c.native_ticks=c.samples_needed*3
  mem:write_u8(0x9015,c.route+c.side*128)
  mem:write_u8(0x9014,23);mem:write_u8(0x901a,1);mem:write_u8(0x9810,255)
  mem:write_u8(0x9813,64+c.side*128)
  call(0x26ef)
 else
  c.phase="queue"
  mem:write_u8(0x917e,c.hits==40 and 0x99 or math.floor(c.hits/10)*16+c.hits%10)
  mem:write_u8(0x934e,c.hits==40 and c.tier or 0)
  c.frame=1
  c.start=0
  if c.dip then
   mem:write_u8(0x9443,c.dip);mem:write_u8(0x9604,0);mem:write_u8(0x9600,3)
   mem:write_u8(0x9543,0)
   c.start=({74000,24000,49000,74000})[c.dip+1]
   local a=score_addr(c.player)
   mem:write_u8(a+1,(c.start//1000%10)*16);mem:write_u8(a+2,c.start//10000)
  end
  call(0xd16)
 end
end
local function check(c)
 if not returned then fail("source call did not return");return true end
 if c.kind=="motion"then
  if c.phase=="route"then c.phase="walk"
  else
   local period=c.speed==50 and 2 or 3
   if c.step%period==0 then
    c.samples[#c.samples+1]={mem:read_u8(0x9810),mem:read_u8(0x9013),mem:read_u8(0x9813),mem:read_u8(0x9012),mem:read_u8(0x9011),mem:read_u8(0x9016),mem:read_u8(0x9017),mem:read_u8(0x901a)}
   end
   if #c.samples==c.samples_needed then traces[#traces+1]={route=c.route,side=c.side,speed=c.speed,actual_frame_calls=c.step,native_movement_ticks=c.native_ticks,samples=c.samples};return true end
  end
  c.step=c.step+1;mem:write_u8(0x9400,c.step%256);call(nova and 0x9fa0 or 0x26cf);return false
 end
 if c.phase=="queue"then
  c.commands={};local sum=0
  for a=0x9500,0x953f,2 do if mem:read_u8(a)~=255 then
   if mem:read_u8(a)~=4 then fail("non-score command queued")end
   local cmd=mem:read_u8(a+1);c.commands[#c.commands+1]=cmd
   sum=sum+score(0x413d+3*cmd)
  end end
  local expected=c.hits==40 and 10000 or c.hits*100
  if sum~=expected or #c.commands>4 then fail("native award total/capacity changed")end
  if mem:read_u8(0x917e)~=0 or mem:read_u8(0x934e)~=(c.hits==40 and c.tier-c.frame or 0) then fail("remaining payments")end
  c.i=1;c.phase="apply"
 elseif c.phase=="apply" then c.i=c.i+1 end
 if c.i<=#c.commands then call(0x685,c.commands[c.i]);return false end
 if c.dip and c.phase=="apply" then c.phase="life";call(0x1617);return false end
 local selected=score_addr(c.player)
 if score(selected)~=c.start+(c.hits==40 and 10000*c.frame or c.hits*100)then fail("actual player score differs")end
 if c.hits==40 and c.frame<c.tier then
  for a=0x9500,0x953f do mem:write_u8(a,255)end
  mem:write_u8(0x9432,0);mem:write_u8(0x9433,0)
  c.frame=c.frame+1;c.phase="queue";call(0xd16);return false
 end
 if c.dip and mem:read_u8(0x9600)~=({3,5,4,4})[c.dip+1] then fail("extra life milestone lost or repeated")end
 if score(score_addr(1-c.player))~=0 then fail("other player score changed")end
 score_checks=score_checks+1;return true
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current and not check(current)then return end
 if #errors>0 or index==#cases then
  local f=assert(io.open("result.json","w"))
  f:write(string.format('{"passed":%s,"cases":%d,"score_checks":%d,"traces":[',tostring(#errors==0),index,score_checks))
  for i,t in ipairs(traces)do
   if i>1 then f:write(',')end
   f:write(string.format('{"route":%d,"side":%d,"speed":%d,"actual_frame_calls":%d,"native_movement_ticks":%d,"samples":[',t.route,t.side,t.speed,t.actual_frame_calls,t.native_movement_ticks))
   for n,s in ipairs(t.samples)do if n>1 then f:write(',')end;f:write('['..table.concat(s,',')..']')end
   f:write(']}')
  end
  f:write('],"errors":[');for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}\n');f:close();machine:exit();return
 end
 index=index+1;setup(cases[index])
end)
