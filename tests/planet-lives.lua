-- Declared mapped-RAM fixtures call the real six-way planet dispatcher4B68.
-- No ROM writes, original CPU ROM inputs, or shipping dependencies.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local before=os.getenv('GYRUSS_PLANET_LIVES_BEFORE')=='1'
local names={'Neptune','Uranus','Saturn','Jupiter','Mars','Earth'}
local cases,checks,frames=0,0,0;local counts={0,0,0,0,0,0};local changes={0,0,0,0,0,0}
local errors={};local current=nil;local writes=0;local mars_writes=0;local taps={}
local function rb(a)return mem:read_u8(a)end
local function wb(a,v)mem:write_u8(a,v)end
local function check(v,s)checks=checks+1;if not v then error(s)end end
taps[#taps+1]=mem:install_write_tap(0x9600,0x9600,'planet-life-writes',function(a,d)
 if current then
  writes=writes+1
  check(current.planet==4 and cpu.state.PC.value==0x4cdd,'life write outside native Mars store')
  mars_writes=mars_writes+1
 end
end)
local function run(planet,n,p,side,loop)
 current=nil
 wb(0xc180,0)
 for a=0x9000,0x967f do wb(a,0)end
 for a=0x9800,0x995f do wb(a,0)end
 wb(0x9669,1);wb(0x9662,p);wb(0x9600,n);wb(0x9620,73);wb(0x9640,91)
 wb(0x9609,loop*24+planet*4+3);wb(0x960b,planet*4+3);wb(0x9407,side)
 wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 current={planet=planet};writes=0
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=0x4b68
 coroutine.yield()
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,'planet dispatcher failed to return')
 local expected=before and planet==4 and(n+24)%256 or n
 check(rb(0x9600)==expected,string.format('%s count%d player%d side%d loop%d: got%d expected%d',names[planet+1],n,p,side,loop+1,rb(0x9600),expected))
 check(rb(0x9620)==73 and rb(0x9640)==91,'saved player life counts changed')
 check(writes==(planet==4 and 1 or 0),'unexpected life-store count')
 check(rb(0x9662)==p,'active player changed')
 cases=cases+1;counts[planet+1]=counts[planet+1]+1
 if rb(0x9600)~=n then changes[planet+1]=changes[planet+1]+1 end
 current=nil
end
local co=coroutine.create(function()
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 for planet=0,5 do for n=0,255 do for p=0,1 do for side=0,1 do run(planet,n,p,side,0)end end end end
 -- Later loop profiles and the native8-bit stage boundary, no synthetic
 -- out-of-range total stage values. Loops1..10 are zero-based here.
 for loop=1,10 do for planet=0,5 do if loop*24+planet*4+3<256 then
  for _,n in ipairs({0,1,254,255})do for p=0,1 do for side=0,1 do run(planet,n,p,side,loop)end end end
 end end end
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1;if frames<700 then return end
 local ok,err=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(err)end
 if not ok or coroutine.status(co)=='dead'or frames>9000 then
  local file=assert(io.open('planet-lives.json','w'))
  file:write(string.format('{"passed":%s,"before":%s,"frames":%d,"cases":%d,"checks":%d,"mars_stores":%d,"planets":[',tostring(ok and coroutine.status(co)=='dead'),tostring(before),frames,cases,checks,mars_writes))
  for i,name in ipairs(names)do if i>1 then file:write(',')end;file:write(string.format('{"name":%q,"cases":%d,"life_changes":%d}',name,counts[i],changes[i]))end
  file:write('],"errors":[');for i,e in ipairs(errors)do if i>1 then file:write(',')end;file:write(string.format('%q',e))end
  file:write(']}');file:close();m:exit()
 end
end)
