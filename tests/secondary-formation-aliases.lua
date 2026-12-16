-- Declared native secondary setup/initializer calls; physical source-built ROM.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local cfg=dofile(assert(os.getenv("GYRUSS_SECONDARY_CONFIG")))
local index,current,returned=0,nil,false;local errors={};local checks=0;local taps={}
taps[1]=mem:install_read_tap(0x9e00,0x9e00,"secondary-return",function()local p=cpu.state["PC"].value;if p==0x9e00 or p==0x9e01 then returned=true end end)
local function setup(c)
 current=c;returned=false;mem:write_u8(0xc180,0)
 for a=0x9000,0x97ff do mem:write_u8(a,0)end
 for a=0x9b00,0x9b2f do mem:write_u8(a,0)end
 mem:write_u8(0x960b,c.phase);mem:write_u8(0x9407,c.side)
 mem:write_u8(0x9477,c.row);mem:write_u8(0x9478,c.row)
 for i=1,#c.records do
  mem:write_u8(0x9012+(i-1)*16,i*17%256)
  mem:write_u8(0x9013+(i-1)*16,i*23%256)
 end
 local code={0xcd,0x99,0x53,0x23,0x11,8,0,0x06,#c.records,0xc5,0xcd,0xf5,0x53,0xdd,0x19,0xdd,0x19,0xfd,0x19,0xc1,0x10,0xf3,0xc9}
 for i,v in ipairs(code)do mem:write_u8(0x9b80+i-1,v)end
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00)
 mem:write_u16(0x9ef0,0x9e00);cpu.state["SP"].value=0x9ef0
 cpu.state["HL"].value=c.pointer;cpu.state["BC"].value=c.batch*1024
 cpu.state["IY"].value=0x9810;cpu.state["PC"].value=0x9b80
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current then
  if not returned then errors[#errors+1]="secondary initializer did not return"end
  for i,r in ipairs(current.expected)do
   local p=0x9010+(i-1)*16;local s=0x9810+(i-1)*8
   if mem:read_u8(s+3)~=r[1]or mem:read_u8(p+5)~=r[2]or mem:read_u8(p+8)~=r[3]or mem:read_u8(p+2)~=i*17%256 or mem:read_u8(p+3)~=i*23%256 then
    errors[#errors+1]=string.format("case%d actor%d phase%d side%d got angle%d route%d wait%d frac%d/%d expected %d/%d/%d frac%d/%d offset%d sign%d flags%d",index,i,current.phase,current.side,mem:read_u8(s+3),mem:read_u8(p+5),mem:read_u8(p+8),mem:read_u8(p+2),mem:read_u8(p+3),r[1],r[2],r[3],i*17%256,i*23%256,mem:read_u8(0x9b06),mem:read_u8(0x9b07),mem:read_u8(0x9b05));break
   end
   checks=checks+1
  end
  if mem:read_u8(0x9b03)~=0 or mem:read_u8(0x9b0e)~=0 then errors[#errors+1]="secondary requested warning"end
 end
 if #errors>0 or index==#cfg.cases then
  local f=assert(io.open("secondary-result.json","w"));f:write(string.format('{"passed":%s,"groups":%d,"actors":%d,"errors":[',tostring(#errors==0),index,checks))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close();m:exit();return
 end
 index=index+1;setup(cfg.cases[index])
end)
