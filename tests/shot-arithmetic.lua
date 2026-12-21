-- Execute complete source-built2C55 initialization; test-only fixtures/stub in RAM.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_SHOT_ARITHMETIC_CONFIG')))
local taps,errors={},{},{};local current,index,returned=nil,0,false;local started=nil;local max_cycles=0
local function fail(s)if #errors<12 then errors[#errors+1]=string.format('case%d r%d d%d: %s',index,current.radius,current.delta,s)end end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()local p=cpu.state.PC.value;if p==a or p==a+1 then fn()end end)end
tap(0x2c55,'shot-arithmetic-start',function()started=emu.time()end)
local previous_speed=nil;local sample
local full={count=0,total=0,peak=0}
local half={count=0,total=0,peak=0}
local changed={count=0,total=0,peak=0};local repeated={count=0,total=0,peak=0}
tap(0x9fa0,'shot-arithmetic-return',function()
 if returned or not started then return end
 returned=true
 local cycles=math.floor((emu.time()-started)*3072000+0.5)
 max_cycles=math.max(max_cycles,cycles)
 sample.count=sample.count+1;sample.total=sample.total+cycles;sample.peak=math.max(sample.peak,cycles)
end)
local function setup(c)
 current=c;returned=false;started=nil;c.wait=0
 local speed=mem:read_u16(0x4474+c.stage*2)
 sample=c.full and full or c.half and half or ((speed==previous_speed)and repeated or changed)
 if previous_speed==nil then mem:write_u8(0x9e4c,0)end
 previous_speed=speed
 mem:write_u8(0xc180,0)
 -- Keep the bootstrapped tuning and capacity routines intact.
 for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
 mem:write_u8(0x9e35,c.full and 128 or c.half and 64 or 84) -- 150%, 125% or 133%.
 for a=0x9330,0x933f do mem:write_u8(a,0xa5)end
 mem:write_u8(0x9000,255);mem:write_u8(0x905e,14);mem:write_u8(0x9444,4);mem:write_u8(0x960a,c.stage)
 mem:write_u8(0x9810,c.radius);mem:write_u8(0x9813,c.angle);mem:write_u8(0x9013,c.fraction)
 mem:write_u8(0x9543,0)
 -- Prime bank contains the chosen shadow slot, matching the native allocator.
 local b={0x21,0x18,0x99,0xd9,0x21,0x30,0x93,0x0e,c.target,0xcd,0x55,0x2c,0xc3,0xa0,0x9f}
 for i,v in ipairs(b)do mem:write_u8(0x9fa8+i-1,v)end
 -- Hit the timing tap once, then idle at a different address.
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa3)
 mem:write_u8(0x9fa3,0xc3);mem:write_u16(0x9fa4,0x9fa3)
 cpu.state.SP.value=0x9ff0;cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810;cpu.state.PC.value=0x9fa8
end
local function check(c)
 c.wait=c.wait+1;if not returned and c.wait<8 then return false end
 if not returned then fail('initializer did not return');return end
 if cpu.state.IX.value~=0x9010 or cpu.state.IY.value~=0x9810 or cpu.state.SP.value~=0x9ff0 then fail('actor pointer/stack convention changed')end
 for off,want in pairs(c.expected)do if mem:read_u8(0x9330+off)~=want then fail('field'..off..' got'..mem:read_u8(0x9330+off)..' expected'..want)end end
 if mem:read_u8(0x9918)~=c.radius or mem:read_u8(0x991b)~=c.angle or mem:read_u8(0x9333)~=c.fraction then fail('initial position/fraction changed')end
 if mem:read_u8(0x9331)~=0xa5 or mem:read_u8(0x9332)~=0xa5 then fail('unused bullet fields acquired writes')end
 local speed=65536-(256*mem:read_u8(0x9337)+mem:read_u8(0x9338));local base=65536-mem:read_u16(0x4474+c.stage*2)
 if speed<base or speed*100>base*(c.full and 150 or c.half and 125 or 133) then fail('speed range changed')end
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 if current and check(current)==false then return end
 if #errors>0 or index==#cfg.cases then
  local function metrics(g)
   return string.format('{"count":%d,"total_cycles":%d,"max_cycles":%d}',g.count,g.total,g.peak)
  end
  local f=assert(io.open('result.json','w'))
  f:write(string.format('{"passed":%s,"cases":%d,"max_initializer_cycles":%d,"changed":%s,"repeated":%s,"full":%s,"half":%s,"errors":[',tostring(#errors==0),index,max_cycles,metrics(changed),metrics(repeated),metrics(full),metrics(half)))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close();m:exit();return
 end
 index=index+1;setup(cfg.cases[index])
end)
