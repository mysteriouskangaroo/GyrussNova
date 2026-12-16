-- Declared mapped-RAM fixtures executing source-built physical Z80 code.
local machine=manager.machine
local cpu=machine.devices[":maincpu"];local mem=cpu.spaces["program"]
local cfg=dofile(assert(os.getenv("GYRUSS_RANDOM_FORMATIONS_CONFIG")))
local cases=cfg.cases;local current=nil;local index=0;local returned=false
local errors={};local checks=0;local rotations={};local reversals={};local taps={}
local predicted_arrows={}
local forced_ccw,random_one=0,0;local one_directions={};local one_bins={}
local function fail(s)if #errors<12 then errors[#errors+1]=string.format("case%d/%s: %s",index,current.kind,s)end end
local function tap(a,n,fn)taps[#taps+1]=mem:install_read_tap(a,a,n,function()
 local p=cpu.state["PC"].value;if p==a or p==a+1 then fn()end
end)end
tap(0x9e00,"random-formation-return",function()returned=true end)
tap(0x05f7,"random-forecast-idle",function()if current and current.phase=="forecast"then returned=true end end)
tap(0x54f8,"random-outgoing-arrow",function()
 local route=mem:read_u8(0x9b29);local offset=mem:read_u8(0x9b04)&0xf8
 if offset>=128 then offset=offset-256 end
 if(route&128)~=0 then offset=-offset end
 local bearing=math.floor((mem:read_u8(0x9b0b)+offset+8)%256/16)
 predicted_arrows[#predicted_arrows+1]=cfg.arrow_codes[bearing+(offset<0 and 16 or 0)+1]
end)
local function call(a)
 mem:write_u16(0x9ef0,0x9e00);cpu.state["SP"].value=0x9ef0;cpu.state["PC"].value=a;returned=false
end
local function transformed(a,r,c,rotation,reverse)
 local phase=c.stage%4
 if phase==1 then a=128-a;r=r~128 elseif phase==2 then a=-a;r=r~128 end
 if reverse~=0 then a=-a;r=r~128 end
 return(a+rotation+c.side*128)%256,r
end
local function setup(c)
 current=c;c.phase="init";predicted_arrows={}
 mem:write_u8(0xc180,0)
 for a=0x9000,0x9b3f do mem:write_u8(a,0)end
 for a=0x8000,0x83ff do mem:write_u8(a,((a*13+index)%16))end
 for a=0x8400,0x87ff do mem:write_u8(a,(a*7+index)%192)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00)
 if c.kind=="init"then
  mem:write_u8(0x9669,1);mem:write_u8(0x9000,255);mem:write_u8(0x9601,36);mem:write_u8(0x9605,36)
  mem:write_u8(0x960b,c.stage);mem:write_u8(0x960d,c.batch);mem:write_u8(0x9407,c.side)
  mem:write_u8(0x91ae,c.bonus and 51 or 0);mem:write_u8(0x942b,3);mem:write_u8(0x942c,c.bonus and 17 or 7)
  c.rng=c.selector or (index*19)%256
  mem:write_u8(0x9400,c.rng)
  c.phase="queued";call(0x004f)
 elseif c.kind=="transform"then
  mem:write_u8(0x960b,c.stage);mem:write_u8(0x9407,c.side);mem:write_u8(0x9478,c.secondary and 1 or 0)
  mem:write_u8(0x9b00,c.secondary and 0 or c.rotation);mem:write_u8(0x9b01,c.secondary and 0 or c.reverse)
  mem:write_u8(0x9bc0,c.angle);mem:write_u8(0x9bc1,c.route);mem:write_u8(0x9bc2,17)
  cpu.state["HL"].value=0x9bc0;cpu.state["IX"].value=0x9010;cpu.state["IY"].value=0x9810
  for i,v in ipairs({0xe5,0xd5,0xcd,0xf4,0x02,0xd1,0xe1,0xc3,c.secondary and 0xf5 or 0x81,c.secondary and 0x53 or 0x35})do mem:write_u8(0x9ba0+i-1,v)end
  call(0x9ba0)
 else
  -- Compare every byte of the native copy, both buffer parities and arbitraryBC.
  for a=0x9800,0x995f do mem:write_u8(a,(a*13+index*7)%256)end
  for a=0xa000,0xa3ff do mem:write_u8(a,0xa5)end
  mem:write_u8(0xa700,c.side);cpu.state["BC"].value=0x1234;call(0x244)
 end
end
local function finish(c)
 if not returned then
  if c.phase=="forecast"or c.phase=="warning"or c.phase=="held"then c.forecast_frames=(c.forecast_frames or 0)+1;if c.forecast_frames<8 then return false end end
  fail("fixture failed to return");return
 end
 if c.kind=="copy"then
  local base=0xa000+c.side*512
  for i=0,1023 do
   local expected=0xa5;local offset=base-0xa000
   if i>=offset and i<offset+240 then expected=mem:read_u8(0x9800+i-offset)
   elseif i>=offset+256 and i<offset+313 then expected=mem:read_u8(0x9900+i-offset-256)
   elseif i>=offset+315 and i<offset+344 and(i-offset-315)%4<2 then expected=mem:read_u8(0x993b+i-offset-315)end
   if mem:read_u8(0xa000+i)~=expected then fail(string.format("copy destination%04X",0xa000+i));break end
  end
  if cpu.state["BC"].value~=(0x1234-312)%65536 or cpu.state["HL"].value~=0x9958 then fail("copy registers")end
 elseif c.kind=="transform"then
  local a,r=transformed(c.angle,c.route,c,c.secondary and 0 or c.rotation,c.secondary and 0 or c.reverse)
  if mem:read_u8(0x9813)~=a or mem:read_u8(0x9015)~=r then fail("full-angle transform")end
  if mem:read_u8(0x9018)~=17 then fail("secondary entry delay")end
 else
  if c.phase=="queued"then
   if mem:read_u8(0x960d)~=c.batch or mem:read_u8(0x913e)~=0 or mem:read_u8(0x9010)~=0 or mem:read_u8(0x91fe)~=0 then fail("preview altered native scheduling or allocated actors")end
   if mem:read_u8(0x9b02)~=128 or mem:read_u8(0x9b2f)~=#c.records then fail("queued count/flag")end
   c.rotation=mem:read_u8(0x9b00);c.reverse=mem:read_u8(0x9b01)
   rotations[c.rotation]=true;reversals[c.reverse]=true
   if c.stage%4==1 then
    if c.reverse~=c.expected_reverse then fail("2-warps direction differs from primary outgoing CCW")end
    local _,route=transformed(c.records[1][1],c.records[1][2],c,c.rotation,c.reverse)
    -- Catalog offset is a native measured vector, not a reversal flag.
    if (cfg.offsets[c.id+1]>0)~=((route&128)~=0) then fail("2-warps primary actually sweeps clockwise")end
    forced_ccw=forced_ccw+1
   else
    if c.reverse~=(c.rng%2)*128 then fail("random direction sample was changed")end
    if c.stage%4==2 then
     random_one=random_one+1;one_directions[c.id]=one_directions[c.id]or{};one_bins[c.id]=one_bins[c.id]or{}
     one_directions[c.id][c.reverse]=true;one_bins[c.id][c.rotation]=true
    end
   end
   c.phase="forecast";call(0x53a1);return false
  elseif c.phase=="forecast"then
   if mem:read_u8(0x9b0e)~=3 then fail("foreground prediction did not publish")end
   mem:write_u8(0x9400,8)
   cpu.state["IX"].value=0x9b24
   c.phase="clock_started";call(0x0461);return false
  elseif c.phase=="clock_started"then
   if mem:read_u8(0x9b2c)~=(c.bonus and 90 or 180)then fail("native appearance clock reset")end
   -- A ready cue stays hidden until the forward clock expires.
   mem:write_u8(0x913e,10) -- A full current entry; no fast-departure fallback.
   mem:write_u8(0x9b2c,2)
   c.phase="clock_wait";call(0x1136);return false
  elseif c.phase=="clock_wait"then
   if mem:read_u8(0x9b03)~=0 or mem:read_u8(0x9b0e)~=3 or mem:read_u8(0x9b2c)~=1 then fail("warning published before clock expiry")end
   -- A late rapid clear overrides an arbitrarily long outstanding delay.
   mem:write_u8(0x9b2c,200)
   c.phase="clock_cleared";call(0x55fe);return false
  elseif c.phase=="clock_cleared"then
   if mem:read_u8(0x9b2c)~=1 then fail("last-enemy bonus did not override the clock")end
   c.phase="published";call(0x1136);return false
  elseif c.phase=="published"then
   c.cells={};local n=mem:read_u8(0x9b03)
   if n~=(c.paired and 4 or 2)then fail("entry stream count")end
   local seen={};local final_codes={};local starts=c.paired and {1,math.floor((#c.records+1)/2)+1}or {1}
   for stream,i in ipairs(starts)do
    local a,route=transformed(c.records[i][1],c.records[i][2],c,c.rotation,c.reverse)
    local address=mem:read_u16(0x9b10+(stream-1)*10)
    local arrow=predicted_arrows[stream]
    for j,expected in ipairs({{address,c.glyph_code},{address-32,arrow}})do
     local slot=0x9b10+((stream-1)*2+j-1)*5;local addr=mem:read_u16(slot)
     if addr~=expected[1]or mem:read_u8(slot+4)~=expected[2]then fail("preview/actual entrance agreement")end
     if seen[addr]then fail("paired arrows overlap")end
     seen[addr]=true
     final_codes[addr]=expected[2]
     c.cells[#c.cells+1]={addr=addr,old=mem:read_u8(slot+2),color=mem:read_u8(slot+3)}
    end
   end
   for addr,code in pairs(final_codes)do
    if mem:read_u8(addr)~=code or mem:read_u8(addr-1024)~=0x21 then fail("warning artwork/background priority")end
   end
   if c.overwrite then
    local slot=c.cells[1];mem:write_u8(slot.addr,0x55);mem:write_u8(slot.addr-1024,0x06)
   end
   -- A queued warning must not expire or move the native batch counter.
   c.phase="held"
   for i,v in ipairs({0x06,cfg.warning_frames,0xc5,0xcd,0x80,0x02,0xc1,0x10,0xf9,0xc9})do mem:write_u8(0x9be0+i-1,v)end
   call(0x9be0);return false
  elseif c.phase=="held"then
   if mem:read_u8(0x9b03)==0 or mem:read_u8(0x960d)~=c.batch then fail("queue expired or advanced native scheduling")end
   if c.cancel then
    mem:write_u8(0x9000,240);c.phase="warning";call(0x0280);return false
   end
   c.phase="released";call(0x3530);return false
  elseif c.phase=="released"then
   if mem:read_u8(0x9b00)~=c.rotation or mem:read_u8(0x9b01)~=c.reverse then fail("entrance rerolled at release")end
   if mem:read_u8(0x9b02)~=0 or mem:read_u8(0x960d)~=c.batch+1 then fail("native release/queue flag")end
   for i,r in ipairs(c.records)do
    local a,route=transformed(r[1],r[2],c,c.rotation,c.reverse)
    local ptr=0x9010+(i-1)*16;local shadow=0x9810+(i-1)*8
    if mem:read_u8(shadow+3)~=a or mem:read_u8(ptr+5)~=route then fail("queued/actual angle/direction")end
    if mem:read_u8(ptr+8)~=r[3]+(c.bonus and (mem:read_u8(0x9b2d)&128)~=0 and math.floor(r[3]/4)or 0)then fail("warning added launch delay")end
   end
   c.phase="warning";call(0x0280);return false
  end
  if mem:read_u8(0x9b03)~=0 then fail("warning ownership not released")end
  for i,slot in ipairs(c.cells)do
   local code,color=slot.old,slot.color
   if c.overwrite and i==1 then code,color=0x55,6 end
   if mem:read_u8(slot.addr)~=code or mem:read_u8(slot.addr-1024)~=color then fail("background restoration/native overwrite")end
  end
 end
 checks=checks+1
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current and finish(current)==false then return end
 if #errors>0 or index==#cases then
  local one_types=0
  for id,ds in pairs(one_directions)do
   local nd,nb=0,0;for _ in pairs(ds)do nd=nd+1 end;for _ in pairs(one_bins[id])do nb=nb+1 end
   if nd~=2 or nb~=4 then fail("1-warp type missing a direction or entrance bin")end
   one_types=one_types+1
  end
  local nr,nv=0,0;for _ in pairs(rotations)do nr=nr+1 end;for _ in pairs(reversals)do nv=nv+1 end
  local f=assert(io.open("result.json","w"));f:write(string.format('{"passed":%s,"checks":%d,"rotation_values":%d,"reversal_values":%d,"errors":[',tostring(#errors==0),checks,nr,nv))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(string.format('],"forced_ccw_groups":%d,"random_one_warp_groups":%d,"one_warp_types_all_bins_both_directions":%d}',forced_ccw,random_one,one_types));f:close();machine:exit();return
 end
 index=index+1;setup(cases[index])
end)
