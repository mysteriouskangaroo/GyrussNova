-- Physical packaged instructions; test fixtures occupy mapped RAM9FA0+.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_PROGRESSION_CONFIG')))
local index,checks,frames=0,0,0;local errors={};local counts={};local current=nil
local tap=mem:install_read_tap(0x4122,0x412c,'distinct-loop-profile-data',function(a,d)
 if current and(current.kind=='parameters'or current.kind=='early')then return cfg.profiles[a-0x4122+1]end
end)
local spacing_tap=mem:install_read_tap(0x9f96,0x9f9b,'distinct-loop-spacing-data',function(a,d)
 if current and current.kind=='spacing'then return current.data[a-0x9f96+1]end
end)
local function check(ok,s)checks=checks+1;if not ok then error(index..'/'..current.kind..': '..s)end end
local function invoke(address)
 mem:write_u8(0xc000,0);mem:write_u8(0xc180,0)
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=address
 for i=1,4 do coroutine.yield();if cpu.state.PC.value==0x9fa0 then break end end
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,string.format('return PC%04X SP%04X',cpu.state.PC.value,cpu.state.SP.value))
end
local function scaled(value,code)return value+math.floor(value/({1,4,2})[code+1])*(code==0 and 0 or 1)end
local function vector(t,code)
 local r={}
 for i=0,31 do
  local j=i%16;if j>8 then j=16-j end
  local value=j==8 and 0 or scaled(cfg.quarters[t+1][j+1],code)
  if((i+8)&16)~=0 then value=-value end
  r[i+1]=value
 end
 return r
end
local function prepare(c,force)
 mem:write_u8(0x9b2d,c.profile or 0);mem:write_u8(0x960a,c.difficulty or 5)
 if force then mem:write_u8(0x9f18,255)end
 cpu.state.IX.value=0x9010;cpu.state.DE.value=0x4321
 invoke(0xa6b0)
 check(cpu.state.IX.value==0x9010 and cpu.state.DE.value==0x4321,'caller preservation')
end
local co=coroutine.create(function()
 for n,c in ipairs(cfg.cases)do
  index=n;current=c
  mem:write_u8(0x9b2c,0xa5);mem:write_u8(0x9b2e,0xa5)
  if c.kind=='early'then
   for _,a in ipairs(cfg.destinations)do mem:write_u8(a,0xa5)end
   mem:write_u8(0x9609,c.stage);mem:write_u8(0x960a,c.difficulty);mem:write_u8(0x900e,0xa5)
   cpu.state.DE.value=0xffff;cpu.state.IX.value=0x9010
   invoke(0x4194)
   check(mem:read_u8(0x9b2d)==c.profile,'early loop profile')
   check(mem:read_u8(0x900e)==0xa5 and cpu.state.IX.value==0x9010,'early phase/IX preservation')
   for _,a in ipairs(cfg.destinations)do check(mem:read_u8(a)==0xa5,'early preparation must not copy native parameters')end
  elseif c.kind=='parameters'then
   mem:write_u8(0x9609,c.stage);mem:write_u8(0x960a,c.difficulty)
   mem:write_u8(0x9444,c.dip);mem:write_u8(0x900e,c.phase)
   invoke(0x4171)
   check(mem:read_u8(0x9b2d)==c.profile,'loop profile')
   check(mem:read_u8(0x900e)==(c.phase+1)%256,'native phase advancement')
   for i,a in ipairs(cfg.destinations)do check(mem:read_u8(a)==c.expected[i],'native parameter '..i)end
  elseif c.kind=='vectors'then
   for _,force in ipairs({true,false})do
    prepare(c,force)
    for t=0,7 do
     local source=t
     local code=0
     local expected=vector(source,code)
     for i,value in ipairs(expected)do check(mem:read_u16(0x9c00+t*64+2*(i-1))==value%65536,'scaled table '..t..' word '..i)end
    end
   end
  elseif c.kind=='fire'then
   mem:write_u8(0x9b2d,c.profile);cpu.state.BC.value=c.frame*256
   invoke(0x335a)
   check(((cpu.state.AF.value>>8)==0)==(c.expected==0),'opportunity schedule')
   check(cpu.state.BC.value>>8==c.frame,'frame register preserved')
  elseif c.kind=='spacing'then
   mem:write_u8(0x91ae,c.chance and 51 or 0)
   mem:write_u8(0x9609,c.stage);mem:write_u8(0x9ead,0xca) -- Legacy bit must not select the new spacing.
   cpu.state.BC.value=0x6789;cpu.state.DE.value=0x4567
   mem:write_u8(0x9fa8,c.wait);cpu.state.HL.value=0x9fa8
   invoke(0x0be9);check(cpu.state.AF.value>>8==c.expected,'native-relative wait')
   check(cpu.state.HL.value==0x9fa8 and cpu.state.BC.value==0x6789 and cpu.state.DE.value==0x4567,'spacing caller preservation')
   check(mem:read_u8(0x9fa8)==c.wait,'immutable native wait')
  else
   prepare(c,false)
   mem:write_u8(0x960b,c.stage);mem:write_u8(0x9478,0)
   mem:write_u8(0x91ae,c.kind=='chance'and 51 or 0)
   mem:write_u8(0x9014,math.max((c.stage&252)-1,0))
   mem:write_u8(0x9011,c.heading);mem:write_u8(0x9012,0x79);mem:write_u8(0x9013,0xb3)
   mem:write_u8(0x9813,0x6b);mem:write_u8(0x9810,0x91);mem:write_u8(0x901a,4)
   if c.kind=='chance'then mem:write_u8(0x9014,23);mem:write_u8(0x901a,1);mem:write_u8(0x9017,10)end
   mem:write_u8(0x9400,c.phase or 0);mem:write_u8(0x9b0a,((c.phase or 0)-1)%256)
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   if c.kind=='enemy' then mem:write_u8(0x9e47,1)end -- Direct native vector, no frame clock.
   local address=c.kind=='enemy'and 0x4ecb or(c.kind=='chance'and(c.forecast and 0x3346 or 0x4f11)or 0x4f16)
   invoke(address)
   local code=0
   local v=vector(c.table,code);local q=(c.heading+4)%256;local offset=(q>>2)&62
   local ticks=c.kind=='formation'and 2 or 1
   local angular=v[offset//2+1]*ticks
   local radial=v[(offset+(q<64 and 48 or -16))//2+1]*ticks
   check(mem:read_u8(0x9813)*256+mem:read_u8(0x9012)==(0x6b79+angular)%65536,string.format('angular motion got%04X expected%04X profile%d heading%d phase%d forecast%s',mem:read_u8(0x9813)*256+mem:read_u8(0x9012),(0x6b79+angular)%65536,c.profile,c.heading,c.phase or 0,tostring(c.forecast)))
   check(mem:read_u8(0x9810)*256+mem:read_u8(0x9013)==(0x91b3+radial)%65536,'radial motion')
   if c.kind=='chance'then check(mem:read_u8(0x9017)==10,'movement primitive must not double-clock routes')end
  end
  check(mem:read_u8(0x9b2c)==0xa5 and mem:read_u8(0x9b2e)==0xa5,'neighbor state')
  if c.kind=='early'or c.kind=='parameters'then
   local row=(c.stage//24)*10
   local cap=cfg.density[row+1]&15
   if mem:read_u8(0x9601)~=0 and c.stage%4~=3 then
    local phase=c.stage%4
    local entry=phase==0 and(cfg.density[row+2]&15)or phase==1 and(cfg.density[row+2]>>4)or(cfg.density[row+3]&15)
    cap=math.min(cap,entry)
   end
   local prefix=cfg.density[111+cap]
   local expected={(prefix&15)|(cfg.density[row+3]&192),(prefix>>4)&3,cfg.density[row+1]>>4}
   for i=0,2 do check(mem:read_u8(0x9ead+i)==expected[i+1],'stage density/spacing cache')end
  end
  counts[c.kind]=(counts[c.kind]or 0)+1
 end
end)
emu.register_frame_done(function()
 frames=frames+1;if frames<700 then return end
 assert(tap and spacing_tap)
 local ok,e=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(e)end
 if not ok or coroutine.status(co)=='dead'then
  local f=assert(io.open('result.json','w'))
  f:write('{"passed":'..tostring(ok)..',"cases":'..index..',"checks":'..checks..',"frames":'..frames..',"errors":[')
  for i,s in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',s))end
  f:write('],"counts":{');local sep='';for k,v in pairs(counts)do f:write(sep..string.format('%q',k)..':'..v);sep=','end
  f:write('}}');f:close();m:exit()
 end
end,'frame')
