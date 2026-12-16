-- Real coin/start/dual joystick/fire play with one declared high-score RAM seed
-- and one native0400 redraw packet. No ROM/PC/clock changes or forced deaths.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local taps={};local frames=0;local seeded=false;local expected={12345678,123456789};local high=111111111
local commits={0,0};local seen={false,false};local errors={};local checks=0;local snapshots=0
local nmi,max_nmi,nested=nil,0,0;local resets=0;local finish_at=nil
local function rb(a)return mem:read_u8(a)end
local function wb(a,v)mem:write_u8(a,v)end
local function put(a,n)
 for i=0,2 do local v=n%100;wb(a+i,(v//10)*16+v%10);n=n//100 end
 wb(a+3,n%10);wb(a+4,n//10)
end
local function score(a)
 local n=0;for i=2,0,-1 do local v=rb(a+i);n=n*100+(v>>4)*10+(v&15)end
 return n+rb(a+3)*1000000+rb(a+4)*10000000
end
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()local p=cpu.state.PC.value;if p==a or p==a+1 then fn()end end)end
tap(0x103,'wide-score-nmi',function()if nmi then nested=nested+1 end;nmi=emu.time()end)
tap(0x1a8,'wide-score-nmi-return',function()if nmi then max_nmi=math.max(max_nmi,emu.time()-nmi);nmi=nil end end)
tap(0x4ea,'wide-score-reset',function()if seeded then resets=resets+1 end end)
tap(0x685,'wide-score-commit',function()
 if not seeded or rb(0x9669)==0 then return end
 local command=cpu.state.AF.value>>8
 if command==0 then return end
 if command>15 then fail('invalid score command');return end
 local p=rb(0x9662)+1;local a=0x413d+command*3;local amount=0
 for i=2,0,-1 do local v=rb(a+i);amount=amount*100+(v>>4)*10+(v&15)end
 expected[p]=(expected[p]+amount)%360000000;high=math.max(high,expected[p]);commits[p]=commits[p]+1
end)
tap(0x5f4,'wide-score-verify',function()
 if not seeded then return end
 checks=checks+1
 if score(0x9b30)~=expected[1]or score(0x9b35)~=expected[2]or score(0x940b)~=high then fail('live score/death/turn preservation differs from queued awards')end
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1;local system=m.ioport.ports[':SYSTEM'].fields
 if frames==600 or frames==620 then system['Coin 1']:set_value(1)
 elseif frames==606 or frames==626 then system['Coin 1']:set_value(0)
 elseif frames==660 then system['2 Players Start']:set_value(1)
 elseif frames==666 then system['2 Players Start']:set_value(0)end
 for _,port in ipairs({':P1',':P2'})do
  local fields=m.ioport.ports[port].fields;local p=port==':P1'and'P1'or'P2'
  fields[p..' Left']:set_value(frames%160<80 and 1 or 0)
  fields[p..' Right']:set_value(frames%160>=80 and 1 or 0)
  fields[p..' Button 1']:set_value(frames%6<3 and 1 or 0)
 end
 if not seeded and rb(0x9669)~=0 and rb(0x942b)==3 and rb(0x9458)~=0 and rb(0x942c)==4 then
  local q=0x9500+rb(0x9432)
  if rb(q)==255 then
   put(0x9b30,expected[1]);put(0x9b35,expected[2]);put(0x940b,high)
   wb(q,4);wb(q+1,0);wb(0x9432,(rb(0x9432)+2)%64);seeded=true
  end
 end
 if seeded and rb(0x9669)~=0 and rb(0x9000)==255 then
  local p=rb(0x9662)+1
  if not seen[p]and commits[p]>0 then seen[p]=true;m.video:snapshot();snapshots=snapshots+1 end
 end
 if seen[1]and seen[2]and not finish_at then finish_at=frames+500 end
 if #errors>0 or finish_at and frames>=finish_at or frames>=7000 then
  local passed=seeded and seen[1]and seen[2]and checks>0 and #errors==0 and resets==0 and nested==0 and max_nmi<1/60.606
  local f=assert(io.open('score-width-gameplay.json','w'))
  f:write(string.format('{"passed":%s,"frames":%d,"seeded":%s,"player1_commits":%d,"player2_commits":%d,"score_checks":%d,"snapshots":%d,"resets":%d,"nested_nmi":%d,"max_nmi_us":%.3f,"errors":[',tostring(passed),frames,tostring(seeded),commits[1],commits[2],checks,snapshots,resets,nested,max_nmi*1000000))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close();m:exit()
 end
end)
