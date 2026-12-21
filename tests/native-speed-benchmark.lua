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
-- In a formation build A6BB consumes Z from the live-player test.
-- Enter at 1EFF to supply it. Keep the timed start at A6BB.
local flight=mem:read_u16(0x2360)==0x4905 and mem:read_u8(0x2339)==0xcd
local actor=flight and 0x1eff or 0xa6bb
-- Count only live vector selections and firing gates within each timed call.
local lookups,fire,fire_frame,eligible
-- Both the earlier and fused builds select one vector per straight batch.
local vector=mem:install_read_tap(0x4f16,0x4f16,'step-vector',function()
 if measured and not flight then lookups=lookups+1 end
end)
local flight_vectors=mem:install_read_tap(0x4f11,0x4f1d,'flight-vector',function(a)
 if measured and flight and (a==0x4f11 or a==0x4f1d)then lookups=lookups+1 end
end)
local batch=mem:install_read_tap(0x1efb,0x1efb,'combined-step',function()
 if measured and mem:read_u8(0x1efe)==0x3a then lookups=lookups+1 end
end)
-- Native callers can now dispatch shot and pose together. Both entries
-- receive the real frame in A. The older package uses only 2BB6.
local function opportunity()
 if measured then fire=fire+1;fire_frame=cpu.state.AF.value>>8 end
end
local shot=mem:install_read_tap(0x2bb6,0x2bb6,'step-shot',opportunity)
local due=mem:install_read_tap(0x2bc6,0x2bc6,'step-eligible',function()
 if measured then eligible=eligible+1 end
end)
local joint,returning_phase
if mem:read_u8(0x26e9)==0x3a then
 local gate=mem:read_u16(0x26ed)
 joint=mem:install_read_tap(gate,gate,'step-joint',opportunity)
 -- Native returns leave at the steering check on three phases out
 -- of four. Count that decision only when the usual 2BB6 is skipped.
 returning_phase=mem:install_read_tap(0x275e,0x275e,'step-return',function()
  if measured and (((cpu.state.AF.value>>8)~mem:read_u8(cpu.state.IX.value+15))&3)~=0 then
   opportunity()
  end
 end)
end
local frame_clock=mem:read_u16(0x233a)==0xa6a3 and 0xa6a3 or 0x4f80
local co=coroutine.create(function()
 wb(0xc180,0);m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 for _,chance in ipairs({false,true})do for stage=3,23,4 do for art=0,1 do for _,profile in ipairs(os.getenv('NATIVE_ONLY')=='1' and {0} or {0,129,194})do
  for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then wb(a,0)end end
  for a=0x9e00,0x9eaf do wb(a,0)end
  wb(0x9000,255);wb(0x9669,1);wb(0x960b,stage-(chance and 0 or 3));wb(0x960d,art)
  wb(0x91ae,chance and 51 or 0);wb(0x9b2d,profile)
  for f=0,31 do
   phase='clock';wb(0x9400,f);invoke(frame_clock)
   for a=0x9010,0x901f do wb(a,0)end;for a=0x9810,0x9817 do wb(a,0)end
   wb(0x9010,255);wb(0x9011,64);wb(0x9012,121);wb(0x9013,179)
   wb(0x9017,200);wb(0x901a,1);wb(0x9810,145);wb(0x9813,67)
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   lookups,fire,fire_frame,eligible=0,0,nil,0
   phase='actor';elapsed=nil;invoke(actor);assert(elapsed,'missing duration')
   assert(fire==(chance and 0 or 1) and (chance or fire_frame==f),'real firing phase')
   local ticks=200-mem:read_u8(0x9017)
   assert(ticks>=1 and ticks<=3 and lookups>=1 and lookups<=ticks,'vector budget')
   local bytes={};for a=0x9010,0x901f do bytes[#bytes+1]=string.format('%02x',mem:read_u8(a))end
   for a=0x9810,0x9817 do bytes[#bytes+1]=string.format('%02x',mem:read_u8(a))end
   assert(mem:read_u8(0x9400)==f and mem:read_u8(0x9e41)==0,'restore real frame/subtick state')
   rows[#rows+1]=string.format('{"chance":%s,"stage":%d,"art":%d,"profile":%d,"frame":%d,"us":%.9f,"ticks":%d,"vectors":%d,"state":"%s"}',tostring(chance),stage,art,profile,f,elapsed,ticks,lookups,table.concat(bytes))
  end
 end end end end
 -- Match complete actor/view results across builds at turns and landings.
 -- The preserved baseline uses the same clocks. Each scaled case schedules
 -- two ticks with all eight slot phases and several oscillator positions.
 local matched={}
 local scaled=os.getenv('NATIVE_ONLY')~='1'
 local landings=0
 for _,kind in ipairs({'straight','segment','turn','terminator','return','landing','independent'})do
  for f=0,63 do
   for a=0x9000,0x92ff do wb(a,0)end
   for a=0x9810,0x98ef do wb(a,0)end
   for a=0x9e40,0x9e4b do wb(a,0)end
   wb(0x939e,0);wb(0x9000,255);wb(0x9669,1);wb(0x960a,5);wb(0x9477,0);wb(0x9478,0)
   wb(0x9400,f);wb(0x9b2d,scaled and 2 or 0);wb(0x9e42,scaled and (frame_clock==0xa6a3 and 128 or 8) or 0);wb(0x9e44,f)
   phase='clock';invoke(frame_clock)
   local id=f%36;local parked=0x90b0+id*16;local parked_view=0x9860+id*4
   local returning=kind=='return'or kind=='landing'
   wb(0x9010,255);wb(0x9011,(f*13)%256);wb(0x9012,f*3);wb(0x9013,255-f)
   wb(0x9014,0);wb(0x9015,f%2==1 and 128 or 0)
   wb(0x9016,kind=='terminator'and 16 or 1)
   wb(0x9017,kind=='turn'and 1 or kind=='straight'and 7 or 0)
   wb(0x9019,id);wb(0x901a,returning and 6 or kind=='independent'and 2 or 1)
   wb(0x901c,126);wb(0x901d,183);wb(0x901f,(f//8)%8)
   wb(0x9475,(f*3)%256);wb(0x9476,f%5)
   wb(0x9810,kind=='landing'and 183+f%5 or 145)
   wb(0x9813,kind=='landing'and (126+f*3)%256 or 67)
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   phase='actor';elapsed=nil;lookups,fire,fire_frame,eligible=0,0,nil,0
   invoke(actor);assert(elapsed,'missing comparison duration')
   local bytes={}
   local function copy(addr,size)
    for i=addr,addr+size-1 do bytes[#bytes+1]=string.format('%02x',mem:read_u8(i))end
   end
   copy(0x9010,16);copy(0x9810,8);copy(parked,16);copy(parked_view,4)
   if mem:read_u8(parked)==255 then landings=landings+1 end
   assert(mem:read_u8(0x9400)==f and mem:read_u8(0x9e41)==0,'comparison clock restore')
   matched[#matched+1]=string.format('{"kind":"%s","frame":%d,"us":%.6f,"state":"%s","fire":%d,"phase":%d,"eligible":%d}',kind,f,elapsed,table.concat(bytes),fire,fire_frame or -1,eligible)
  end
 end
 assert(landings>0,'return never reached a parked identity')
 local paired=assert(io.open('paired.json','w'));paired:write('['..table.concat(matched,',')..']');paired:close()
 local extra=os.getenv('GYRUSS_COMBAT_STATE')
 if extra and extra~='' then
  phase='state'
  dofile(extra)(invoke,wb,mem,cpu)
 end
 phase='done'
end)
emu.register_frame_done(function()
 assert(start and finish and vector and flight_vectors and batch and shot and due and ((joint and returning_phase) or mem:read_u8(0x26e9)~=0x3a));frames=frames+1;if frames<700 then return end
 local ok,e=coroutine.resume(co)
 if not ok or coroutine.status(co)=='dead'then
  local out=assert(io.open('result.json','w'))
  out:write('{"passed":'..tostring(ok and phase=='done')..',"rows":['..table.concat(rows,',')..']}');out:close()
  if not ok then print(e)end;m:exit()
 end
end)
