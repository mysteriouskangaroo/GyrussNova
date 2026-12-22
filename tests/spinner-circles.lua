-- Execute packaged source-built spinner code. Fixtures and call stubs use
-- mapped RAM only. Native shipping code never depends on this observer.
local cpu=manager.machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local cases={}
for count=0,(nova and 3 or 2) do for anchor=0,255,8 do
 cases[#cases+1]={count=count,anchor=anchor,seed=(anchor*17+count*61)%256,power=(anchor//8)%2}
end end
local index,phase,returned,active,frames=0,0,false,nil,0
local errors,distinct,angles={},{},{}
local samples,minimum,max_cycles=0,256,0
local start_time=nil
local waiting=0
local function fail(s)if #errors<12 then errors[#errors+1]=string.format("case%d phase%d %s",index,phase,s)end end
local function gap(a,b)local d=(a-b)%256;return math.min(d,256-d)end
local function slots(c)
 return (nova and c.count>=3)and {0x9060,0x9070,0x9080,0x9090}or {0x9070,0x9080,0x9090}
end
local function shadow(p)return 0x9810+(p-0x9010)//2 end
local function check_gap()
 if not active or not nova or active.count<2 then return end
 local ps=slots(active);local g=256
 for i,p in ipairs(ps)do for j=i+1,#ps do g=math.min(g,gap(mem:read_u8(shadow(p)+3),mem:read_u8(shadow(ps[j])+3)))end end
 minimum=math.min(minimum,g);samples=samples+1
 if g<64 then fail("circle gap below90 degrees")end
 local r=mem:read_u8(shadow(ps[1]))
 for i,p in ipairs(ps)do
  if mem:read_u8(shadow(p))~=r then fail("separated group left common orbit")end
  if #ps==4 and (mem:read_u8(shadow(p)+3)-mem:read_u8(shadow(ps[1])+3))%256~=(i-1)*64 then fail("four-orb spacing is not exactly90 degrees")end
 end
end
local taps={}
taps[#taps+1]=mem:install_read_tap(0x9e00,0x9e00,"spinner-fixture-return",function(a,d,m)
 if active and not returned then returned=true;if start_time then max_cycles=math.max(max_cycles,math.floor((emu.time()-start_time)*3072000+.5))end end
end)
taps[#taps+1]=mem:install_read_tap(0x9e40,0x9e40,"spinner-fixture-circle",function(a,d,m)check_gap()end)
local function call(addr)
 mem:write_u16(0x9ef0,0x9e00);cpu.state["SP"].value=0x9ef0
 cpu.state["PC"].value=addr;returned=false;waiting=0;start_time=emu.time()
end
local function batch(entry,ticks,observe)
 -- These direct calls skip the frame clock. Replay native distances.
 if nova then mem:write_u8(0x9e47,1)end
 local bytes={0x06,ticks,0xc5};local loop=0x9e82
 for _,p in ipairs(slots(active))do
  local s=shadow(p)
  for _,v in ipairs({0xdd,0x21,p%256,p//256,0xfd,0x21,s%256,s//256,0xcd,entry%256,entry//256})do bytes[#bytes+1]=v end
 end
 if observe then for _,v in ipairs({0x3a,0x40,0x9e})do bytes[#bytes+1]=v end end
 for _,v in ipairs({0x3a,0x00,0x94,0x3c,0x32,0x00,0x94,0xc1,0x10})do bytes[#bytes+1]=v end
 bytes[#bytes+1]=(loop-(0x9e80+#bytes+1))%256
 bytes[#bytes+1]=0xc9
 for i,v in ipairs(bytes)do mem:write_u8(0x9e80+i-1,v)end
 call(0x9e80)
end
local function setup(c)
 mem:write_u8(0xc180,0)
 for a=0x9000,0x947f do mem:write_u8(a,0)end
 for a=0x9800,0x993f do mem:write_u8(a,0)end
 for a=0x94b0,0x94c0 do mem:write_u8(a,(c.seed+(a-0x94b0)*29)%256)end
 mem:write_u8(0x9000,255);mem:write_u8(0x9001,c.anchor);mem:write_u8(0x900f,c.count)
 mem:write_u8(0x930e,c.power);mem:write_u8(0x9605,10);mem:write_u8(0x960e,0)
 mem:write_u8(0x9400,c.seed);mem:write_u8(0x924e,1)
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00)
 active=c;phase=1;call(0x3481)
end
local function check_init(c)
 local ps=slots(c)
 if mem:read_u8(0x9605)~=10+#ps or mem:read_u8(0x960e)~=1 or mem:read_u8(0x924e)~=0 then fail("actual population/count/flag changed")end
 if nova and mem:read_u8(0x900f)~=math.min(c.count+1,3)then fail("life count did not saturate")end
 if #ps==3 and mem:read_u8(0x9060)~=0 then fail("three-orb group consumed fourth slot")end
 for j,p in ipairs(ps)do
  local i=j-1
  if mem:read_u8(p)~=254 or mem:read_u8(p+8)~=79 or mem:read_u8(p+9)~=i or mem:read_u8(p+10)~=7 then fail("native initialization/kind changed")end
  local expected=nova and c.count>=2 and 0 or i
  if nova and mem:read_u8(p+7)~=expected then fail("entry shape wrong")end
  if nova and c.count<2 and mem:read_u8(p+6)~=c.anchor then fail("opening anchor changed")end
 end
 if nova and c.count>=2 then
  local a={}
  for i,p in ipairs(ps)do
   a[i]=mem:read_u8(p+6)
   for j=1,i-1 do if gap(a[i],a[j])<64 then fail("initial random gaps too small")end end
   if #ps==4 and(a[i]-a[1])%256~=(i-1)*64 then fail("initial four-orb spacing")end
  end
  distinct[table.concat(a,'/')]=true
  angles[a[1]]=true
 end
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if frames<700 then return end
 if active then
  if not returned then waiting=waiting+1;if waiting<20 then return end;fail("native call did not return");local f=assert(io.open("failure.txt","w"));f:write(table.concat(errors,"\n")..string.format("\nPC=%04X SP=%04X BC=%04X IX=%04X IY=%04X",cpu.state["PC"].value,cpu.state["SP"].value,cpu.state["BC"].value,cpu.state["IX"].value,cpu.state["IY"].value));f:close();manager.machine:exit();return end
  if phase==1 then check_init(active);phase=2;batch(0x463a,80,not nova or active.count>=2);return
  elseif phase==2 then
   for _,p in ipairs(slots(active))do if mem:read_u8(p+10)~=8 or mem:read_u8(p+8)~=24 then fail("approach did not reach orbit")end end
   phase=3;batch(0x4713,23,true);return
  elseif phase==3 then
   if not nova or active.count<2 then
    -- Native entry final B=1: middle/outer start at anchor +/-1.
    local f=active.seed+78;local d=(f&1)==1 and 1 or -1
    local expected={(active.anchor-23)%256,(active.anchor+d)%256,(active.anchor+d+23)%256}
    for i=0,2 do if mem:read_u8(0x9843+i*8)~=expected[i+1]then fail("opening circle trajectory changed")end end
   end
   phase=4;batch(0x4713,1,false);return
  elseif phase==4 then
   for j,p in ipairs(slots(active))do
    local i=j-1
    if mem:read_u8(p+10)~=9 or mem:read_u8(p+6)~=0 or mem:read_u8(p+7)~=7 then fail("native departure/lifetime reuse changed")end
    local kind=(i==1 and active.power==0)and 0x28 or 0x2c
    if mem:read_u8(p+9)~=kind then fail("power-up/scoring kind changed")end
   end
   active=nil
  end
 end
 index=index+1
 if index<=#cases then setup(cases[index]);return end
 local n,a=0,0;for _ in pairs(distinct)do n=n+1 end;for _ in pairs(angles)do a=a+1 end
 if nova and(n<24 or a<20 or samples==0)then fail("insufficient random placement diversity")end
 local f=assert(io.open("result.json","w"))
 f:write(string.format('{"passed":%s,"cases":%d,"circle_samples":%d,"minimum_gap_units":%d,"distinct_layouts":%d,"distinct_first_angles":%d,"maximum_batch_cycles":%d,"errors":[',tostring(#errors==0),#cases,samples,minimum,n,a,max_cycles))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write('"'..e..'"')end
 f:write(']}\n');f:close();manager.machine:exit()
end)
