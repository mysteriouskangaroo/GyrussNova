-- Isolated mapped-RAM fixtures executing the exact packaged Z80 routines.
-- No original ROM inputs, shipping injection, altered clocks or collision skips.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local baseline=os.getenv('GYRUSS_LIVES_BASELINE')=='1'
local frames,checks,cases=0,0,0;local phase='boot';local errors={};local gameovers=0
local function rb(a)return mem:read_u8(a)end
local function wb(a,v)mem:write_u8(a,v)end
local function check(v,s)checks=checks+1;if not v then error(phase..': '..s)end end
local taps={mem:install_read_tap(0x0989,0x0989,'lives-game-over',function()
 local pc=cpu.state.PC.value;if pc==0x0989 or pc==0x098a then gameovers=gameovers+1 end
end)}
local function clear()
 for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then wb(a,0)end end
 for a=0x9e00,0x9eaf do wb(a,0)end
 for a=0x9b30,0x9b67 do wb(a,0)end
 for a=0x9500,0x953f do wb(a,255)end
 wb(0x9669,1);wb(0x9000,255);wb(0x942b,3);wb(0x942c,7)
end
local function invoke(pc)
 wb(0xc180,0);wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=pc;coroutine.yield()
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,string.format('return PC%04X SP%04X from%04X',cpu.state.PC.value,cpu.state.SP.value,pc))
 cases=cases+1
end
local function award(n,p,dip,latch,match,active)
 clear();wb(0x9600,n);wb(0x9662,p);wb(0x9443,dip);wb(0x9604,baseline and (0xa0+latch) or 0);wb(0x9669,active)
 wb(0x9620,73);wb(0x9640,91)
 for i=0,9 do wb(0x9b30+i,0x12)end
 if baseline then
  wb(0x9b32+p*5,match and rb(dip==0 and 0x1654 or 0x4bf4)or 0)
 else
  local steps=({0,0x25,0x50,0x75})[dip+1]
  wb(0x9604,latch==1 and steps or 0)
  local score=match and (dip==0 and 0x99 or steps) or (latch==1 and steps or 0)
  wb(0x9b31+p*5,(score&15)<<4);wb(0x9b32+p*5,score>>4)
 end
 local scores={};for i=0,9 do scores[i]=rb(0x9b30+i)end
 invoke(0x1617)
 local expected=n
 if active~=0 and (baseline or dip~=0) and match and latch==0 then expected=baseline and(n+1)%256 or math.min(n+1,255)end
 check(rb(0x9600)==expected,'award count '..n..' player '..p..' DIP '..dip)
 if baseline then
  check(rb(0x9604)==0xa1,'baseline threshold latch')
 else
  local steps=({0,0x25,0x50,0x75})[dip+1]
  check(rb(0x9604)==((latch==1 or (active~=0 and match))and steps or 0),'player milestone')
 end
 check(rb(0x9620)==73 and rb(0x9640)==91,'award changed saved turns')
 for i=0,9 do check(rb(0x9b30+i)==scores[i],'award changed player score')end
 if not baseline and n==255 then
  check(rb(0x9432)==0 and rb(0x9543)==0,'saturated award queued redraw/sound')
 end
end
local function death(n,p,other)
 clear();wb(0x9600,n);wb(0x9662,p);wb(0x900f,3);wb(0x930e,1);wb(0x961e,8)
 local saved=p==0 and 0x9620 or 0x9640;local opposite=p==0 and 0x9640 or 0x9620
 wb(opposite,other);wb(opposite+30,5)
 for i=0,9 do wb(0x9b30+i,0x12)end
 local before=gameovers;invoke(0x0910)
 local expected=baseline and(n-1)%256 or math.max(n-1,0)
 check(rb(0x9600)==expected and rb(saved)==expected,'death/save count '..n..' player '..p)
 check(gameovers-before==(expected==0 and 1 or 0),'zero transition/game-over branch')
 check(rb(0x961d)==128 and rb(saved+29)==128,'death marker/save')
 check(rb(0x961e)==0 and rb(saved+30)==0 and rb(opposite+30)==5,'progressive bonus reset/player isolation')
 check(rb(opposite)==other,'other player lives changed')
 check(rb(0x900f)==0 and rb(0x930e)==0,'native power-up reset')
 if expected>0 then check(rb(0x9662)==(other>0 and 1-p or p),'turn selection')end
 for i=0,9 do check(rb(0x9b30+i)==0x12,'death changed score')end
end
local function display(n,active)
 clear();wb(0x9600,n);wb(0x9669,active)
 for a=0x8000,0x87ff do wb(a,0x55)end
 invoke(0x42ee)
 local glyphs={[0x877e]=0xf2,[0x877f]=0xf4,[0x879e]=0xee,[0x879f]=0xf3}
 local text=tostring(math.max(n-1,0));local positions={0x875f,0x873f,0x871f}
 for i=1,#text do local a=positions[i]
  glyphs[a]=text:sub(i,i)==' 'and 0x83 or rb(0x3362+tonumber(text:sub(i,i)))
 end
 local cleared={};for i=0,6 do cleared[0x879e-i*32]=true;cleared[0x879f-i*32]=true end
 local colors={[0x837e]=0,[0x837f]=0,[0x839e]=0,[0x839f]=0}
 if active~=0 then
  for a,_ in pairs(glyphs)do colors[a-0x400]=(a==0x875f or a==0x873f or a==0x871f)and 17 or 0x22 end
 end
 for a=0x8000,0x87ff do
  local expected=colors[a]or(active~=0 and glyphs[a])or(cleared[a]and 0)or 0x55
  check(rb(a)==expected,string.format('HUD %d active%d at%04X got%02X expected%02X',n,active,a,rb(a),expected))
 end
 if active~=0 and(n==4 or n==5 or n==255)then
  -- Clean the sentinel background only after checking every cell's bounds.
  for a=0x8400,0x87ff do if not glyphs[a]then wb(a,0x83);wb(a-0x400,0)end end
  coroutine.yield();m.video:snapshot()
 end
end
local co=coroutine.create(function()
 wb(0xc180,0);m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 if baseline then
  phase='reproduce-award-wrap';award(255,0,0,0,true,1)
  phase='reproduce-zero-underflow';death(0,0,0)
 else
  phase='queued-formation-turn-isolation'
  for p=0,1 do for _,total in ipairs({1,3})do
   clear()
   local saved=p==0 and 0x9620 or 0x9640
   local other=p==0 and 0x9640 or 0x9620
   wb(0x9662,p);wb(0x9600,total);wb(0x9609,27);wb(0x960b,3)
   for i=0,31 do wb(other+i,4+i)end
   for i=0,9 do wb(0x9b30+i,0x11+i)end
   -- A queued group can be unpublished when a player dies.
   for a=0x9b00,0x9b2f do wb(a,0x87)end
   wb(0x9b03,0);wb(0x9b0e,1);wb(0x9b2f,17)
   wb(0x9e9c,3)
   invoke(0x0910)
   check(rb(0x9e9c)==0,'formation pool survived death')
   for a=0x9b00,0x9b2f do check(rb(a)==0,'stale turn formation')end
   for i=0,9 do check(rb(0x9b30+i)==0x11+i,'turn changed score')end
   for i=0,31 do check(rb(other+i)==4+i,'other turn changed')end
   check(rb(saved)==total-1 and rb(saved+9)==27 and rb(saved+11)==3,'outgoing turn save')
   if total==1 then
    check(rb(0x9662)==p,'preserve player for game over')
    invoke(0x13e5)
   end
   check(rb(0x9662)==1-p,'switch to surviving player')
   invoke(0x1fd9)
   for i=0,31 do check(rb(0x9600+i)==4+i,'restore incoming turn')end
  end end
  phase='final-exit-and-restart'
  clear()
  for a=0x9600,0x965f do wb(a,0x47)end
  wb(0x9662,1);wb(0x9660,0x34);wb(0x9661,0x56)
  wb(0x9b30,0x11);wb(0x9b35,0x22);wb(0x9b40,0x33)
  invoke(0x0b45)
  for a=0x9600,0x965f do check(rb(a)==0,'final exit retained player state')end
  check(rb(0x9669)==0 and rb(0x9662)==0 and rb(0x9660)==0x34 and rb(0x9661)==0x56,'final exit bounds')
  check(rb(0x9b30)==0x11 and rb(0x9b35)==0x22 and rb(0x9b40)==0x33,'final scores retained')
  for _,players in ipairs({1,2})do
   for a=0x9b00,0x9b2f do wb(a,0x80)end
   for a=0x9600,0x965f do wb(a,0x27)end
   wb(0x9458,players-1);wb(0x9441,5);wb(0x9662,1);wb(0x9e30,0x80)
   wb(0x9010,71);wb(0x93af,83)
   invoke(0x5f4d)
   check(rb(0x9010)==0 and rb(0x93af)==0,'new game actor clear bounds')
   for a=0x9b00,0x9b39 do check(rb(a)==0,'new game retained preview or score')end
   check(rb(0x9b40)==0x33 and rb(0x9e30)==0,'leaderboard or stale tuning profile')
   check(rb(0x9662)==0 and rb(0x9620)==5 and rb(0x9640)==(players==2 and 5 or 0),string.format('new player lives %d %d %d, active %d DIP %d players %d',players,rb(0x9620),rb(0x9640),rb(0x9662),rb(0x9441),rb(0x9458)))
   for _,a in ipairs({0x9620,0x9640})do
    check(rb(a+9)==0 and rb(a+11)==0 and rb(a+13)==0,'new game stage and group')
   end
  end
  phase='awards-all-counts-players-DIPs-milestones'
  for n=0,255 do for p=0,1 do for dip=0,3 do for latch=0,1 do award(n,p,dip,latch,true,1)end end end end
  phase='nonmatching-and-inactive-awards'
  for _,n in ipairs({0,5,254,255})do for p=0,1 do for dip=0,3 do for latch=0,1 do
   award(n,p,dip,latch,false,1);award(n,p,dip,latch,true,0)
  end end end end
  phase='Mars-approach-preserves-all-counts-players'
  for n=0,255 do for p=0,1 do
   clear();wb(0x9600,n);wb(0x9662,p);wb(0x9620,73);wb(0x9640,91)
   invoke(0x4cca)
   check(rb(0x9600)==n,'Mars approach changed lives '..n..' player '..p)
   check(rb(0x9620)==73 and rb(0x9640)==91,'Mars approach changed saved lives')
  end end
  phase='death-all-counts-players-turns'
  for n=0,255 do for p=0,1 do for _,other in ipairs({0,4})do death(n,p,other)end end end
  phase='HUD-all-counts-and-bounds';for n=0,255 do display(n,1)end;display(0,0)
  phase='initials-clears-HUD';display(5,1);invoke(0x54fd)
  for i=0,17 do check(rb(0x879e-i*32)==0 and rb(0x879f-i*32)==0,'initials erases ship and count')end
  phase='drain255-lives';clear();wb(0x9600,255)
  for n=254,0,-1 do
   for a=0x9500,0x953f do wb(a,255)end;wb(0x9432,0);wb(0x9543,0)
   local before=gameovers;invoke(0x0910)
   check(rb(0x9600)==n and rb(0x9620)==n,'continuous life drain')
   check(gameovers-before==(n==0 and 1 or 0),'continuous last-life game-over')
  end
  phase='native-integrity-success-and-failure'
  local success=mem:install_read_tap(0x080b,0x080b,'lives-checksum-good-continuation',function()
   local pc=cpu.state.PC.value;if pc==0x080b or pc==0x080c then return 0xc9 end
  end)
  clear();invoke(0x06e2);success:remove()
  local failed,resets,flipped=0,0,false
  taps[#taps+1]=mem:install_read_tap(0x11e0,0x11e0,'lives-checksum-bad-read',function(a,d)
   local pc=cpu.state.PC.value
   if not flipped and(pc==0x06e8 or pc==0x06e9)then flipped=true;return d~1 end
  end)
  taps[#taps+1]=mem:install_read_tap(0x42fe,0x42fe,'lives-integrity-failure-target',function()
   local pc=cpu.state.PC.value;if pc==0x42fe or pc==0x42ff then failed=failed+1 end
  end)
  taps[#taps+1]=mem:install_read_tap(0x04ea,0x04ea,'lives-integrity-reset',function()
   local pc=cpu.state.PC.value;if pc==0x04ea or pc==0x04eb then resets=resets+1 end
  end)
  -- Test-only one-read corruption: the shipped checksum/conditional/RST execute.
  m.devices[':sub'].spaces.program:write_u8(0x2000,1);cpu.state.PC.value=0x06e2
  for i=1,180 do coroutine.yield()end
  check(flipped and failed==1 and resets==1,'native bad checksum must reset through42FE')
 end
 phase='done'
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1;if frames<700 then return end
 local ok,err=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(err)end
 if not ok or coroutine.status(co)=='dead'or frames>10000 then
  local f=assert(io.open('lives.json','w'));f:write(string.format('{"passed":%s,"baseline":%s,"phase":%q,"frames":%d,"cases":%d,"checks":%d,"gameovers":%d,"errors":[',tostring(ok and phase=='done'),tostring(baseline),phase,frames,cases,checks,gameovers))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close();m:exit()
 end
end)
