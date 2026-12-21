-- Identical declared actor fixtures for two source-built packages. No clocks,
-- ROM instructions, collisions or gameplay settings are patched.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local frames,phase=0,'boot';local rows={};local measured=nil;local elapsed=nil
local function wb(a,v)mem:write_u8(a,v)end
local function invoke(pc)
 wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=pc;coroutine.yield()
 assert(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,'fixture return')
end
local start=mem:install_read_tap(0xa6bb,0xa6bb,'benchmark-start',function()
 if phase=='actor'and(cpu.state.PC.value==0xa6bb or cpu.state.PC.value==0xa6bc)then measured=emu.time()end
end)
local finish=mem:install_read_tap(0x9fa0,0x9fa0,'benchmark-end',function()
 if measured then elapsed=(emu.time()-measured)*1000000;measured=nil end
end)
-- Count only live vector selections and firing gates within each timed call.
local lookups,fire,fire_frame
local vector=mem:install_read_tap(0x4f16,0x4f16,'step-vector',function()
 if measured then lookups=lookups+1 end
end)
local shot=mem:install_read_tap(0x2bb6,0x2bb6,'step-shot',function()
 if measured then fire=fire+1;fire_frame=cpu.state.AF.value>>8 end
end)
local co=coroutine.create(function()
 wb(0xc180,0);m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 for _,chance in ipairs({false,true})do for stage=3,23,4 do for art=0,1 do for _,profile in ipairs(os.getenv('NATIVE_ONLY')=='1' and {0} or {0,129,194})do
  for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then wb(a,0)end end
  for a=0x9e00,0x9eaf do wb(a,0)end
  wb(0x9000,255);wb(0x9669,1);wb(0x960b,stage-(chance and 0 or 3));wb(0x960d,art)
  wb(0x91ae,chance and 51 or 0);wb(0x9b2d,profile)
  for f=0,31 do
   phase='clock';wb(0x9400,f);invoke(0x4f80)
   for a=0x9010,0x901f do wb(a,0)end;for a=0x9810,0x9817 do wb(a,0)end
   wb(0x9010,255);wb(0x9011,64);wb(0x9012,121);wb(0x9013,179)
   wb(0x9017,200);wb(0x901a,1);wb(0x9810,145);wb(0x9813,67)
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   lookups,fire,fire_frame=0,0,nil
   phase='actor';elapsed=nil;invoke(0xa6bb);assert(elapsed,'missing duration')
   assert(fire==(chance and 0 or 1) and (chance or fire_frame==f),'real firing phase')
   local ticks=200-mem:read_u8(0x9017)
   assert(ticks>=1 and ticks<=3 and lookups>=1 and lookups<=ticks,'vector budget')
   local bytes={};for a=0x9010,0x901f do bytes[#bytes+1]=string.format('%02x',mem:read_u8(a))end
   for a=0x9810,0x9817 do bytes[#bytes+1]=string.format('%02x',mem:read_u8(a))end
   assert(mem:read_u8(0x9400)==f and mem:read_u8(0x9e41)==0,'restore real frame/subtick state')
   rows[#rows+1]=string.format('{"chance":%s,"stage":%d,"art":%d,"profile":%d,"frame":%d,"us":%.9f,"ticks":%d,"vectors":%d,"state":"%s"}',tostring(chance),stage,art,profile,f,elapsed,ticks,lookups,table.concat(bytes))
  end
 end end end end
 local extra=os.getenv('GYRUSS_COMBAT_STATE')
 if extra and extra~='' then
  phase='state'
  dofile(extra)(invoke,wb,mem,cpu)
 end
 phase='done'
end)
emu.register_frame_done(function()
 assert(start and finish and vector and shot);frames=frames+1;if frames<700 then return end
 local ok,e=coroutine.resume(co)
 if not ok or coroutine.status(co)=='dead'then
  local out=assert(io.open('result.json','w'))
  out:write('{"passed":'..tostring(ok and phase=='done')..',"rows":['..table.concat(rows,',')..']}');out:close()
  if not ok then print(e)end;m:exit()
 end
end)
