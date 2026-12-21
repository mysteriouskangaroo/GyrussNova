-- Matched RAM inputs for the release loop, beam endpoint, three player
-- volleys and Nova sprite suffix. Only spacing table reads are substituted.
local m=manager.machine
local cpu=m.devices[':maincpu']
local mem=cpu.spaces.program
local cases,results,taps={},{},{}
local frame,index,active,start,reads=0,0,false,0,0
local function case(name,pc,seed)
 cases[#cases+1]={name=name,pc=pc,seed=seed}
end
for i=0,95 do case('release',0x355e,i)end
for i=0,255 do case('beam',0x4954,i)end
for i=0,63 do case('shots',0x204a,i)end
for i=0,1 do case('copy',0x9abb,i)end
taps[1]=mem:install_read_tap(0x9f96,0x9f9b,'spacing-fixture',function(a)
 if active and cases[index].name=='release'then
  reads=reads+1
  return ((cases[index].seed%4)*85+(a-0x9f96)*57)%256
 end
end)
local function setup(c)
 local i=c.seed
 mem:write_u8(0xc180,0)
 mem:write_u8(0xc000,0)
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 for _,range in ipairs({{0x9000,0x967f},{0x9780,0x99ff},{0x9b00,0x9b67},{0x9e00,0x9eaf}})do
  for a=range[1],range[2]do mem:write_u8(a,0)end
 end
 for _,r in ipairs({'AF','BC','DE','HL','AF2','BC2','DE2','HL2'})do cpu.state[r].value=0 end
 cpu.state.IX.value=0x9010
 cpu.state.IY.value=0x9810
 mem:write_u8(0x9400,i%8)
 mem:write_u8(0x9000,255)
 mem:write_u8(0x9001,127)
 if c.name=='release'then
  mem:write_u8(0x9609,math.min((i//8)*24+7,255))
  mem:write_u8(0x91ae,(i//4)%2*51)
  mem:write_u8(0x9b02,1)
  mem:write_u16(0x9b0c,0x9fa9)
  mem:write_u8(0x9b06,67)
  mem:write_u8(0x9b07,i%2*255)
  mem:write_u8(0x9b2f,(i%6)*4)
  mem:write_u8(0x9fa8,6)
  for j,wait in ipairs({0,3,17,63,128,253})do
   local a=0x9fa9+(j-1)*3
   mem:write_u8(a,20*j);mem:write_u8(a+1,7*j);mem:write_u8(a+2,wait)
  end
 elseif c.name=='beam'then
  mem:write_u8(0x9011,255)
  mem:write_u8(0x9013,(i*33)%256)
  mem:write_u8(0x9014,i%2)
  mem:write_u8(0x9810,32+(i*7)%224)
  mem:write_u8(0x9813,i)
  mem:write_u8(0x9001,(i+32)%256)
 elseif c.name=='shots'then
  mem:write_u8(0x930e,(i//8)%2)
  for j=0,2 do
   mem:write_u8(0x9300+j*16,255-(i//8)%2)
   mem:write_u8(0x930f+j*16,j)
   mem:write_u8(0x9900+j*8,({40,127,238,239})[i//16+1])
   mem:write_u8(0x9903+j*8,(i*15+j*3)%256)
  end
 else
  for a=0x9e50,0x9e97 do mem:write_u8(a,(a*57)%256)end
  for a=0xa100,0xa3ff do mem:write_u8(a,0x55)end
  cpu.state.HL.value=0x997e;cpu.state.DE.value=0xa17e+i*512;cpu.state.BC.value=1
 end
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=c.pc
 reads=0;active=true;start=emu.time()
end
taps[2]=mem:install_read_tap(0x9fa0,0x9fa0,'matched-return',function()
 if not active then return end
 local elapsed=math.floor((emu.time()-start)*3072000+0.5)
 active=false
 local c=cases[index]
 local data={}
 local function take(first,last)
  for a=first,last do data[#data+1]=string.format('%02x',mem:read_u8(a))end
 end
 if c.name=='copy'then take(0xa100,0xa3ff)
 else
  take(0x9000,0x967f);take(0x9780,0x99ff);take(0x9b00,0x9b67);take(0x9e00,0x9eaf)
 end
 results[index]=string.format('%s,%d,%d,%d,%s',c.name,c.seed,elapsed,reads,table.concat(data))
end)
emu.register_frame_done(function()
 assert(taps);frame=frame+1
 if frame<700 then return end
 assert(not active,'fixture timed out '..index)
 if index==#cases then
  local f=assert(io.open('matched.csv','w'))
  f:write(table.concat(results,'\n'));f:close();m:exit();return
 end
 index=index+1;setup(cases[index])
end)
