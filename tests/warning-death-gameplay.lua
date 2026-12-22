-- Real inputs plus one declared player-state death seed while warnings are visible.
-- Recolor mode also seeds one color-only takeover, leaving its warning glyph.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces.program
local recolor=os.getenv('GYRUSS_WARNING_RECOLOR')=='1'
local taps,errors,cells={},{},{};local frames=0;local seeded=false;local seed_frame=nil
local cleaned,ready,respawn,ready_shot=false,false,false,false;local nmi,max_nmi,nested=nil,0,0
local lower_ready_seen=false
local function rb(a)return mem:read_u8(a)end
local function rw(a)return mem:read_u16(a)end
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()local p=cpu.state.PC.value;if p==a or p==a+1 then fn()end end)end
local function is_owned(a)
 for i=0,rb(0x9b03)-1 do if rw(0x9b10+5*i)==a then return true end end
 return false
end
tap(0x103,'warning-death-nmi-start',function()if nmi then nested=nested+1 end;nmi=emu.time()end)
tap(0x1a8,'warning-death-nmi-end',function()if nmi then
 local elapsed=emu.time()-nmi
 if elapsed>=1/60.606 then fail(string.format('late frame %d mode %02x at %.3f us',frames,rb(0x942c),elapsed*1000000))end
 max_nmi=math.max(max_nmi,elapsed);nmi=nil end end)
tap(0x5c22,'warning-death-cleanup',function()
 if seeded and not cleaned then
  if rb(0x9b03)~=0 or rb(0x9b02)~=0 or rb(0x9b0e)~=0 then fail('death left warning ownership/forecast pending')end
  for _,c in ipairs(cells)do
   if rb(c.address)==c.code then fail('death left a warning glyph at'..string.format('%04X',c.address))end
   if recolor and c.recolored and rb(c.address-1024)~=6 then fail('cleanup overwrote later native color')end
  end
  cleaned=true
 end
end)
local function report()
 local passed=#errors==0 and seeded and cleaned and ready and respawn and ready_shot and lower_ready_seen and nested==0 and max_nmi<1/60.606
 if not lower_ready_seen then fail('READY not observed at x88,y184')end
 local f=assert(io.open('warning-death.json','w'))
 f:write(string.format('{"passed":%s,"recolor_fixture":%s,"frames":%d,"death_seed_frame":%d,"warning_cells":%d,"cleared_first_nmi":%s,"ready_seen":%s,"respawn_seen":%s,"ready_snapshot":%s,"nested_nmi":%d,"max_nmi_us":%.3f,"errors":[',tostring(passed),tostring(recolor),frames,seed_frame or 0,#cells,tostring(cleaned),tostring(ready),tostring(respawn),tostring(ready_shot),nested,max_nmi*1000000))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
 f:write(']}');f:close();m:exit()
end
local ready_frame,respawn_frame=nil,nil
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 local sys=m.ioport.ports[":SYSTEM"].fields;local p=m.ioport.ports[":P1"].fields
 if frames==600 then sys['Coin 1']:set_value(1)elseif frames==606 then sys['Coin 1']:set_value(0)
 elseif frames==640 then sys['1 Player Start']:set_value(1)elseif frames==646 then sys['1 Player Start']:set_value(0)end
 p['P1 Left']:set_value(frames%160<80 and 1 or 0);p['P1 Right']:set_value(frames%160>=80 and 1 or 0)
 p['P1 Button 1']:set_value(frames%6<3 and 1 or 0)
 if not seeded and rb(0x9669)~=0 and rb(0x942b)==3 and rb(0x942c)==7 and rb(0x9000)==255 and rb(0x9b03)>0 then
  local valid=true
  for i=0,rb(0x9b03)-1 do
   local q=0x9b10+5*i;local a=rw(q);local code=rb(q+4)
   if rb(a)~=code then valid=false end
   cells[#cells+1]={address=a,code=code,old=rb(q+2),oldcolor=rb(q+3),recolored=recolor and i==0}
  end
  if valid then
   if recolor then mem:write_u8(cells[1].address-1024,6)end
   mem:write_u8(0x9000,0xf0);seeded=true;seed_frame=frames
  else cells={}end
 end
 if seeded and cleaned then
  local lower=true
  for i=0,4 do if rb(0x8657-32*i)~=rb(0x3045+i) then lower=false end end
  if lower then lower_ready_seen=true end
  for _,c in ipairs(cells)do if rb(c.address)==c.code and not is_owned(c.address)then fail('unowned warning residue during death/READY')end end
  if frames>seed_frame+10 and rb(0x9000)==254 and (rb(0x942c)==3 or rb(0x942c)==4) and not ready then ready=true;ready_frame=frames end
  if ready_frame and frames==ready_frame+3 then m.video:snapshot();ready_shot=true end
  if ready and rb(0x9000)==255 and not respawn then respawn=true;respawn_frame=frames end
 end
 if #errors>0 or respawn_frame and frames>respawn_frame+100 or frames>=3000 then report()end
end)
m.ioport.ports[":DSW2"].fields['Lives'].user_value=0
