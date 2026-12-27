-- Declared mapped-RAM fixtures for cleanup; no ROM reads/patches or original inputs.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local cfg=dofile(assert(os.getenv("GYRUSS_CLEANUP_CONFIG")))
local taps,errors,counts={},{},{};local current,index,returned=nil,0,false;local drains,reads=0,0
local function fail(s)if #errors<12 then errors[#errors+1]=string.format("case%d %s: %s",index,current.path,s)end end
local function readtap(a,n,fn)taps[#taps+1]=mem:install_read_tap(a,a,n,function()local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end end)end
readtap(0x9fa0,"cleanup-return",function()returned=true end)
readtap(0x5c22,"cleanup-sound-drain",function()drains=drains+1 end)
taps[#taps+1]=mem:install_read_tap(0x9b03,0x9b03,"cleanup-ownership-read",function()reads=reads+1 end)
local function setup(c)
 current=c;returned=false;drains=0;reads=0;c.wait=0
 mem:write_u8(0xc180,0)
 for a=0x9000,0x99ff do mem:write_u8(a,0)end
 for a=0x9b00,0x9b3f do mem:write_u8(a,0)end
 mem:write_u8(0x942b,c.mode);mem:write_u8(0x942c,c.state);mem:write_u8(0x9000,c.player)
 mem:write_u8(0x9b03,c.count);mem:write_u8(0x9b02,128);mem:write_u8(0x9b0e,c.pending)
 mem:write_u8(0x9b2c,240);mem:write_u8(0x9b2d,0x3c)
 mem:write_u8(0x9b09,255);mem:write_u8(0x9b0b,0)
 mem:write_u8(0x9400,c.frame or 8)
 mem:write_u8(0x9001,c.aim or 64)
 if c.path=="pulse" then mem:write_u8(0x942f,16);mem:write_u8(0x9300,255)end
 mem:write_u8(0x9543,2);mem:write_u8(0x9544,0x20);mem:write_u8(0x9545,0x21)
 for i,cell in ipairs(c.cells)do
  local p=0x9b10+(i-1)*5
  mem:write_u16(p,cell.address);mem:write_u8(p+2,cell.old);mem:write_u8(p+3,cell.oldcolor);mem:write_u8(p+4,cell.code)
  mem:write_u8(cell.address,cell.actualcode);mem:write_u8(cell.address-1024,cell.color)
 end
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.AF.value=0xa585;cpu.state.PC.value=c.entry
end
local function check(c)
 c.wait=c.wait+1;if not returned and c.wait<8 then return false end
 if not returned then fail("call did not return");return end
 if c.path=='cold'then
  -- Cold57DC precedes301B: it must clear flags without reading random saved addresses.
  if reads~=0 then fail("cold path read uninitialized ownership")end
 else
  for _,cell in ipairs(c.cells)do
   if mem:read_u8(cell.address)~=cell.expectedcode or mem:read_u8(cell.address-1024)~=cell.expectedcolor then
    fail(string.format("residue/native-write damage at%04X code%02X color%02X",cell.address,mem:read_u8(cell.address),mem:read_u8(cell.address-1024)))
   end
  end
 end
 if c.live then
  if mem:read_u8(0x9b03)~=c.count or mem:read_u8(0x9b02)~=128 then fail("live overwrite cancelled the queued formation")end
 elseif mem:read_u8(0x9b03)~=0 or mem:read_u8(0x9b02)~=0 or mem:read_u8(0x9b0e)~=0 then fail("ownership or pending forecast survived cancellation")end
 if mem:read_u8(0x9b2d)~=0x3c then fail("cleanup changed progression cache")end
 if drains~=c.drains or mem:read_u8(0x9543)~=2-c.drains then fail("missing or duplicate sound FIFO drain")end
 if c.preserve_af and cpu.state.AF.value~=0xa585 then fail("reset clobbered AF")end
 if c.live and not c.cancel_phase and #errors==0 then
  -- A second real update in a dead-player state must erase ALL parts and
  -- restore the newer native blank/color, not the original pre-warning tile.
  c.cancel_phase=true;c.live=false;c.player=0xf0;c.wait=0
  for _,cell in ipairs(c.cells)do cell.expectedcode=cell.cancelcode;cell.expectedcolor=cell.cancelcolor end
  mem:write_u8(0x9000,c.player)
  returned=false;drains=0;mem:write_u8(0x9543,2)
  mem:write_u16(0x9ff0,0x9fa0);cpu.state.SP.value=0x9ff0;cpu.state.PC.value=c.entry
  return false
 end
 counts[c.path]=(counts[c.path]or 0)+1
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current and check(current)==false then return end
 if #errors>0 or index==#cfg.cases then
  local f=assert(io.open('result.json','w'));f:write('{"passed":'..tostring(#errors==0)..',"cases":'..index..',"errors":[')
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write('],"paths":{');local sep='';for k,v in pairs(counts)do f:write(sep..string.format('%q',k)..':'..v);sep=','end
  f:write('}}');f:close();m:exit();return
 end
 index=index+1;setup(cfg.cases[index])
end)
