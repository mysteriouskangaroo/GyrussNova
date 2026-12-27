-- Real coin/start controls and natural deaths. Seed later boards in the
-- saved turn before restoration, so the game itself loads their policy.
-- Do not write the policy byte, the selector or the released route.
local m=manager.machine
local cpu=m.devices[':maincpu']
local mem=cpu.spaces.program
local sys=m.ioport.ports[':SYSTEM'].fields
local taps,errors={},{}
local frames,games,deaths,exits,openings=0,0,0,0,0
local restart,preview=nil,nil
local players=tonumber(os.getenv('TURN_PLAYERS'))
local boards={tonumber(os.getenv('TURN_P1')),tonumber(os.getenv('TURN_P2'))}
local policy=assert(os.getenv('TURN_RANDOM'))
local launches={}
local function rb(a)return mem:read_u8(a)end
local function wb(a,v)mem:write_u8(a,v)end
local function check(ok,msg)if not ok then errors[#errors+1]=msg end end
local function tap(a,name,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,name,function()
  local pc=cpu.state.PC.value
  if pc==a or pc==a+1 then fn()end
 end)
end
local function seed_queue()
 wb(0x9b02,128);wb(0x9b0e,2);wb(0x9b2f,17)
 mem:write_u16(0x9b0c,0x5212)
end
tap(0x04ea,'unexpected-reboot',function()check(games==0,'reboot')end)
tap(0x5f4d,'game-start',function()
 if rb(0x9669)==0 then return end
 games=games+1
 if games==2 and players==2 then seed_queue()end
end)
tap(0x5f7f,'check-new-game',function()
 if games==0 or rb(0x9669)==0 then return end
 check(rb(0x9662)==0,'new game selected P2')
 for a=0x9b00,0x9b39 do check(rb(a)==0,'stale preview or score')end
 for a=0x9600,0x965f do check(rb(a)==0,'stale player on start')end
end)
local seeded=false
tap(0x1fd9,'first-restore',function()
 if games~=1 or seeded then return end
 seeded=true
 for i=1,players do
  local board=boards[i]
  if board~=0 then
   local save=0x9600+i*32
   wb(save+9,board);wb(save+10,5+board%24);wb(save+11,board%24)
  end
 end
end)
local function first_group()
 return games>0 and rb(0x9669)~=0 and rb(0x960d)==1 and openings<players+1
end
tap(0x9719,'opening-preview',function()
 if not first_group() then return end
 local p=rb(0x9662)
 local stage=games==2 and 0 or boards[p+1]
 local loop=stage//24+1
 check(rb(0x9609)==stage and rb(0x960b)==stage%24,'old stage')
 preview={random=policy:sub(loop,loop)=='1',stage=stage,player=p,rolled=false,
          observed=(rb(0x9ead)&128)~=0,valid=rb(0x9e30)~=0 and rb(0x9e31)==stage}
end)
tap(0x9740,'random-catalog-picked',function()
 if preview then preview.rolled=true end
end)
-- At 976A, HL points to the count byte of the actual group. Checking only
-- the policy at release misses stale choices already queued in state 5.
tap(0x976a,'observe-opening',function()
 if not first_group() then return end
 if not preview then check(false,'missing preview');return end
 local p=rb(0x9662)
 local catalog=rb(0x9b2f)
 local route=cpu.state.HL.value
 check(openings==(games==2 and players or p) and p==preview.player,'opening order')
 check(rb(0x9600)>1,'inherited lives')
 launches[#launches+1]=string.format('{"game":%d,"player":%d,"board":%d,"random":%s,"catalog":%d,"route":"%04X"}',
  games,p+1,preview.stage,tostring(preview.rolled),catalog,route)
 check(preview.observed==preview.random and preview.rolled==preview.random,'wrong random policy at preview')
 check(preview.valid,'stale cached board at preview')
 check(mem:read_u16(0x9b0c)==route+1,'preview and release disagree')
 if not preview.random then
  local group=preview.stage%24 & 0xfc
  local row=(group-1)%24
  check(catalog==group,'wrong first catalog')
  local descriptor=mem:read_u16(0x5152+8*row)
  check(route==0x97d0 and rb(route)==rb(0x5300+rb(descriptor)) and
        rb(route+1)==rb(descriptor+2) and rb(route+2)==rb(descriptor+3),'wrong first route')
 end
 openings=openings+1
 preview=nil
end)
tap(0x0910,'last-ship-seed',function()
 if games~=1 or rb(0x9669)==0 then return end
 check(rb(0x9662)==deaths,'turn order')
 deaths=deaths+1
 wb(0x9600,1)
 if players==2 then seed_queue()end
end)
tap(0x0b50,'final-exit',function()
 if games~=1 or deaths~=players then return end
 exits=exits+1
 for a=0x9600,0x965f do check(rb(a)==0,'save survived exit')end
 check(rb(0x9662)==0 and rb(0x9669)==0,'active player survived exit')
 restart=frames+150
end)
local function pulse(name,start)
 if frames==start then sys[name]:set_value(1)
 elseif frames==start+6 then sys[name]:set_value(0)end
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 pulse('Coin 1',600)
 if players==2 then pulse('Coin 1',635)end
 pulse(players==2 and '2 Players Start' or '1 Player Start',680)
 if restart then pulse('Coin 1',restart);pulse('1 Player Start',restart+50)end
 if frames>=14000 or openings==players+1 then
  local passed=#errors==0 and games==2 and deaths==players and exits==1 and openings==players+1
  local file=assert(io.open('restart.json','w'))
  file:write(string.format('{"passed":%s,"frames":%d,"games":%d,"deaths":%d,"exits":%d,"openings":%d,"launches":[%s],"error":%q}',tostring(passed),frames,games,deaths,exits,openings,table.concat(launches,','),errors[1]or''))
  file:close();m:exit()
 end
end)
