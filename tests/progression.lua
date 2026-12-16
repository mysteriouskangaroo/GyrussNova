-- Isolated physical-ROM calls; test state/stub in mapped RAM only.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces['program']
local cfg=dofile(assert(os.getenv('GYRUSS_PROGRESSION_CONFIG')))
local index,current,returned=0,nil,false
local errors={};local counts={parameters=0,enemy=0,formation=0,chance=0,fire=0};local taps={}
local function fail(s)if #errors<12 then errors[#errors+1]=index..'/'..current.kind..':'..s end end
taps[#taps+1]=mem:install_read_tap(0x9e00,0x9e00,'progression-return',function()returned=true end)
taps[#taps+1]=mem:install_read_tap(0x4edb,0x4edb,'progression-vector-debug',function()if current then current.observed_hl=cpu.state['HL'].value end end)
-- A test-only table substitution makes wrong quotient/index calculations visible.
taps[#taps+1]=mem:install_read_tap(0x4122,0x412c,'progression-fixture-table',function(a,d)
 if current and current.kind=='parameters'then return (a-0x4122)*21 end
end)
local function setup(c)
 current=c;returned=false
 mem:write_u8(0xc000,0) -- Service native watchdog during isolated calls.
 mem:write_u8(0xc180,0)
 for _,a in ipairs({0x9b2c,0x9b2e})do mem:write_u8(a,0xa5)end
 mem:write_u8(0x9b2d,c.profile or 255)
 mem:write_u8(0x9609,c.stage or 0);mem:write_u8(0x960a,c.difficulty or(c.stage or 0))
 mem:write_u8(0x960b,c.stage or 0);mem:write_u8(0x9444,c.dip or 0);mem:write_u8(0x900e,c.phase or 0)
 mem:write_u8(0x91ae,c.kind=='chance'and 51 or 0);mem:write_u8(0x9478,0)
 mem:write_u8(0x9011,c.heading or 0);mem:write_u8(0x9012,0x79);mem:write_u8(0x9013,0xb3)
 mem:write_u8(0x9813,0x6b);mem:write_u8(0x9810,0x91);mem:write_u8(0x901a,4)
 mem:write_u8(0x9400,c.stage or 0)
 for i,v in ipairs({0xcd,0x16,0x4f,0xc9})do mem:write_u8(0x9b80+i-1,v)end
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00);mem:write_u16(0x9ef0,0x9e00)
 cpu.state['SP'].value=0x9ef0;cpu.state['IX'].value=0x9010;cpu.state['IY'].value=0x9810
 cpu.state['BC'].value=(c.frame or 0)*256
 local address=({parameters=0x4171,enemy=0x4ecb,formation=0x9b80,chance=0x4f11,fire=0x335a})[c.kind]
 cpu.state['PC'].value=address
end
local function check()
 -- The final JP-to-self may be scheduler-cached without another read tap.
 -- Its exact PC and popped stack also establish the completed RET.
 returned=returned or(cpu.state['PC'].value==0x9e00 and cpu.state['SP'].value==0x9ef2)
 if not returned then fail(string.format('no return PC=%04X SP=%04X HL=%04X DE=%04X',cpu.state['PC'].value,cpu.state['SP'].value,cpu.state['HL'].value,cpu.state['DE'].value));return end
 if current.kind=='parameters'then
  for i,a in ipairs(cfg.destinations)do if mem:read_u8(a)~=current.expected[i]then fail('native parameter mismatch '..a)end end
  if mem:read_u8(0x900e)~=(current.phase+1)%256 then fail('phase advancement')end
  if mem:read_u8(0x9b2d)~=math.floor(current.stage/24)*21 then fail(string.format('loop selection got %d expected %d rawstage %d',mem:read_u8(0x9b2d),math.floor(current.stage/24)*21,mem:read_u8(0x9609)))end
 elseif current.kind=='fire'then
  if(cpu.state['AF'].value>>8)~=current.expected then fail('fire quarter mask')end
 else
  if mem:read_u8(0x9813)*256+mem:read_u8(0x9012)~=current.angle then fail(string.format('angular displacement got=%04X expected=%04X stage=%d heading=%d profile=%d HL=%04X',mem:read_u8(0x9813)*256+mem:read_u8(0x9012),current.angle,current.stage,current.heading,current.profile,cpu.state['HL'].value)..string.format(' vector=%04X live39FB=%04X',current.observed_hl or 0,mem:read_u16(0x39fb)))end
  if mem:read_u8(0x9810)*256+mem:read_u8(0x9013)~=current.radius then fail('radial displacement')end
 end
 if mem:read_u8(0x9b2c)~=0xa5 or mem:read_u8(0x9b2e)~=0xa5 then fail('neighbor state changed')end
 counts[current.kind]=counts[current.kind]+1
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps) -- Keep both observer taps alive across Lua garbage collection.
 if current then check()end
 if #errors>0 or index==#cfg.cases then
  local f=assert(io.open('result.json','w'))
  f:write('{"passed":'..tostring(#errors==0)..',"cases":'..index..',"errors":[')
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write('],"counts":{');local sep='';for k,v in pairs(counts)do f:write(sep..string.format('%q',k)..':'..v);sep=','end
  f:write('}}\n');f:close();m:exit();return
 end
 index=index+1;setup(cfg.cases[index])
end,'frame')
