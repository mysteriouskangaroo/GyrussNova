-- Declared mapped-RAM fixtures; execute the shipped foreground predictor.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local cfg=dofile(assert(os.getenv("GYRUSS_ORIGIN_CONFIG")))
local index,wait,current,returned=0,0,nil,false
local errors={};local taps={};local checks=0
-- Poll the exact completed RET at the mapped JP-to-self stub. Avoid a Lua
-- callback on every idle-loop opcode fetch across the expanded two-clock suite.
local function setup(c)
 current=c;returned=false;wait=0
 mem:write_u8(0xc180,0)
 for a=0x9b00,0x9b2f do mem:write_u8(a,0)end
 for a=0x9b24,0x9b2e do mem:write_u8(a,0xa5)end -- Poison unconsumed scratch fields.
 mem:write_u8(0x9b2f,c.id) -- Selected route, distinct from virtual native state.
 mem:write_u8(0x9b2d,c.cache) -- Native formation; other tuning bits nonzero to detect clearing.
 mem:write_u8(0x9000,255);mem:write_u8(0x9478,0)
 mem:write_u8(0x960b,c.stage);mem:write_u8(0x91ae,c.chance and 51 or 0)
 mem:write_u8(0x960a,5)
 mem:write_u8(0x9400,c.parity);mem:write_u8(0x9b05,(c.inner and 1 or 0)+(c.paired and 2 or 0))
 mem:write_u8(0x9b04,c.profile)
 mem:write_u8(0x9b0e,1)
 mem:write_u8(0x9012,c.af);mem:write_u8(0x9013,c.rf)
 mem:write_u8(0x9fc0,c.angle);mem:write_u8(0x9fc1,c.route)
 mem:write_u8(0x9fc2,c.wait)
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state["SP"].value=0x9ff0
 -- Preserve predicted address while executing the actual shipped arrow helper.
 for i,v in ipairs({0xcd,0xb0,0xa6,0x21,0xc0,0x9f,0xcd,0xe6,0x52,0xe5,0xcd,0xf8,0x54,0x32,0xc3,0x9f,0xe1,0xc9})do mem:write_u8(0x9fa8+i-1,v)end
 cpu.state["HL"].value=0x9fc0;cpu.state["PC"].value=0x9fa8
 cpu.state["DE"].value=0x1234 -- Ordinary stage-preparation call, not READY sentinel.
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current then
  returned=cpu.state["PC"].value==0x9fa0 and cpu.state["SP"].value==0x9ff2
  wait=wait+1
  if not returned and wait<8 then return end
  local got=cpu.state["HL"].value
  if mem:read_u8(0x9b2d)~=current.cache then errors[#errors+1]="forecast changed loop profile"end
  if mem:read_u8(0x9012)~=current.af or mem:read_u8(0x9013)~=current.rf then errors[#errors+1]="forecast changed live fractions"end
  if not returned or got~=current.expected or mem:read_u8(0x9fc3)~=current.arrow then
   errors[#errors+1]=string.format("case%d id%d angle%d route%d: got%04X expected%04X arrow%02X expected%02X returned%s",index,current.id,current.angle,current.route,got,current.expected,mem:read_u8(0x9fc3),current.arrow,tostring(returned))
  end
  checks=checks+1
 end
 if #errors>0 or index==#cfg.cases then
  local f=assert(io.open("origin-result.json","w"));f:write(string.format('{"passed":%s,"checks":%d,"errors":[',tostring(#errors==0),checks))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close();m:exit();return
 end
 index=index+1;setup(cfg.cases[index])
end)
