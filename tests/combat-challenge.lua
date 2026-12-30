-- Actual source-built Z80 calls. Test fixtures/stubs use mapped RAM only.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local batches=nova and dofile(assert(os.getenv("GYRUSS_BATCHES")))
local cases={}
for _,stage in ipairs({2,6,10,14,18,22})do for batch=0,3 do
 local p=mem:read_u16(0x5152+2*(stage*4+batch))
 for i=0,(nova and #batches[p] or mem:read_u8(p))-1 do for flag=0,1 do for side=0,1 do for _,profile in ipairs(nova and {0,64,128,192} or {0})do
  cases[#cases+1]={kind="entry",p=nova and 0x97d1 or p+1+3*i,record=nova and batches[p][i+1],flag=flag,side=side,id=i,profile=profile}
 end end end end
end end
for _,hits in ipairs({0,5,0x17,0x39,0x40})do
 for _,player in ipairs({0,1})do
  for _,stage in ipairs(nova and {3,23,27,47,51,71,72,255,259} or {2})do
   cases[#cases+1]={kind="result",hits=hits,player=player,stage=stage,tier=math.min(3,1+stage//24)}
  end
 end
end
for _,flag in ipairs({0,1})do for phase=0,3 do
 cases[#cases+1]={kind="shot",flag=flag,phase=phase,radius=160}
end end
for _,flag in ipairs({0,51})do for _,radius in ipairs({39,40,75,76,77,107,108,109})do
 cases[#cases+1]={kind="shot",flag=flag,phase=1,radius=radius}
end end
if nova then for _,entry in ipairs({0,1,51})do for _,population in ipairs({0,1,10})do
 cases[#cases+1]={kind="gate",entry=entry,population=population}
end end end
local index,current,returned=0,nil,false
local errors={}
local entry_checks,hit_checks,result_checks,bonus_shots=0,0,0,0
local taps={}
local function fail(s)if #errors<16 then errors[#errors+1]=string.format("case%d/%s:%s",index,current.kind,s)end end
taps[#taps+1]=mem:install_read_tap(0x9fa0,0x9fa0,"challenge-fixture-return",function()returned=true end)
local player_calls=0
taps[#taps+1]=mem:install_read_tap(0x1857,0x1857,"challenge-no-death-animation",function()
 if current and current.kind=="hit"then player_calls=player_calls+1 end
end)
local function setup(c)
 mem:write_u8(0xc180,0)
 -- The fixture owns actor RAM during repeated result refreshes.
 machine.devices[":sub"].spaces.program:write_u8(0x2000,0)
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9432,0)
 -- NMI is disabled here, so previous cases cannot drain their sound FIFO.
 mem:write_u8(0x9543,0)
 for a=0x9000,0x93ef do mem:write_u8(a,0)end
 for a=0x9800,0x9937 do mem:write_u8(a,0)end
 for a=0x9b00,0x9b2f do mem:write_u8(a,0)end
 mem:write_u8(0x9b2d,c.profile or 0)
 mem:write_u8(0x9478,0)
 mem:write_u8(0x9000,255);mem:write_u8(0x9001,64)
 mem:write_u8(0x900f,2);mem:write_u8(0x930e,1)
 mem:write_u8(0x9669,1);mem:write_u8(0x9662,c.player or 0)
 mem:write_u8(0x9600,7);mem:write_u8(0x9400,1)
 mem:write_u8(0x960b,nova and c.flag~=0 and 3 or 0)
 mem:write_u8(0x942c,17)
 mem:write_u8(0xa7fd,0)
 local entry=0x3581
 if c.kind=="entry"then
  mem:write_u8(0x91ae,c.flag);mem:write_u8(0x9407,c.side)
  mem:write_u8(0x9019,c.id)
  -- RELEASE_GROUP passes the resolved spacing in C. The old movement
  -- profile bit no longer determines each member's wait.
  if nova then for j,v in ipairs(c.record) do mem:write_u8(c.p+j-1,v) end end
  cpu.state["HL"].value=c.p;cpu.state["DE"].value=8
  if nova then
   for i,v in ipairs({0xe5,0xd5,0xcd,0xf4,0x02,0xd1,0xe1,0x0e,c.flag~=0 and c.profile//64 or 0,0xc3,0x81,0x35})do mem:write_u8(0x9fb0+i-1,v)end
   entry=0x9fb0
  end
 elseif c.kind=="gate"then
  entry=0xbfc
  mem:write_u8(0x9601,c.entry);mem:write_u8(0x9605,c.population)
 elseif c.kind=="shot"then
  entry=0x2bb3
  mem:write_u8(0x91ae,c.flag)
  mem:write_u8(0x9010,255);mem:write_u8(0x901f,c.phase)
  mem:write_u8(0x9400,c.phase)
  if nova then
   mem:write_u8(0x9e40,c.phase) -- Real fire clock.
   mem:write_u8(0x9e41,0)
   mem:write_u8(0x9eaf,10) -- Compiled shot pool ceiling.
  end
  mem:write_u8(0x9810,c.radius);mem:write_u8(0x9813,64)
  mem:write_u8(0x939e,1);mem:write_u8(0x92ae,40)
  mem:write_u8(0x908e,8);mem:write_u8(0x905e,14)
  mem:write_u8(0x911e,108);mem:write_u8(0x9444,4)
  mem:write_u8(0x9605,36);mem:write_u8(0x960a,1)
 else
  entry=c.kind=="hit"and 0xc0a or 0xc2a
  if nova then
   local stage=c.stage or 3
   mem:write_u8(0x9609,stage%256);mem:write_u8(0x960b,stage%24)
   mem:write_u8(0x961e,stage>=256 and 0x85 or 5)
  end
  mem:write_u8(0x91ae,51);mem:write_u8(0x917e,c.hits)
  mem:write_u8(0x9601,c.kind=="hit"and 51 or 0)
  mem:write_u8(0x9605,c.kind=="hit"and 20 or 0)
  if c.kind=="hit"then
   -- Native orbit/angle collision; no forced player death or ROM patch.
   mem:write_u8(0x9330,255);mem:write_u8(0x9918,40);mem:write_u8(0x991b,64)
   mem:write_u8(0x9010,255);mem:write_u8(0x9810,160)
   mem:write_u8(0x93a0,255);mem:write_u8(0x9934,100)
  end
 end
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0)
 cpu.state["SP"].value=0x9ff0
 cpu.state["IX"].value=0x9010;cpu.state["IY"].value=0x9810
 current=c;returned=false;player_calls=0
 cpu.state["PC"].value=entry
end
local function bcd(v)return (v>>4)*10+(v&15)end
local function check(c)
 if not returned then fail(string.format("did not return, PC %04x",cpu.state["PC"].value));return end
 if c.kind=="entry"then
  entry_checks=entry_checks+1
  local native=mem:read_u8(c.p+2)
  local spacing=nova and c.flag~=0 and c.profile//64 or 0
  local expected=spacing==0 and native or math.min(255,native+(native>>(3-spacing)))
  if mem:read_u8(0x9018)~=expected then fail(string.format("initial wait %d with spacing %d, expected %d got %d",native,spacing,expected,mem:read_u8(0x9018)))end
  if mem:read_u8(0x9015)~=mem:read_u8(c.p+1)then fail("route changed")end
  if mem:read_u8(0x9813)~=(mem:read_u8(c.p)+c.side*128)%256 then fail("angle changed")end
  for _,a in ipairs({0x9016,0x9017,0x9811,0x9812,0x901a})do if mem:read_u8(a)~=0 then fail("zero field")end end
  if mem:read_u8(0x9010)~=255 or mem:read_u8(0x9810)~=255 or mem:read_u8(0x913e)~=1 then fail("native initialization")end
 elseif c.kind=="gate"then
  local z=(cpu.state["AF"].value&64)~=0
  if z~=(c.entry==0 and c.population==0)then fail("unfinished formation gate")end
 elseif c.kind=="refresh"then
  local total,commands=0,0
  for a=0x9500,0x953f,2 do if mem:read_u8(a)==4 then
   local n=mem:read_u8(a+1);local v=0
   for i=2,0,-1 do v=v*100+bcd(mem:read_u8(0x413d+3*n+i))end
   total=total+v;commands=commands+1
  end end
  local paid=c.hits>=0x40 and math.min(c.refreshes+1,c.tier) or 0
  local expected=paid>0 and paid*10000 or bcd(c.hits)*100
  if total~=expected or commands>(paid>0 and 4*paid or 4) then fail("result payout changed or repeated")end
  if mem:read_u8(0x917e)~=0 or mem:read_u8(0x934e)~=(paid>0 and c.tier-paid or 0) then fail("remaining award")end
  for a,v in pairs(c.cells)do if mem:read_u8(a)~=v then fail("result display changed")end end
  c.refreshes=c.refreshes+1
  if c.refreshes<12 then
   mem:write_u16(0x9ff0,0x9fa0);cpu.state["SP"].value=0x9ff0;cpu.state["PC"].value=0xcf7;returned=false
   return false
  end
 elseif c.kind=="shot"then
  local count=0;for a=0x9330,0x93a0,16 do if mem:read_u8(a)==255 then count=count+1 end end
  local expected=(c.flag==0 and c.radius>=108)and 1 or 0
  if count~=expected then fail("challenge fire gate")end
  if c.flag~=0 then bonus_shots=bonus_shots+count end
 else
  if c.kind=="hit"then
   hit_checks=hit_checks+1
   if player_calls~=0 then fail("death animation was called")end
   for a=0x9010,0x93d0,16 do if mem:read_u8(a)~=0 then fail("live actor/bullet leaked")end end
   for a=0x9810,0x98ec,4 do if mem:read_u8(a)~=0 then fail("actor shadow leaked")end end
   for a=0x9900,0x9934,4 do if mem:read_u8(a)~=0 then fail("projectile shadow leaked")end end
  else result_checks=result_checks+1 end
  if mem:read_u8(0x91ae)~=0 or mem:read_u8(0x942c)~=18 then fail("native result transition")end
  if mem:read_u8(0x9000)~=255 or mem:read_u8(0x9600)~=7 then fail(string.format("ship %02x lives %d",mem:read_u8(0x9000),mem:read_u8(0x9600)))end
  if mem:read_u8(0x900f)~=2 or mem:read_u8(0x930e)~=1 then fail("per-life state lost")end
  local perfect=c.hits>=0x40
  if nova then
   local found,prefix=false,false
   for a=0x9500,0x953f,2 do
    if mem:read_u8(a)==1 and mem:read_u8(a+1)==0x1e then prefix=true end
    if mem:read_u8(a)==1 and mem:read_u8(a+1)==(perfect and 0x19 or 0x18) then found=true end
   end
   if not found or prefix==perfect then fail("result heading")end
  end
  local expected=nova and c.hits or(perfect and mem:read_u8(0x1208)or c.hits)
  if mem:read_u8(0x917e)~=expected then fail("earned hit award changed")end
  if mem:read_u8(0x934e)~=(perfect and (nova and c.tier or mem:read_u8(0x24ea))or 0)then fail("perfect award state")end
  if mem:read_u8(0x9465)~=(nova and 255 or 100)then fail("result pause")end
  if nova then
   if not perfect then
    if mem:read_u8(0x8652)~=mem:read_u8(0x3362+(c.hits>>4)) or mem:read_u8(0x8632)~=mem:read_u8(0x3362+(c.hits&15))then fail("static kill count")end
   end
   if perfect then
    local tiles={mem:read_u8(0x3362+c.tier),0x6e,0x6e,0x6e,0x6e,0x83,0xfa,0x39,0x37}
    for i,code in ipairs(tiles)do
     local addr=0x8692-(i-1)*32
     if mem:read_u8(addr)~=code or mem:read_u8(addr-0x400)~=1 then fail(string.format("perfect total tile %04X",addr))end
    end
   elseif mem:read_u8(0x85b2)~=mem:read_u8(0x3362+(c.hits>>4)) or mem:read_u8(0x8592)~=mem:read_u8(0x3362+(c.hits&15))then fail("award hundreds")end
   -- Execute the actual first result refresh; further refreshes must not pay twice.
   c.kind="refresh";c.refreshes=0;c.cells={}
   for a=0x8592,0x8692,32 do c.cells[a]=mem:read_u8(a)end
   mem:write_u16(0x9ff0,0x9fa0);cpu.state["SP"].value=0x9ff0;cpu.state["PC"].value=0xcf7;returned=false
   return false
  end
 end
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current and check(current)==false then return end
 if #errors>0 or index==#cases then
  local f=assert(io.open("result.json","w"))
  f:write(string.format('{"passed":%s,"cases":%d,"entry_checks":%d,"hit_checks":%d,"result_checks":%d,"challenge_shots":%d,"errors":[',tostring(#errors==0),index,entry_checks,hit_checks,result_checks,bonus_shots))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}\n');f:close();machine:exit();return
 end
 index=index+1;setup(cases[index])
end)
