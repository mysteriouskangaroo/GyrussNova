-- Normal five-life DIP and real inputs. One declared12340 score seed qualifies
-- initials without an extra-life threshold. No forced deaths or ROM/PC writes.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local frames,checks,deaths,resets,gameovers=0,0,0,0,0;local initials=false;local started=false
local pending=nil;local hud_at=nil;local seen={};local errors={};local finish_at=nil
local events=assert(io.open('events.txt','w'));local previous_mode=nil
local function rb(a)return mem:read_u8(a)end
local function check(v,s)checks=checks+1;if not v and #errors<12 then errors[#errors+1]=s end end
local taps={}
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()
 local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end
end)end
m.ioport.ports[':DSW2'].fields['Lives'].user_value=1 -- Native five lives, not255 cheat.
tap(0x0910,'live-life-death',function()
 if not started or rb(0x9669)==0 then return end
 check(pending==nil,'overlapping death debit');pending=math.max(rb(0x9600)-1,0)
end)
tap(0x0922,'live-life-debit-commit',function()
 if not started or pending==nil then return end
 check(rb(0x9600)==pending,'real death debit');deaths=deaths+1;pending=nil
end)
tap(0x42ee,'live-life-HUD',function()if started and rb(0x9669)~=0 then hud_at=frames end end)
tap(0x0989,'live-life-exhausted',function()
 if started then check(rb(0x9600)==0,'game-over at nonzero count');gameovers=gameovers+1;finish_at=frames+1000 end
end)
tap(0x09a3,'game-over-HUD-erased',function()
 if started then
  for _,a in ipairs({0x837e,0x837f,0x839e,0x839f})do check(rb(a)==0,'game over retained ship bank')end
  for i=0,11 do check(rb(0x869e+i*32)==0 and rb(0x869f+i*32)==0,'game over retained HUD')end
 end
end)
tap(0x0a1a,'initials-HUD-erased',function()
 if started and not initials then
  -- The initials screen refills the upper row with the bank-0 blank.
  for i=0,11 do check(rb(0x869e+i*32)==0x83 and rb(0x869f+i*32)==0,'initials retained HUD')end
  for _,a in ipairs({0x837e,0x837f,0x839e,0x839f})do check((rb(a)&0x20)==0,'initials ship bank still selected')end
  initials=true;finish_at=frames+60
 end
end)
tap(0x15a0,'life-leaderboard-qualification',function()events:write('qualification '..frames..' score '..rb(0x9b30)..'/'..rb(0x9b31)..'/'..rb(0x9b32)..'\n');events:flush()end)
tap(0x04ea,'live-life-reset',function()if started then resets=resets+1 end end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1;local sys=m.ioport.ports[':SYSTEM'].fields
 local mode=rb(0x942b)*256+rb(0x942c)
 if mode~=previous_mode then events:write(string.format('f%d mode%04X active%d lives%d\n',frames,mode,rb(0x9669),rb(0x9600)));events:flush();previous_mode=mode end
 if frames==600 then sys['Coin 1']:set_value(1)
 elseif frames==606 then sys['Coin 1']:set_value(0)
 elseif frames==640 then sys['1 Player Start']:set_value(1)
 elseif frames==646 then sys['1 Player Start']:set_value(0)end
 if not started and frames>700 and rb(0x9669)~=0 and rb(0x942b)==3 and rb(0x9000)==255 then
  started=true;mem:write_u8(0x9b30,0x40);mem:write_u8(0x9b31,0x23);mem:write_u8(0x9b32,1);check(rb(0x9600)==5,'five-life DIP initial value');hud_at=frames
 end
 if hud_at and frames>hud_at and rb(0x9669)~=0 then
  local n=rb(0x9600);local text=tostring(math.max(n-1,0))
  check(rb(0x877e)==0xf2 and rb(0x877f)==0xf4 and rb(0x879e)==0xee and rb(0x879f)==0xf3,'aligned HUD ship')
  local positions={0x875f,0x873f,0x871f}
  for i=1,#text do local a=positions[i]
   local c=text:sub(i,i);local g=c==' 'and 0x83 or rb(0x3362+tonumber(c))
   check(rb(a)==g and rb(a-0x400)==17,'yellow live HUD count '..n)
  end
  if not seen[n]then seen[n]=true;m.video:snapshot();events:write('HUD '..n..' at '..frames..'\n');events:flush()end;hud_at=nil
 end
 if #errors>0 or finish_at and frames>=finish_at or frames>=18000 then
  local passed=started and deaths==5 and gameovers==1 and resets==0 and pending==nil and initials and #errors==0
  for n=1,5 do passed=passed and seen[n]==true end
  m.video:snapshot();events:close()
  local f=assert(io.open('lives-gameplay.json','w'));f:write(string.format('{"passed":%s,"initials":%s,"frames":%d,"deaths":%d,"gameovers":%d,"resets":%d,"checks":%d,"errors":[',tostring(passed),tostring(initials),frames,deaths,gameovers,resets,checks))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close();m:exit()
 end
end)
