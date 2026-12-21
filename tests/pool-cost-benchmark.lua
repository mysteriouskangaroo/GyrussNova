-- Fixed seeded workload: actual compiled scans, native clocks, no ROM patches.
-- Times only routed updates or enemy-shot updates, not a whole NMI.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local frames,phase=0,'boot';local rows={};local stamp,elapsed=nil,nil;local taps={}
local function wb(a,v)mem:write_u8(a,v)end
local function invoke(pc)
 wb(0xc000,0);wb(0xc180,0);wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state.SP.value=0x9ff0;cpu.state.PC.value=pc
 elapsed=nil;coroutine.yield()
 assert(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,'fixture return')
 assert(elapsed,'missing timing tap')
end
for _,pc in ipairs({0x2339,0x2190})do local address=pc
 taps[#taps+1]=mem:install_read_tap(address,address,'pool-cost-start-'..address,function()
  local p=cpu.state.PC.value;if phase=='measure'and(p==address or p==address+1)then stamp=emu.time()end
 end)
end
taps[#taps+1]=mem:install_read_tap(0x9fa0,0x9fa0,'pool-cost-return',function()
 if stamp then elapsed=(emu.time()-stamp)*1000000;stamp=nil end
end)
local function clear(frame)
 for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then wb(a,0)end end
 for a=0x9e00,0x9eaf do wb(a,0)end
 wb(0x9000,255);wb(0x9001,64);wb(0x9669,1);wb(0x9400,frame)
end
local function seed(a,v,id)
 wb(a,255);wb(a+1,64);wb(a+2,121);wb(a+3,179);wb(a+7,200)
 wb(a+9,id);wb(a+10,1);wb(a+15,id);wb(v,145);wb(v+3,67)
end
local function row(kind,speed,active,frame)
 rows[#rows+1]=string.format('{"kind":%q,"speed":%d,"active":%d,"frame":%d,"us":%.9f}',kind,speed,active,frame,elapsed)
end
local co=coroutine.create(function()
 wb(0xc180,0);m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 -- For an entry-only workbook, seed just the incoming percentage
 -- even on older builds with the general dispatcher.
 local scale=1
 for i=0,10 do
  if (mem:read_u8(0x4122+i)&12)~=0 then scale=5 end
 end
 for code=0,(mem:read_u8(0x2339)==0x3a and 0 or 2) do for active=0,1 do for frame=0,31 do
  clear(frame);wb(0x9b2d,code*scale)
  local rate=16+code*4
  wb(0x9e42,(frame*rate)%16);wb(0x9e46,(frame*rate)%16)
  wb(0x9e44,(frame*rate//16)%256);wb(0x9e48,(frame*rate//16)%256)
  if active==1 then
   for i=0,9 do seed(0x9010+16*i,0x9810+8*i,i)end
   for i=0,2 do seed(0x9e00+16*i,0x9e80+8*i,10+i)end
  end
  phase='measure';invoke(0x2339);row('actors',100+25*code,active,frame)
 end end end
 for active=0,1 do for frame=0,31 do
  clear(frame)
  if active==1 then for i=0,9 do local a=0x9330+16*i;local v=0x9e50+4*i
   wb(a,255);wb(a+5,10);wb(a+7,254);wb(v,145);wb(v+3,67)
  end end
  phase='measure';invoke(0x2190);row('bullets',100,active,frame)
 end end
 phase='done'
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1;if frames<700 then return end
 local ok,e=coroutine.resume(co)
 if not ok or coroutine.status(co)=='dead'then
  local f=assert(io.open('result.json','w'))
  f:write('{"passed":'..tostring(ok and phase=='done')..',"rows":['..table.concat(rows,',')..']}');f:close()
  if not ok then print(e)end;m:exit()
 end
end)
