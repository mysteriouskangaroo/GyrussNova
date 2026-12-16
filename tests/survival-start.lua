-- Native input through preceding-wave ship travel and the next warp caption.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local dev=dofile(assert(os.getenv('GYRUSS_DEV_CONTROLS')))({keyboard=false})
local f=0;local taps={};local errors={};local requested=false;local preceding=false
local combat=nil;local cleaned=false;local centered=nil;local caption=nil;local level_start=nil
local first_attack=nil;local seeded=nil;local seed_state=nil;local seeds=0;local complete_art=false
local travel_frames=0;local travel_capture=false;local captured=false;local caption_capture=false;local snapshots=0
local function rb(a)return mem:read_u8(a)end
local function fail(s)if #errors<8 then errors[#errors+1]=s end end
local function snapshot()m.video:snapshot();snapshots=snapshots+1 end
local function tap(a,fn)taps[#taps+1]=mem:install_read_tap(a,a,'survival-start-'..a,function()
 local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end
end)end
-- Native3938 reuses empty parked views for code26 one-pixel warp stars.
-- The runner verifies this exact producer against canonical assembled code.
-- It never sets the actor alive; native parked enemy art does not use code26.
local native_stars=0
local function targets_hidden()
 for id=0,11 do
  local actor=0x90b0+id*16;local view=0x9860+id*4
  local code=rb(view+1);local color=rb(view+2)
  local blank=code==0 and color==0
  local star=code==0x26 and color>=4 and color<=7
  if star then native_stars=native_stars+1 end
  if rb(actor)~=0 or not(blank or star)then return false end
 end
 return true
end

tap(0x08b3,function()
 local stage=rb(0x9609)
 if requested and stage==5 then preceding=true end
 if stage==6 and not combat then combat=f end
end)
tap(0x0e3c,function()if rb(0x9609)==6 then cleaned=true end end)
-- Native0D97 calls1BE0 until A=0: this is the ship-travel completion event,
-- not the earlier stage-counter increment or state20 assignment.
tap(0x0d9d,function()
 if rb(0x9609)==6 and rb(0x942c)==21 and (cpu.state.AF.value>>8)==0 then
  centered=f
  if not targets_hidden()then fail('center enemies visible before ship-center transition finished')end
 end
end)
tap(0x0da2,function()
 if rb(0x9609)==6 then
  level_start=f
  if not centered or rb(0x9000)~=rb(0x066d) or rb(0x9001)~=(rb(0x9407)==0 and 0x40 or 0xc0)then fail('new-level setup preceded completed ship travel/reset')end
 end
end)
tap(0x38ae,function()
 if rb(0x9609)==6 then
  caption=f
  if not centered or rb(0x942c)~=5 then fail('caption preceded completed ship travel')end
 end
end)
tap(0x39f7,function()
 if rb(0x9669)==0 then return end
 seeds=seeds+1;seed_state=rb(0x942c)
 if not centered or not level_start then fail('survival seeded before ship-center transition finished')end
 if rb(0x9609)~=6 or seed_state~=21 or not cleaned or combat then fail('survival did not seed after ship reset')end
 if not seeded then seeded=f end
end)
tap(mem:read_u16(0x3a35)+9,function()
 if not seeded or rb(0x9609)~=6 then return end
 if rb(0x960d)~=0 or rb(0x913e)~=0 then fail('caption also allocated a cohort/attacker')end
 for id=0,11 do
  local actor=0x90b0+id*16;local view=0x9860+id*4
  if rb(actor)~=255 or rb(view+1)==0 or rb(view+2)==0 then fail('incomplete initial center artwork')end
 end
 complete_art=true
end)
tap(0x32ee,function()
 if seeded and not first_attack and rb(0x9609)==6 and cpu.state.HL.value==0x9010 then first_attack=f end
end)
local function report()
 local latency=first_attack and combat and first_attack-combat or -1
 local passed=not not(#errors==0 and preceding and travel_frames>0 and travel_capture and complete_art and captured and caption_capture and centered and caption and level_start and seeds==1 and combat and seeded>=centered and seeded==level_start and seeded<=caption and seeded<combat and latency>=0 and latency<=4)
 local out=assert(io.open('result.json','w'))
 out:write(string.format('{"passed":%s,"preceding_wave_observed":%s,"complete_initial_art":%s,"seed_frame":%d,"first_attack_frame":%d,"attack_latency_frames":%d,"seed_state":%d,"combat_frame":%d,"announcement_visible_frames":%d,"ship_center_frame":%d,"caption_frame":%d,"level_start_frame":%d,"travel_frames_without_enemies":%d,"seed_events":%d,"snapshots":%d,"native_transition_star_samples":%d,"errors":[',tostring(passed),tostring(preceding),tostring(complete_art),seeded or -1,first_attack or -1,latency,seed_state or -1,combat or -1,combat and seeded and combat-seeded or -1,centered or -1,caption or -1,level_start or -1,travel_frames,seeds,snapshots,native_stars))
 for i,s in ipairs(errors)do if i>1 then out:write(',')end;out:write(string.format('%q',s))end
 out:write(']}');out:close();m:exit()
end
m.ioport.ports[':DSW2'].fields['Lives'].user_value=0
m.ioport.ports[':DSW2'].fields['Difficulty'].user_value=0
emu.register_frame_done(function()
 assert(taps and dev.taps);f=f+1
 if requested and cleaned and rb(0x9609)==6 and not centered and (rb(0x942c)==20 or rb(0x942c)==21)then
  if not targets_hidden()then fail('center enemies visible during previous-wave ship travel')else travel_frames=travel_frames+1 end
  if travel_frames>=15 and not travel_capture then snapshot();travel_capture=true end
 end
 if complete_art and not captured and f>seeded+2 then snapshot();captured=not combat end
 if complete_art and not caption_capture and f>=seeded+30 and not combat then snapshot();caption_capture=true end
 local sys=m.ioport.ports[':SYSTEM'].fields;local p=m.ioport.ports[':P1'].fields
 if f==600 then sys['Coin 1']:set_value(1)elseif f==606 then sys['Coin 1']:set_value(0)
 elseif f==640 then sys['1 Player Start']:set_value(1)elseif f==646 then sys['1 Player Start']:set_value(0)end
 p['P1 Left']:set_value(f%160<80 and 1 or 0);p['P1 Right']:set_value(f%160>=80 and 1 or 0)
 p['P1 Button 1']:set_value(f%6<3 and 1 or 0)
 if not requested and rb(0x9669)~=0 and rb(0x9000)==255 and rb(0x942c)==7 then requested=dev.request(6)end
 if #errors>0 and (not seeded or f>seeded+3)or first_attack and f-first_attack>=60 or f>=24000 then report()end
end)
