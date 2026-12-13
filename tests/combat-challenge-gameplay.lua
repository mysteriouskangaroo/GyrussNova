-- Full real-input game with observers. "hit" moves one naturally launched
-- enemy shot onto the ship's collision orbit; "complete" removes enemy shots
-- at collision entry so all four native formations can finish. No ROM writes.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local mode=os.getenv("GYRUSS_CHALLENGE_MODE")or "observe"
local taps={}
local frames,shots,moved,groups,targets,results,hits,clears,paid=0,0,0,0,0,0,0,0,0
local seeded,completed=false,false
local start_frame,active_frame,result_frame=nil,nil,nil
local before=nil
local tracked={}
local probes={}
local errors={}
local intro_sounds,result_sounds={},{}
local clear_frame,music_frame=nil,nil
local instant_checked=false
local banner_frame=nil
local travel_updates=0
local planet_label=false
local caption_erased=false
local function bcd_score(a)
 local n=0;for i=2,0,-1 do local v=mem:read_u8(a+i);n=n*100+(v>>4)*10+(v&15)end;return n
end
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function bcd(v)return (v>>4)*10+(v&15)end
local function tap(a,name,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,name,function(_,_,_)
  local pc=cpu.state["PC"].value;if pc==a or pc==a+1 then fn()end
 end)
end
local function playing()return mem:read_u8(0x9669)~=0 end
tap(0x2bb3,"combat-shot-gates",function()
 if not playing()or mem:read_u8(0x91ae)==0 or #probes>=24 then return end
 local ix=cpu.state["IX"].value;local iy=cpu.state["IY"].value
 probes[#probes+1]=string.format("frame%d window%d cooldown%d slots%d cone%d radius%d min%d phase%d enemyangle%d player%d",frames,mem:read_u8(0x939e),mem:read_u8(0x90be),mem:read_u8(0x908e),mem:read_u8(0x92ae),mem:read_u8(iy),mem:read_u8(0x911e),mem:read_u8(ix+15),mem:read_u8(iy+3),mem:read_u8(0x9001))
end)
tap(0xb71,"combat-intro",function()if playing()and not start_frame then start_frame=frames end end)
tap(0xca0,"chance-banner-start",function()if playing()and not banner_frame then banner_frame=frames end end)
tap(0x1be0,"native-planet-travel",function()if playing()and start_frame and not banner_frame then travel_updates=travel_updates+1 end end)
tap(0x38,"native-planet-caption",function()
 if not playing()or not start_frame or active_frame then return end
 local de=cpu.state["DE"].value
 if de>=0x120 and de<=0x125 then planet_label=true end
 if de==0x320 then caption_erased=true end
end)
tap(0xc04,"combat-frame",function()if playing()and not active_frame then active_frame=frames end end)
tap(0x3530,"combat-entry-group",function()
 if not playing()or mem:read_u8(0x91ae)==0 or mem:read_u8(0x902e)~=0 or mem:read_u8(0x960d)>=4 then return end
 local stage,batch=mem:read_u8(0x960b),mem:read_u8(0x960d)
 local p=mem:read_u16(0x5152+2*((stage&31)*4+batch))
 groups=groups+1;targets=targets+mem:read_u8(p)
end)
taps[#taps+1]=mem:install_write_tap(0x9330,0x93a0,"combat-native-shot",function(a,d,_)
 local pc=cpu.state["PC"].value
 if not playing()or mem:read_u8(0x91ae)==0 or a%16~=0 or d~=255 or pc<0x2cfc or pc>0x2d04 then return end
 shots=shots+1
 local shadow=0x9918+(a-0x9330)/4
 tracked[a]={shadow=shadow,radius=mem:read_u8(shadow),sampled=false}
end)
tap(0x590e,"combat-hit-fixture",function()
 if not playing()or mem:read_u8(0x91ae)==0 then return end
 if mode=="complete"then
  for a=0x9330,0x93a0,16 do mem:write_u8(a,0);mem:write_u8(0x9918+(a-0x9330)/4,0)end
 elseif mode=="hit"and not seeded and moved>0 and mem:read_u8(0x9400)%2==1 then
  for a,t in pairs(tracked)do if mem:read_u8(a)==255 then
   mem:write_u8(t.shadow,40);mem:write_u8(t.shadow+3,mem:read_u8(0x9001))
   seeded=true;break
  end end
 end
end)
tap(0xbaf,"combat-hit-exit",function()if playing()then hits=hits+1 end end)
tap(0xc2a,"combat-results",function()
 if not playing()then return end
 results=results+1;result_frame=frames
 before={lives=mem:read_u8(0x9600),counter=mem:read_u8(0x900f),power=mem:read_u8(0x930e),earned=mem:read_u8(0x917e),score=bcd_score(mem:read_u8(0x9662)==0 and 0x9663 or 0x9666)}
 if mem:read_u8(0x9000)~=255 then fail("player not restored before results")end
end)
tap(0x38,"combat-immediate-score",function()
 if not before or not playing()then return end
 local caller=mem:read_u16(cpu.state["SP"].value)
 local de=cpu.state["DE"].value
 if caller<0xd11 or caller>=0xd42 or(de>>8)~=4 then return end
 local q=0x9500+mem:read_u8(0x9432)
 if mem:read_u8(q)<128 then fail("score queue overflow")end
 paid=paid+bcd_score(0x413d+3*(de&255))/100
end)
taps[#taps+1]=mem:install_write_tap(0xc100,0xc100,"chance-music-sequence",function(a,d,_)
 if not playing()then return end
 if start_frame and not active_frame then intro_sounds[#intro_sounds+1]=d end
 if before and not completed then
  result_sounds[#result_sounds+1]=d
  if d==0x2a then music_frame=frames end
  if d==0x13 or d==3 then fail("tally/player-shot sound interrupted score music")end
 end
end)
taps[#taps+1]=mem:install_write_tap(0x9609,0x9609,"combat-next-wave",function(a,d,_)
 if not before or not playing()or cpu.state["PC"].value~=0xdcb or(d-1)%4~=2 then return end
 clears=clears+1;completed=true;clear_frame=frames
 if mem:read_u8(0x9600)~=before.lives then fail("challenge charged a life")end
 if mem:read_u8(0x900f)~=before.counter or mem:read_u8(0x930e)~=before.power then fail("challenge reset per-life state")end
 for p=0x9330,0x93a0,16 do if mem:read_u8(p)~=0 then fail("enemy bullet survived challenge")end end
 local expected=before.earned>=0x40 and 100 or bcd(before.earned)
 if paid~=expected then fail("instant native award total")end
 if(bcd_score(mem:read_u8(0x9662)==0 and 0x9663 or 0x9666)-before.score)%1000000~=expected*100 then fail("actual committed bonus score")end
 if not music_frame or frames-result_frame<510 then fail("score music truncated")end
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if before and not instant_checked and frames-result_frame>=5 then
  local expected=before.earned>=0x40 and 10000 or bcd(before.earned)*100
  if(bcd_score(mem:read_u8(0x9662)==0 and 0x9663 or 0x9666)-before.score)%1000000~=expected then fail("score was not awarded immediately")end
  instant_checked=true
 end
 for a,t in pairs(tracked)do
  if not t.sampled and mem:read_u8(a)==255 and mem:read_u8(t.shadow)<t.radius then moved=moved+1;t.sampled=true end
 end
 if before and not completed and mem:read_u8(0x91ae)==0 then
  if mem:read_u8(0x9600)~=before.lives then fail("life debit in results")end
 end
 if frames%60==0 then
  local valid=#errors==0
  local intro_ok=false;for _,v in ipairs(intro_sounds)do if v==0x29 then intro_ok=true end end
  local satisfied=completed and shots>0 and moved>0 and results>0 and clears>0 and intro_ok and instant_checked and banner_frame and active_frame-banner_frame>=120 and travel_updates>150 and planet_label and caption_erased
  if mode=="hit"then satisfied=satisfied and seeded and hits>0 end
  if mode=="complete"then satisfied=satisfied and groups>=4 and targets==groups*10 and hits==0 end
  local f=assert(io.open("challenge-observer.json","w"))
  f:write(string.format('{"passed":%s,"valid":%s,"mode":"%s","shots":%d,"moving_shots":%d,"formations":%d,"targets":%d,"hit_exits":%d,"results":%d,"challenge_clears":%d,"hit_fixture_applied":%s,"earned_hits":%d,"native_paid_hits":%d,"intro_frames":%d,"active_frames":%d,"errors":[',tostring(valid and satisfied),tostring(valid),mode,shots,moved,groups,targets,hits,results,clears,tostring(seeded),before and bcd(before.earned)or -1,paid,(active_frame or 0)-(start_frame or 0),(result_frame or 0)-(active_frame or 0)))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(string.format('],\"result_frame\":%d,\"clear_frame\":%d,\"music_frame\":%d,\"result_music_frames\":%d,\"intro_sounds\":[%s],\"result_sounds\":[%s]}\n',result_frame or -1,clear_frame or -1,music_frame or -1,(clear_frame or 0)-(result_frame or 0),table.concat(intro_sounds,','),table.concat(result_sounds,',')));f:close()
  local t=assert(io.open("planet-travel-observer.json","w"))
  t:write(string.format('{"travel_updates":%d,"planet_label":%s,"caption_erased":%s,"banner_frames":%d,"travel_frames":%d}',travel_updates,tostring(planet_label),tostring(caption_erased),(active_frame or 0)-(banner_frame or 0),(banner_frame or 0)-(start_frame or 0)));t:close()
  local p=assert(io.open("shot-gates.txt","w"));p:write(table.concat(probes,"\n"));p:close()
 end
end)
dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))
