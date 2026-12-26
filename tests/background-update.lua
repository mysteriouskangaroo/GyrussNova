-- Declared RAM/PC fixtures comparing source-built before/after programs.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_BACKGROUND_CONFIG')))
local base={};for i=1,#cfg.memory,2 do base[#base+1]=tonumber(cfg.memory:sub(i,i+1),16)end
local frames=0;local index=0;local active=false;local returned=false;local start=0;local rows={};local writes={};local taps={}
local refresh_seeded=false
local cases={{mode='captured',phase=225},{mode='full-nmi',phase=224}}
if cfg.standalone then table.remove(cases,2)end
for phase=0,7 do for _,mode in ipairs({'live','empty','mixed','effects'})do cases[#cases+1]={mode=mode,phase=phase}end end
local function hook(a,fn)taps[#taps+1]=mem:install_read_tap(a,a,'background-fixture-'..a,function()local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end end)end
hook(0x23b0,function()if active then start=emu.time()end end)
-- The controller now executes a different instruction count before firing.
-- Compare the unrelated background update with the SAME declared refresh
-- sample. Normalize once, allowing the native bounded retry loop to execute.
hook(0x2c86,function()
 if active and cases[index].mode=='full-nmi'and not refresh_seeded then
  cpu.state.R.value=27;refresh_seeded=true
 end
end)
local function finish()
 if not active or returned then return end
 -- Check the private instruction page against this package's bootstrap
 -- source. Its bytes can differ between the two assembled programs.
 if not cfg.standalone then
  local sub=m.devices[':sub'].spaces.program
  for i=0,255 do
   assert(mem:read_u8(0x9680+i)==sub:read_u8(0xfe54+i),'encounter code page changed')
   assert(mem:read_u8(0x9a00+i)==sub:read_u8(0xf800+i),'capacity code page changed')
  end
 end
 local data={};for a=0x9000,0x9b3f do data[#data+1]=string.format('%02x',mem:read_u8(a))end
 local regs={};for _,name in ipairs({'AF','BC','DE','HL','IX','IY','SP','AF2','BC2','DE2','HL2'})do regs[#regs+1]=string.format('%q:%d',name,cpu.state[name].value)end
 rows[#rows+1]=string.format('{"mode":%q,"phase":%d,"cycles":%d,"memory":%q,"registers":{%s},"writes":[%s]}',cases[index].mode,cases[index].phase,math.floor((emu.time()-start)*3072000+0.5),table.concat(data),table.concat(regs,','),table.concat(writes,','))
 active=false;returned=true;cpu.state.PC.value=0x9fa0
end
hook(0x9fa0,function()if cases[index]and cases[index].mode~='full-nmi'then finish()end end)
hook(0x01a8,function()if cases[index]and cases[index].mode=='full-nmi'then finish()end end)
taps[#taps+1]=mem:install_write_tap(0x9000,0x9b3f,'background-writes',function(a,d)if active then writes[#writes+1]=string.format('[%d,%d]',a,d)end end)
local function setup(c)
 mem:write_u8(0xc180,0);mem:write_u8(0xc000,0)
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 -- The recorded game state predates the two boot-loaded code pages.
 for i,v in ipairs(base)do
  local p=0x9000+i-1
  if (p<0x9680 or p>=0x9780)and(p<0x9a00 or p>=0x9b00)then mem:write_u8(p,v)end
 end
 for p=0x9e00,0x9eaf do mem:write_u8(p,0)end
 mem:write_u8(0xa7fd,0);mem:write_u8(0xa7ff,0)
 if c.mode~='captured'and c.mode~='full-nmi'then
  mem:write_u8(0x9605,36);mem:write_u8(0x9610,0);mem:write_u8(0x9432,0);mem:write_u8(0x9433,0)
  for a=0x9500,0x957f do mem:write_u8(a,255)end
  for id=0,35 do local a=0x90b0+id*16;local s=0x9860+id*4
   local state=c.mode=='live'and 255 or c.mode=='empty'and 0 or c.mode=='effects'and 0xf0 or({0,255,0xf0,31,1,2})[id%6+1]
   mem:write_u8(a,state);mem:write_u8(a+9,id);mem:write_u8(a+15,id+11)
   mem:write_u8(s,192+id%3*16);mem:write_u8(s+3,(id*17+c.phase*31)%256)
  end
 end
 mem:write_u8(0x9400,c.phase);mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 for name,value in pairs(cfg.registers)do if cpu.state[name]then cpu.state[name].value=value end end
 if c.mode=='full-nmi'then
  for a=0x9fea,0x9fff do mem:write_u8(a,0)end
  local p=m.ioport.ports[':P1'].fields
  for _,x in ipairs({{'P1 Left',1},{'P1 Right',2},{'P1 Up',4},{'P1 Down',8},{'P1 Button 1',16}})do p[x[1]]:set_value((base[0x42f+1]&x[2])~=0 and 1 or 0)end
  m.ioport.ports[':DSW2'].fields['Lives'].user_value=0
  m.ioport.ports[':DSW2'].fields['Difficulty'].user_value=(~base[0x42d+1])&0x70
  cpu.state.SP.value=0x9fea
  if mem:read_u8(0x0122)==0x32 then
   cpu.state.AF.value=0x0044 -- XOR A immediately before the watchdog write
   cpu.state.PC.value=0x0122
  else
   cpu.state.PC.value=0x0125 -- Historical builds enter after the sprite copy.
  end
 else
  mem:write_u16(0x9ff0,0x9fa0);cpu.state.SP.value=0x9ff0;cpu.state.PC.value=0x23b0
 end
 writes={};active=true;returned=false;refresh_seeded=false;start=emu.time()
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1;if frames<700 then return end
 if active and not returned then error('background fixture did not finish in a frame')end
 if index==#cases then local f=assert(io.open('result.json','w'));f:write('{"cases":['..table.concat(rows,',')..']}');f:close();m:exit();return end
 index=index+1;setup(cases[index])
end)
