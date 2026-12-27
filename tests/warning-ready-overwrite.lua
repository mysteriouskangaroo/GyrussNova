-- Observer-only reproduction: native READY erase can overwrite live warnings.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local frames=0;local taps,errors={},{};local collisions,checks,deaths=0,0,0
local snapshot_at=nil;local snapshot=false;local max_nmi,nested=0,0;local nmi=nil
local erases=0
local function rb(a)return mem:read_u8(a)end
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function tap(a,name,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,name,function()
  local p=cpu.state.PC.value;if p==a or p==a+1 then fn()end
 end)
end
tap(0x103,'ready-overwrite-nmi',function()if nmi then nested=nested+1 end;nmi=emu.time()end)
tap(0x1a8,'ready-overwrite-return',function()if nmi then max_nmi=math.max(max_nmi,emu.time()-nmi);nmi=nil end end)
taps[#taps+1]=mem:install_write_tap(0x9000,0x9000,'ready-overwrite-death',function(a,d)
 if d==0xf0 and rb(a)==255 and rb(0x9669)~=0 then deaths=deaths+1 end
end)
taps[#taps+1]=mem:install_write_tap(0x8400,0x87ff,'ready-native-erase',function(a,d)
 -- The shared text eraser now writes at 3823. Keep the previous
 -- instruction site for the optional prior-source negative control.
 local pc=cpu.state.PC.value
 if d~=0x83 or (pc~=0x3824 and pc~=0x382d) then return end
 if pc==0x3824 and (a>0x8657 or a<0x85d7 or (a&31)~=23) then return end
 erases=erases+1;if not snapshot_at then snapshot_at=frames+3 end
 for i=0,rb(0x9b03)-1 do
  local q=0x9b10+5*i
  if mem:read_u16(q)==a and rb(a)==rb(q+4) and (rb(a-1024)==0x21 or rb(a-1024)==0x2f)then
   collisions=collisions+1;if not snapshot_at then snapshot_at=frames+3 end
  end
 end
end)
tap(0x5c22,'ready-after-warning-update',function()
 if rb(0x9669)==0 then return end
 checks=checks+1
 for a=0x8400,0x87ff do
  local color=rb(a-1024)
  if rb(a)==0x83 and (color==0x21 or color==0x2f)then
   fail(string.format('gold-bar blank83 retains warning bank/color%02X at%04X frame%d',color,a,frames))
  end
 end
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 local s=m.ioport.ports[':SYSTEM'].fields
 if frames==600 then s['Coin 1']:set_value(1)elseif frames==606 then s['Coin 1']:set_value(0)
 elseif frames==640 then s['1 Player Start']:set_value(1)elseif frames==646 then s['1 Player Start']:set_value(0)end
 if snapshot_at and frames>=snapshot_at and not snapshot then m.video:snapshot();snapshot=true end
 if (#errors>0 and snapshot)or frames>=3200 then
  local passed=#errors==0 and erases>0 and deaths>0 and checks>0 and snapshot and nested==0 and max_nmi<1/60.606
  local f=assert(io.open('warning-ready-overwrite.json','w'))
  f:write(string.format('{"passed":%s,"frames":%d,"native_ready_overwrites":%d,"native_ready_erased_cells":%d,"native_deaths":%d,"checked_nmi_tails":%d,"snapshot":%s,"nested_nmi":%d,"max_nmi_us":%.3f,"errors":[',tostring(passed),frames,collisions,erases,deaths,checks,tostring(snapshot),nested,max_nmi*1000000))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close();m:exit()
 end
end)
m.ioport.ports[':DSW2'].fields['Lives'].user_value=0
