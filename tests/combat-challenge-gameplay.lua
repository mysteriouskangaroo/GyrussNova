-- Observer-only real-input bonus-stage regression; no RAM or ROM writes.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]

-- Support current five-byte scores and preserved source-built six-digit controls.
local wide_score=mem:read_u16(0x06c1)==0x9b30
local function score_addr(p)return wide_score and(0x9b30+p*5)or(0x9663+p*3)end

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
local music_end=nil
-- The music decoder clears the selector at its natural end (03A2).
-- A later main-CPU stop or another song must not count as completion.
local audio=machine.devices[":audiocpu"]
taps[#taps+1]=audio.spaces.program:install_write_tap(0x6004,0x6004,"results-music-end",function(_,d)
 if music_frame and not completed and d==0 and audio.state.PC.value==0x03a2 then music_end=frames end
end)
local pre_result_sounds,pre_result_pending={},{}
local prior_shot_drains,new_result_shots=0,0
local instant_checked=false
local result_cells=nil
local banner_frame=nil
local travel_updates=0
local opening_warps={}
local opening_planets={}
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
tap(0x38,"three-warp-opening-captions",function()
 if not playing()then return end
 local stage=mem:read_u8(0x9609)
 if stage>2 then return end
 local de=cpu.state["DE"].value
 if de>=0x12c and de<=0x12f then
  opening_warps[stage+1]=de-0x12c
  if de~=0x12c+stage then fail("opening warp count does not descend3/2/1")end
 elseif de>=0x126 and de<=0x12b then
  opening_planets[stage+1]=de
  if de~=0x126 then fail("opening warp destination is not Neptune")end
 end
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
 local stage,batch=(mem:read_u8(0x960b)+23)%24,mem:read_u8(0x960d)
 local p=mem:read_u16(0x5152+2*((stage&31)*4+batch))
 groups=groups+1;targets=targets+mem:read_u8(0x5300+mem:read_u8(p))
end)
taps[#taps+1]=mem:install_write_tap(0x9330,0x93a0,"combat-native-shot",function(a,d,_)
 local pc=cpu.state["PC"].value
 if not playing()or mem:read_u8(0x91ae)==0 or a%16~=0 or d~=255 or pc<0x2cfc or pc>0x2d04 then return end
 shots=shots+1
 local shadow=0x9918+(a-0x9330)/4
 tracked[a]={shadow=shadow,radius=mem:read_u8(shadow),sampled=false}
end)
tap(0xc2a,"combat-results",function()
 if not playing()then return end
 results=results+1;result_frame=frames
 -- Native5C22 drains one FIFO command per NMI. Capture the exact pending
 -- prefix before result code queues its music, rather than mistaking a prior
 -- active-frame gunshot for a new call during the score jingle.
 for i=1,mem:read_u8(0x9543)do
  local command=mem:read_u8(0x9543+i)
  pre_result_sounds[#pre_result_sounds+1]=command
  pre_result_pending[#pre_result_pending+1]=command
 end
 local tier=mem:read_u8(0x961e)>=128 and 3 or math.min(3,1+mem:read_u8(0x9609)//24)
 before={tier=tier,lives=mem:read_u8(0x9600),counter=mem:read_u8(0x900f),power=mem:read_u8(0x930e),earned=mem:read_u8(0x917e),score=bcd_score(score_addr(mem:read_u8(0x9662)))}
 if mem:read_u8(0x9000)~=255 then fail("player not restored before results")end
end)
tap(0x38,"combat-immediate-score",function()
 if not before or not playing()then return end
 local caller=mem:read_u16(cpu.state["SP"].value)
 local de=cpu.state["DE"].value
 if caller<0xd14 or caller>=0xd42 or(de>>8)~=4 then return end
 local q=0x9500+mem:read_u8(0x9432)
 if mem:read_u8(q)<128 then fail("score queue overflow")end
 paid=paid+bcd_score(0x413d+3*(de&255))/100
end)
taps[#taps+1]=mem:install_write_tap(0xc100,0xc100,"chance-music-sequence",function(a,d,_)
 if not playing()then return end
 if start_frame and not active_frame then intro_sounds[#intro_sounds+1]=d end
 if before and not completed then
  local pending_before=false
  if #pre_result_pending>0 then
   local expected=table.remove(pre_result_pending,1)
   if d~=expected then fail("pre-result sound FIFO changed")else pending_before=true end
  end
  result_sounds[#result_sounds+1]=d
  if d==0x2a then music_frame=frames end
  if d==0x13 then fail("tally sound during score results")end
  if d==3 then
   if not pending_before or music_frame then fail("player-shot sound interrupted score music")else prior_shot_drains=prior_shot_drains+1 end
  end
 end
end)
-- Observe the actual enqueue store (not FIFO compaction at5C35). Any new
-- gun/tally command produced by result code is a failure even before delivery.
taps[#taps+1]=mem:install_write_tap(0x9544,0x95ff,"result-new-sound-command",function(a,d,_)
 local pc=cpu.state["PC"].value
 if before and not completed and playing()and pc>=0x5c5d and pc<=0x5c67 and(d==3 or d==0x13)then
  new_result_shots=new_result_shots+1;fail("new gun/tally command enqueued during results")
 end
end)

taps[#taps+1]=mem:install_write_tap(0x9609,0x9609,"combat-next-wave",function(a,d,_)
 if not before or not playing()or cpu.state["PC"].value~=0xdcb or(d-1)%4~=3 then return end
 clears=clears+1;completed=true;clear_frame=frames
 if mem:read_u8(0x9600)~=before.lives then fail("challenge charged a life")end
 if mem:read_u8(0x900f)~=before.counter or mem:read_u8(0x930e)~=before.power then fail("challenge reset per-life state")end
 for p=0x9330,0x93a0,16 do if mem:read_u8(p)~=0 then fail("enemy bullet survived challenge")end end
 local expected=before.earned>=0x40 and 100*before.tier or bcd(before.earned)
 if paid~=expected then fail("instant native award total")end
 if(bcd_score(score_addr(mem:read_u8(0x9662)))-before.score)%1000000~=expected*100 then fail("actual committed bonus score")end
 if not music_frame or frames-result_frame~=255 then fail("incorrect double-speed results duration")end
 if not music_end or music_end-music_frame<230 or music_end-music_frame>237 then fail("results tune did not finish at double speed")end
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if before and not instant_checked and frames-result_frame>=5 then
  local expected=before.earned>=0x40 and 10000*before.tier or bcd(before.earned)*100
  if(bcd_score(score_addr(mem:read_u8(0x9662)))-before.score)%1000000~=expected then fail("score was not awarded immediately")end
  instant_checked=true
  result_cells={}
  for _,a in ipairs({0x8652,0x8632,0x85b2,0x8592})do result_cells[a]=mem:read_u8(a)end
  if before.earned<0x40 then
   if result_cells[0x8652]~=mem:read_u8(0x3362+(before.earned>>4))or result_cells[0x8632]~=mem:read_u8(0x3362+(before.earned&15))then fail("static earned-count display")end
  end
 end
 for a,t in pairs(tracked)do
  if not t.sampled and mem:read_u8(a)==255 and mem:read_u8(t.shadow)<t.radius then moved=moved+1;t.sampled=true end
 end
 if active_frame and not before then
  for a=0x9330,0x93a0,16 do if mem:read_u8(a)~=0 then fail("enemy shot in bonus stage")end end
 end
 if before and not completed and mem:read_u8(0x91ae)==0 then
  if mem:read_u8(0x9600)~=before.lives then fail("life debit in results")end
  if result_cells then for a,v in pairs(result_cells)do if mem:read_u8(a)~=v then fail("result countdown/display changed")end end end
 end
 if frames%60==0 then
  local valid=#errors==0
  local intro_ok=false;for _,v in ipairs(intro_sounds)do if v==0x29 then intro_ok=true end end
  local satisfied=completed and opening_warps[1]==0 and opening_warps[2]==1 and opening_warps[3]==2 and opening_planets[1]==0x126 and opening_planets[2]==0x126 and opening_planets[3]==0x126 and shots==0 and groups==4 and targets==40 and before and bcd(before.earned)>0 and results>0 and clears>0 and intro_ok and instant_checked and banner_frame and active_frame-banner_frame>=120 and travel_updates>150 and planet_label and caption_erased
  local f=assert(io.open("challenge-observer.json","w"))
  f:write(string.format('{"passed":%s,"valid":%s,"mode":"%s","shots":%d,"moving_shots":%d,"formations":%d,"targets":%d,"hit_exits":%d,"results":%d,"challenge_clears":%d,"hit_fixture_applied":%s,"earned_hits":%d,"native_paid_hits":%d,"intro_frames":%d,"active_frames":%d,"errors":[',tostring(valid and satisfied),tostring(valid),mode,shots,moved,groups,targets,hits,results,clears,tostring(seeded),before and bcd(before.earned)or -1,paid,(active_frame or 0)-(start_frame or 0),(result_frame or 0)-(active_frame or 0)))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(string.format('],\"opening_warp_texts\":[%s],\"opening_planet_texts\":[%s],\"result_frame\":%d,\"clear_frame\":%d,\"music_frame\":%d,\"music_end\":%d,\"result_music_frames\":%d,\"intro_sounds\":[%s],\"result_sounds\":[%s]}\n',table.concat(opening_warps,','),table.concat(opening_planets,','),result_frame or -1,clear_frame or -1,music_frame or -1,music_end or -1,(clear_frame or 0)-(result_frame or 0),table.concat(intro_sounds,','),table.concat(result_sounds,',')));f:close()
  local q=assert(io.open("result-sound-queue.json","w"))
  q:write(string.format('{"pre_result_commands":[%s],"prior_shot_drains":%d,"new_results_gun_or_tally_commands":%d}',table.concat(pre_result_sounds,','),prior_shot_drains,new_result_shots));q:close()
  local t=assert(io.open("planet-travel-observer.json","w"))
  t:write(string.format('{"travel_updates":%d,"planet_label":%s,"caption_erased":%s,"banner_frames":%d,"travel_frames":%d}',travel_updates,tostring(planet_label),tostring(caption_erased),(active_frame or 0)-(banner_frame or 0),(banner_frame or 0)-(start_frame or 0)));t:close()
  local p=assert(io.open("shot-gates.txt","w"));p:write(table.concat(probes,"\n"));p:close()
 end
end)
dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))
