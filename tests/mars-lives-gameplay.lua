-- Developer-selected Mars, then natural bonus play/results and Earth entry.
-- One declared last-life RAM seed before the opening native HUD draw.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local dev=dofile(assert(os.getenv('GYRUSS_DEV_CONTROLS')))({keyboard=false})
local target=tonumber(os.getenv('GYRUSS_MARS_STAGE')or'20')
local before=os.getenv('GYRUSS_MARS_BEFORE')=='1'
local expected=before and 25 or 1
local f=0;local seeded=false;local requested=false;local reached=nil;local results=false
local writes=0;local old_lives=nil;local new_lives=nil;local hud_at=nil;local zero_hud=false
local errors={};local taps={};local log=assert(io.open('events.txt','w'))
local function rb(a)return mem:read_u8(a)end
local function check(v,s)if not v then errors[#errors+1]=s end end
local function event(s)log:write(string.format('f%d stage%d state%d total_lives%d %s\n',f,rb(0x9609)+1,rb(0x942c),rb(0x9600),s));log:flush()end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end end)end
tap(0x42ee,'Mars-life-HUD',function()if seeded then hud_at=f;event('HUD draw')end end)
tap(0xc2a,'Mars-result',function()if requested then results=true;event('RESULTS earned_BCD '..rb(0x917e));check(rb(0x9600)==expected,'wrong life count at results')end end)
taps[#taps+1]=mem:install_write_tap(0x9600,0x9600,'Mars-life-store',function(a,d)
 if seeded and cpu.state.PC.value==0x4cdd then
  writes=writes+1;old_lives=rb(a);new_lives=d
  event(string.format('Mars store old=%d new=%d PC4CDD',old_lives,d))
  check(old_lives==1 and d==expected,'Mars life delta')
 end
end)
tap(0x04ea,'Mars-reset',function()if seeded then check(false,'unexpected reset')end end)
local previous=nil
emu.register_frame_done(function()
 assert(taps and dev.taps);f=f+1
 local sys=m.ioport.ports[':SYSTEM'].fields
 if f==600 then sys['Coin 1']:set_value(1)elseif f==606 then sys['Coin 1']:set_value(0)elseif f==640 then sys['1 Player Start']:set_value(1)elseif f==646 then sys['1 Player Start']:set_value(0)end
 if not seeded and rb(0x9669)~=0 and rb(0x942b)==3 and rb(0x942c)==4 then
  mem:write_u8(0x9600,1);mem:write_u8(0x9620,1);seeded=true;event('last-life seed before opening HUD')
 end
 if hud_at and f>hud_at then
  if not requested then zero_hud=rb(0x875f)==rb(0x3362);check(zero_hud,'opening HUD must show0 spares')end
  if rb(0x9609)==target then
   local text=tostring(expected-1);local pos={0x875f,0x873f,0x871f}
   for i=1,3 do local glyph=i<=#text and rb(0x3362+tonumber(text:sub(i,i)))or (before and 0x83 or 0) -- Nova clears with the shared blank in both banks.
    check(rb(pos[i])==glyph,'Earth spare digit/blank '..i)
   end
  end
  hud_at=nil
 end
 if seeded and not requested and rb(0x9000)==255 and rb(0x942c)==7 then check(zero_hud,'opening HUD not observed');dev.request(target);requested=true end
 if requested then
  local key=rb(0x9609)*256+rb(0x942c);if key~=previous then event('STATE');previous=key end
  if rb(0x9609)==target and rb(0x942c)==7 and not reached then reached=f;event('EARTH gameplay');check(results,'results not observed');check(rb(0x9600)==expected,'Earth lives')end
 end
 if reached and f>=reached+5 or #errors>0 or f>=13000 then
  check(reached~=nil and results and writes==1,'incomplete Mars-to-Earth scenario')
  event('DONE');log:close()
  local file=assert(io.open('mars-lives.json','w'))
  file:write(string.format('{"passed":%s,"before":%s,"stage":%d,"frames":%d,"mars_stores":%d,"old_total":%d,"new_total":%d,"earth_spares":%d,"opening_zero_hud":%s,"errors":[',tostring(#errors==0),tostring(before),target,f,writes,old_lives or -1,new_lives or -1,rb(0x9600)-1,tostring(zero_hud)))
  for i,e in ipairs(errors)do if i>1 then file:write(',')end;file:write(string.format('%q',e))end
  file:write(']}');file:close();m:exit()
 end
end)
