-- Read-only entrance observer; only existing developer controls select boards.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local dev=dofile(assert(os.getenv('GYRUSS_DEV_CONTROLS')))({keyboard=false})
local delay=tonumber(os.getenv('GYRUSS_START_DELAY')or '0')
local random_groups=os.getenv("GYRUSS_RANDOM_GROUPS")=="1"
local stages=random_groups and{25,26,27,28,41,45,48}or{13,14,15,17,18,19,21,22,23};local wanted=1;local frame=0
local resets,code_writes,attempt=0,0,0
local records={};local taps={};local seen={};local last=nil;local requested=false
m.ioport.ports[':DSW2'].fields['Lives'].user_value=0
local function rb(a)return mem:read_u8(a)end
taps[1]=mem:install_read_tap(0x35bb,0x35bb,'late-planet-actual-entrance',function()
 local pc=cpu.state.PC.value;if pc~=0x35bb and pc~=0x35bc then return end
 if not requested or rb(0x9669)==0 or rb(0x9478)~=0 or rb(0x9609)+1~=stages[wanted]then return end
 local base=rb(0x961f)==1 and 0x9030 or 0x9010
 if cpu.state.IX.value~=base then return end
 local batch=rb(0x960d);if batch<1 or batch>4 then return end
 local key=stages[wanted]..'/'..batch;if seen[key]then return end;seen[key]=true
 local iy=cpu.state.IY.value
 records[#records+1]={attempt=attempt,board=stages[wanted],batch=batch,rotation=rb(0x9b00),reverse=rb(0x9b01),angle=rb(iy+3),route=rb(base+5),frame=frame,catalog=rb(0x9b2f),count=rb(0x91fe),vector=rb(base+4),survival=rb(0x961f)==1}
 if batch==4 then last=frame end
end)
-- An actual turn reset permits the next batch to reuse a shape.
taps[#taps+1]=mem:install_read_tap(0x14c7,0x14c7,'entrance-attempt',function()
 local pc=cpu.state.PC.value
 if pc==0x14c7 or pc==0x14c8 then attempt=attempt+1 end
end)
taps[#taps+1]=mem:install_read_tap(0x04ea,0x04ea,'entrance-gameplay-reset',function()
 if requested and(cpu.state.PC.value==0x04ea or cpu.state.PC.value==0x04eb)then resets=resets+1 end
end)
taps[#taps+1]=mem:install_write_tap(0x9680,0x977f,'entrance-gameplay-helper-ownership',function()
 if frame>700 then code_writes=code_writes+1 end
end)
local function report()
 local f=assert(io.open('result.json','w'));f:write('{"completed":'..tostring(wanted>#stages)..',"resets":'..resets..',"code_writes":'..code_writes..',"records":[')
 for i,r in ipairs(records)do if i>1 then f:write(',')end
  f:write(string.format('{"attempt":%d,"board":%d,"batch":%d,"rotation":%d,"reverse":%d,"angle":%d,"route":%d,"frame":%d,"catalog":%d,"count":%d,"vector":%d,"survival":%s}',r.attempt,r.board,r.batch,r.rotation,r.reverse,r.angle,r.route,r.frame,r.catalog,r.count,r.vector,tostring(r.survival)))
 end;f:write(']}');f:close()
end
emu.register_frame_done(function()
 assert(taps and dev.taps);frame=frame+1
 local f=frame-delay;local sys=m.ioport.ports[':SYSTEM'].fields;local p=m.ioport.ports[':P1'].fields
 if f==600 then sys['Coin 1']:set_value(1)elseif f==606 then sys['Coin 1']:set_value(0)
 elseif f==640 then sys['1 Player Start']:set_value(1)elseif f==646 then sys['1 Player Start']:set_value(0)end
 p['P1 Left']:set_value(frame%160<80 and 1 or 0);p['P1 Right']:set_value(frame%160>=80 and 1 or 0)
 p['P1 Button 1']:set_value(frame%6<3 and 1 or 0)
 if not requested and rb(0x9669)~=0 and rb(0x9000)==255 and rb(0x942c)==7 then
  requested=dev.request(stages[wanted])
 end
 if last and frame-last>=90 and rb(0x9000)==255 and not dev.pending()then
  wanted=wanted+1;last=nil
  if wanted<=#stages then dev.request(stages[wanted])end
 end
 if wanted>#stages or frame>=50000 then report();m:exit()end
end)
