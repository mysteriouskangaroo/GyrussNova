-- Read-only ownership audit before allocating any new tuning code/state.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local subcpu=m.devices[':sub'];local sub=subcpu.spaces.program
local active=false;local frames=0;local writes={};local taps={};local min_foreground=0x9800
local function watch(space,device,lo,hi,name)
 taps[#taps+1]=space:install_write_tap(lo,hi,name,function(a,d)
  if not active then return end
  local key=string.format('%s:%04X:%04X',name,a,device.state.PC.value)
  writes[key]=(writes[key]or 0)+1
 end)
end
watch(mem,cpu,0x9680,0x977f,'main-private')
watch(mem,cpu,0xa720,0xa7ef,'main-shared')
watch(sub,subcpu,0x6720,0x67ef,'sub-shared')
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if frames>300 then active=true end
 local sp=cpu.state.SP.value
 if sp>=0x9600 and sp<0x9800 then min_foreground=math.min(min_foreground,sp)end
end)
emu.register_stop(function()
 local rows={};for key,n in pairs(writes)do rows[#rows+1]=string.format('%q:%d',key,n)end
 local f=assert(io.open('tuning-ram-audit.json','w'))
 f:write(string.format('{"frames":%d,"minimum_foreground_sp":%d,"writes":{%s}}',frames,min_foreground,table.concat(rows,',')));f:close()
end)
dofile(assert(os.getenv('GYRUSS_RAM_AUDIT_BASE')))
