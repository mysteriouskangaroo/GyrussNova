-- Inventory evidence only. Pool reads/taps never alter gameplay memory.
-- Optional stage selection uses the existing, explicitly declared DEV control.
local m=manager.machine
local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local expanded=mem:read_u16(0x08c6)==0x9a00
local extra_slots=expanded and mem:read_u8(mem:read_u16(0x2354)==0x21dd and 0x235d or 0x235a)or 0
local bullet_slots=expanded and mem:read_u8(0x21a5)or 8
local frame=0;local taps={};local seen={};local rows={}
local maximum={primary=0,parked=0,enemy_bullets=0,player_volleys=0,player_projectiles=0}
maximum.extra_movers=0
local hazard_frames={radial=0,endpoint_wave=0,pickup=0}
local launches={radial=0,endpoint_wave=0}
local nmi=nil;local slowest=nil;local overruns=0
local section=nil;local sections={};local slow_sections={}
local trace=nil;local tracefile=nil
local min_stack=0xa000;local code_writes=0;local boot_complete=false
local star_quotas={0,0,0,0,0}
local preparations={};local prep_start=nil;local prep_cache=nil
if expanded then
 taps[#taps+1]=mem:install_write_tap(0x9e00,0x9fff,'capacity-real-stack-ownership',function(a)
  local sp=cpu.state.SP.value
  if a>=sp-2 and a<=sp+1 then min_stack=math.min(min_stack,a)end
 end)
 taps[#taps+1]=mem:install_write_tap(0x9eb0,0x9f17,'capacity-star-code-ownership',function()
  local pc=cpu.state.PC.value
  if boot_complete and not(pc>=0x2370 and pc<0x23b0)then code_writes=code_writes+1 end
 end)
 taps[#taps+1]=mem:install_write_tap(0x9f1a,0x9f9d,'density-table-ownership',function()
  local pc=cpu.state.PC.value
  if boot_complete and not(pc>=0x9be6 and pc<0x9c00)then code_writes=code_writes+1 end
 end)
 taps[#taps+1]=mem:install_write_tap(0xa600,0xa6ff,'progression-shared-main-ownership',function()
  if boot_complete then code_writes=code_writes+1 end
 end)
 taps[#taps+1]=m.devices[':sub'].spaces.program:install_write_tap(0x6600,0x66ff,'progression-shared-sub-ownership',function()
  if boot_complete then code_writes=code_writes+1 end
 end)
 for _,range in ipairs({{0x9680,0x9719},{0xa720,0xa7ef}})do
  taps[#taps+1]=mem:install_write_tap(range[1],range[2],'encounter-main-code-'..range[1],function()
   local pc=cpu.state.PC.value
   if boot_complete and not(pc>=0xa720 and pc<0xa734)then code_writes=code_writes+1 end
  end)
 end
 taps[#taps+1]=m.devices[':sub'].spaces.program:install_write_tap(0x6720,0x67ef,'encounter-shared-sub-code',function()
  local pc=m.devices[':sub'].state.PC.value
  if boot_complete and not(pc>=0xf747 and pc<0xf790)then code_writes=code_writes+1 end
 end)
end
local function tap(a,name,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,name,function()
  local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end
 end)
end
-- Observer-only video-frame lead times for the actual scheduled cohort.
local warning_audit={published=0,released=0,arrivals=0,renders=0,early=0,missing=0,
 min_release=100000,max_release=0,min_arrival=100000,max_arrival=0,min_render=100000,max_render=0,examples={}}
local warning_episode=nil
local last_appearance,last_clear=nil,nil
warning_audit.short_previews=0
warning_audit.appearance_delays={count=0,min=100000,max=0,violations=0}
warning_audit.clear_delays={count=0,min=100000,max=0}
local function warning_live()return mem:read_u8(0x9669)~=0 and mem:read_u8(0x942b)==3 and mem:read_u8(0x9000)==255 end
tap(0x1ee5,'warning-current-final-appearance',function()
 if not warning_live()then return end
 if mem:read_u8(0x9e98)==1 then last_appearance={frame=frame,board=mem:read_u8(0x9609)+1,batch=mem:read_u8(0x960d)}end
end)
tap(0x48f,'warning-trigger-reset-on-death',function()
 if mem:read_u8(0x9000)~=255 then last_appearance=nil;last_clear=nil end
end)
tap(0x55fe,'warning-current-clear-bonus',function()
 if mem:read_u8(0x9669)~=0 and mem:read_u8(0x9000)==255 then last_clear={frame=frame,board=mem:read_u8(0x9609)+1,batch=mem:read_u8(0x960d)}end
end)
local function warning_span(kind,lead)
 warning_audit['min_'..kind]=math.min(warning_audit['min_'..kind],lead)
 warning_audit['max_'..kind]=math.max(warning_audit['max_'..kind],lead)
end
tap(0x4abb,'warning-real-publication',function()
 if not warning_live()or mem:read_u8(0x9b02)~=128 or mem:read_u8(0x9b03)==0 then return end
 warning_audit.published=warning_audit.published+1
 warning_episode={frame=frame,board=mem:read_u8(0x9609)+1,batch=mem:read_u8(0x960d)}
 local trigger=last_appearance
 local cleared=last_clear and last_clear.batch==warning_episode.batch and last_clear.board==warning_episode.board and (not trigger or last_clear.frame>=trigger.frame)
 if cleared then trigger=last_clear end
 if trigger and trigger.batch==warning_episode.batch and trigger.board==warning_episode.board then
  local metric=cleared and warning_audit.clear_delays or warning_audit.appearance_delays
  local delay=frame-trigger.frame;metric.count=metric.count+1;metric.min=math.min(metric.min,delay);metric.max=math.max(metric.max,delay)
  if not cleared and (delay<60 or delay>61)then metric.violations=metric.violations+1 end
  warning_episode.trigger=cleared and 'clear_bonus' or 'last_appearance';warning_episode.trigger_delay=delay
 end
end)
tap(0x3581,'warning-real-cohort-release',function()
 local base=mem:read_u8(0x961f)==1 and 0x9030 or 0x9010
 if not warning_live()or mem:read_u8(0x9478)~=0 or cpu.state.IX.value~=base then return end
 warning_audit.released=warning_audit.released+1
 if not warning_episode or warning_episode.board~=mem:read_u8(0x9609)+1 or mem:read_u8(0x9b03)==0 then warning_audit.missing=warning_audit.missing+1;return end
 local lead=frame-warning_episode.frame;warning_episode.released=true
 warning_span('release',lead);if lead<120 then warning_audit.short_previews=warning_audit.short_previews+1 end
end)
tap(0x26cc,'warning-first-actual-appearance',function()
 if not warning_live()or not warning_episode or not warning_episode.released or warning_episode.arrived then return end
 warning_episode.arrived=true;warning_audit.arrivals=warning_audit.arrivals+1
 warning_span('arrival',frame-warning_episode.frame)
end)
local function visible_route_render()
 if not warning_live()or not warning_episode or not warning_episode.arrived or warning_episode.rendered then return end
 local actor=cpu.state.IX.value;if actor<0x9010 or actor>0x90a0 or mem:read_u8(actor+10)~=1 then return end
 local view=cpu.state.IY.value;local sub=m.devices[':sub'].spaces.program
 local radius=sub:read_u8(0xe000+mem:read_u8(view));local angle=mem:read_u8(view+3)
 local function axis(base)
  local p=base+angle*2;local n=math.floor(radius*sub:read_u8(p+1)/256)
  if sub:read_u8(p)>=128 then if n>128 then return nil end;return -n end
  if n>=128 then return nil end;return n
 end
 local x,y=axis(0xe400),axis(0xe600);if not x or not y then return end
 local raw_y=(120+x)%256;if raw_y<2 or raw_y>240 then return end
 warning_episode.rendered=true;warning_audit.renders=warning_audit.renders+1
 local lead=frame-warning_episode.frame;warning_span('render',lead)
 if #warning_audit.examples<32 then warning_audit.examples[#warning_audit.examples+1]=string.format('{"board":%d,"batch":%d,"lead_frames":%d,"asteroid":%s,"beam":%s}',warning_episode.board,warning_episode.batch,lead,tostring(mem:read_u8(0x915e)~=0),tostring(mem:read_u8(0x92be)~=0))end
end
tap(0x26e9,'warning-first-visible-regular-render',visible_route_render)
tap(0x3171,'warning-first-visible-chance-render',visible_route_render)
-- Read-only before/after samples around the chance frame's star call. Native
-- 3831 advances both eight ordinary positions and stars in dead parked views.
local bonus_stars={frames=0,native_calls=0,adaptive_calls=0,moved=0,frozen=0,repeated_radii=0,hidden=0,parked_live=0,parked_visible=0,max_visible=0,boards={}}
local popup_bounds={samples=0,violations=0}
local score_codes={[0x2a]=true,[0x2b]=true,[0x2c]=true,[0x2d]=true,[0x2e]=true,[0x2f]=true,[0x56]=true,[0x57]=true,[0x81]=true,[0x95]=true}
for _,a in ipairs({0xf334,0xfa58})do
 local subcpu=m.devices[':sub'];local sub=subcpu.spaces.program
 taps[#taps+1]=sub:install_read_tap(a,a,'score-popup-bounds-'..a,function()
  local pc=subcpu.state.PC.value;if pc~=a and pc~=a+1 then return end
  local u=subcpu.state.U.value;local attr=sub:read_u8(u+2)
  if not score_codes[sub:read_u8(u+1)]or(attr~=0x48 and attr~=0x88)then return end
  popup_bounds.samples=popup_bounds.samples+1
  local x=sub:read_u8(u+3)-17;local y=sub:read_u8(u)
  if x<3 or x+15>218 or y<24 or y+7>231 then popup_bounds.violations=popup_bounds.violations+1 end
 end)
end
local bonus_before=nil
tap(0x0c04,'bonus-star-before',function()
 bonus_before={}
 for i=0,7 do local a=0x9938+i*4;bonus_before[a]={radius=mem:read_u8(a),angle=mem:read_u8(a+3)}end
 for i=0,35 do
  if mem:read_u8(0x90b0+i*16)==0 then
   local a=0x9860+i*4;bonus_before[a]={radius=mem:read_u8(a),angle=mem:read_u8(a+3)}
  else
   bonus_stars.parked_live=bonus_stars.parked_live+1
  end
 end
end)
tap(0x3831,'bonus-native-star-call',function()
 if bonus_before then bonus_stars.native_calls=bonus_stars.native_calls+1 end
end)
tap(0x9eb7,'bonus-adaptive-star-call',function()
 if bonus_before then bonus_stars.adaptive_calls=bonus_stars.adaptive_calls+1 end
end)
tap(0x0c07,'bonus-star-after',function()
 if not bonus_before then return end
 bonus_stars.frames=bonus_stars.frames+1
 bonus_stars.boards[mem:read_u8(0x9609)+1]=true
 local visible=0
 for i=0,7 do if mem:read_u8(0x9938+i*4)~=0 then visible=visible+1 end end
 bonus_stars.max_visible=math.max(bonus_stars.max_visible,visible)
 for i=0,35 do if mem:read_u8(0x9860+i*4)~=0 then bonus_stars.parked_visible=bonus_stars.parked_visible+1 end end
 for a,previous in pairs(bonus_before)do
  local radius=previous.radius
  local after=mem:read_u8(a)
  if radius~=0 and after~=0 then
   if after==radius then bonus_stars.repeated_radii=bonus_stars.repeated_radii+1 end
   local key=after==radius and mem:read_u8(a+3)==previous.angle and 'frozen'or 'moved'
   bonus_stars[key]=bonus_stars[key]+1
  elseif radius~=0 and after==0 then bonus_stars.hidden=bonus_stars.hidden+1
  end
 end
 bonus_before=nil
end)
local entry_caps=os.getenv('GYRUSS_ENTRY_CAP_CONFIG')and dofile(os.getenv('GYRUSS_ENTRY_CAP_CONFIG'))or nil
local center_owners={};local entry_releases=0;local entry_violations=0;local entry_peaks={0,0,0};local entry_release_counts={0,0,0}
-- Observe actual successful parked-to-moving transfers, not route-state guesses.
-- Normal parked/cleanup paths clear the routed record before it can be reused.
if entry_caps then
 for _,bounds in ipairs({{0x9010,0x90a0},{0x9e00,0x9e20}})do
  taps[#taps+1]=mem:install_write_tap(bounds[1],bounds[2],'center-owner-retirement-'..bounds[1],function(a,d)
   if a%16==0 and d==0 then center_owners[a]=nil end
  end)
 end
 tap(0x32ee,'successful-center-transfer',function()
  local dest=cpu.state.HL.value
  local n=0;for a in pairs(center_owners)do if mem:read_u8(a)~=0 then n=n+1 else center_owners[a]=nil end end
  if not center_owners[dest]then n=n+1 end
  center_owners[dest]=true
  if mem:read_u8(0x9601)~=0 and mem:read_u8(0x91ae)==0 then
   local board=mem:read_u8(0x9609);local phase=board%4
   if phase<3 then
    entry_releases=entry_releases+1;entry_release_counts[phase+1]=entry_release_counts[phase+1]+1
    entry_peaks[phase+1]=math.max(entry_peaks[phase+1],n)
    local limit=entry_caps[math.floor(board/24)+1][phase+1]
    if n>limit then entry_violations=entry_violations+1 end
   end
  end
 end)
end
local death_cleanup={seeds=0,clears=0,stale_bullet_pictures=0,stale_ready_pictures=0,native_particle_residue=0,ready_checks=0,examples={}}
local death_pending=false;local ready_pending=false
local function picture_count(first,n,stride)
 local total=0;for i=0,n-1 do if mem:read_u8(first+i*stride)~=0 then total=total+1 end end;return total
end
tap(0x1aec,'expanded-death-seed',function()death_pending=true;death_cleanup.seeds=death_cleanup.seeds+1 end)
tap(0x1b85,'expanded-death-clear-complete',function()
 if not death_pending then return end
 death_pending=false;ready_pending=true;death_cleanup.clears=death_cleanup.clears+1
 local shots=picture_count(0x9e50,10,4)
 death_cleanup.stale_bullet_pictures=death_cleanup.stale_bullet_pictures+shots
 death_cleanup.native_particle_residue=death_cleanup.native_particle_residue+picture_count(0x9900,14,4)
 if #death_cleanup.examples<8 then
  death_cleanup.examples[#death_cleanup.examples+1]=string.format('{"frame":%d,"board":%d,"stale_bullets":%d}',frame,mem:read_u8(0x9609)+1,shots)
 end
end)
tap(0x08ad,'expanded-death-ready-resume',function()
 if not ready_pending then return end
 ready_pending=false;death_cleanup.ready_checks=death_cleanup.ready_checks+1
 death_cleanup.stale_ready_pictures=death_cleanup.stale_ready_pictures+picture_count(0x9e50,10,4)+picture_count(0x9e80,3,8)
end)
tap(0x41a6,'progression-preparation-start',function()
 prep_start=emu.time();prep_cache=mem:read_u8(0x9f18)
end)
local function preparation_end()
 if prep_start then
  preparations[#preparations+1]=string.format('{"frame":%d,"board":%d,"cache_before":%d,"profile":%d,"us":%.3f}',frame,mem:read_u8(0x9609)+1,prep_cache,mem:read_u8(0x9b2d),(emu.time()-prep_start)*1000000)
  prep_start=nil
 end
end
tap(0x41a9,'progression-preparation-end',preparation_end)
tap(0x41da,'progression-early-preparation-end',preparation_end)
tap(0x4541,"inventory-radial-spawn",function()launches.radial=launches.radial+1 end)
tap(0x48b0,"inventory-wave-spawn",function()launches.endpoint_wave=launches.endpoint_wave+1 end)
tap(0x0103,"inventory-nmi-entry",function()
 boot_complete=true
 sections={};section={name="prologue",start=emu.time()}
 nmi={start=emu.time(),frame=frame,board=mem:read_u8(0x9609)+1,
  state=mem:read_u8(0x942c),ship=mem:read_u8(0x9000),radial=mem:read_u8(0x915e),
  endpoint_wave=mem:read_u8(0x92be),pending=mem:read_u8(0x9601)}
end)
for _,p in ipairs({{0x08b3,"stage_work"},{0x08b6,"misc"},{0x08b9,"collision"},
 {0x08bc,"timers"},{0x04d9,"ship"},{0x04dc,"player_shots"},{0x0244,"sprite_copy"},{0x08c5,"allocator"},
 {0x08c8,"enemy_bullets"},{0x08cb,"actors"},{0x08ce,"asteroid"},{0x08d1,"wave"},
 {0x08d4,"misc2"},{0x08d7,"pickup"},{0x08da,"epilogue"}})do
 local address,name=p[1],p[2]
 tap(address,"inventory-section-"..name,function()
  if not nmi then return end
  local now=emu.time()
  if section then sections[section.name]=(sections[section.name]or 0)+(now-section.start)*1000000 end
  section={name=name,start=now}
 end)
end
tap(0x01a8,"inventory-nmi-return",function()
 if not nmi then return end
 local us=(emu.time()-nmi.start)*1000000
 if us>1000000/60.606 then overruns=overruns+1 end
 if not slowest or us>slowest.us then
  nmi.start=nil;nmi.us=us;slowest=nmi
  if section then sections[section.name]=(sections[section.name]or 0)+(emu.time()-section.start)*1000000 end
  slow_sections=sections
 end
 nmi=nil
end)
local dev=nil
if os.getenv("GYRUSS_INVENTORY_STAGE")then
 dev=dofile(assert(os.getenv("GYRUSS_DEV_CONTROLS")))({keyboard=false,
  start_stage=tonumber(os.getenv("GYRUSS_INVENTORY_STAGE"))})
end
local function count(first,last)
 local n=0;for a=first,last,16 do if mem:read_u8(a)~=0 then n=n+1 end end;return n
end
local function bytes(a,n)
 local t={};for i=0,n-1 do t[#t+1]=string.format('%02X',mem:read_u8(a+i))end
 return table.concat(t)
end
local function save(kind)
 if seen[kind]then return end
 seen[kind]=true
 local values={}
 for _,a in ipairs({0x9611,0x9615,0x9619})do
  local actor=mem:read_u16(a);local view=mem:read_u16(a+2)
  values[#values+1]=string.format('{"actor":"%04X","view":"%04X","state":"%s","output":"%s"}',
   actor,view,bytes(actor,16),bytes(view,4))
 end
 rows[#rows+1]=string.format('{"kind":"%s","frame":%d,"board":%d,"snapshot":%d,"radial_state":"%s","radial_output":"%s","wave_pointers":[%s]}',
  kind,frame,mem:read_u8(0x9609)+1,#rows,bytes(0x9e20,16),bytes(0x9e90,8),table.concat(values,","))
 m.video:snapshot()
end
emu.register_frame_done(function()
 assert(taps);assert(not dev or dev.taps)
 frame=frame+1
 if expanded and mem:read_u8(0x9000)==255 and(mem:read_u8(0x942c)==7 or mem:read_u8(0x942c)==17)then
  local q=mem:read_u8(0x9eac)
  if q<=4 then star_quotas[q+1]=star_quotas[q+1]+1 end
 end
 if os.getenv("GYRUSS_INVENTORY_TRACE")=="1"then
  if frame==8719 then
   tracefile=assert(io.open("slow-frame.csv","w"));tracefile:write("frame,time,pc,sp,address,data\n")
   trace=mem:install_read_tap(0,0x5fff,"inventory-slow-frame",function(a,d)
    local pc=cpu.state.PC.value
    if pc==a or pc==a+1 then tracefile:write(string.format('%d,%.12f,%04X,%04X,%04X,%02X\n',frame,emu.time(),pc,cpu.state.SP.value,a,d))end
   end)
  elseif frame==8722 then trace:remove();trace=nil;tracefile:close();tracefile=nil end
 end
 if mem:read_u8(0x9669)==0 or mem:read_u8(0x942b)~=3 then return end
 local extras=expanded and count(0x9e00,0x9e00+(extra_slots-1)*16)or 0
 local current={primary=count(0x9010,0x90a0)+extras,extra_movers=extras,parked=count(0x90b0,0x92e0),
  enemy_bullets=0,player_volleys=0,player_projectiles=0}
 -- Live projectile states only; nonzero effect/transition states are distinct.
 for a=0x9330,(0x9330+(bullet_slots-1)*16),16 do if mem:read_u8(a)==255 then current.enemy_bullets=current.enemy_bullets+1 end end
 for i=0,2 do
  local state=mem:read_u8(0x9300+i*16);local view=0x9900+i*8
  if state==255 or state==254 then
   current.player_volleys=current.player_volleys+1
   if mem:read_u8(view)~=0 then current.player_projectiles=current.player_projectiles+1 end
   if state==254 and mem:read_u8(view+4)~=0 then current.player_projectiles=current.player_projectiles+1 end
  end
 end
 for k,v in pairs(current)do maximum[k]=math.max(maximum[k],v)end
 if mem:read_u8(0x915e)~=0 then
  hazard_frames.radial=hazard_frames.radial+1
  if mem:read_u8(0x9e90)>=45 and mem:read_u8(0x9e90)<=80 then save("radial")end
 end
 if mem:read_u8(0x92be)~=0 then
  hazard_frames.endpoint_wave=hazard_frames.endpoint_wave+1
  local view=mem:read_u16(0x9613)
  if mem:read_u8(view)>=45 and mem:read_u8(view)<=80 then save("endpoint_wave")end
 end
 if mem:read_u8(0x92f0)==255 then hazard_frames.pickup=hazard_frames.pickup+1;save("pickup")end
end)
emu.register_stop(function()
 local f=assert(io.open("object-pools.json","w"))
 f:write('{"frames":'..frame..',"developer_stage":'..(os.getenv("GYRUSS_INVENTORY_STAGE")or 'null')..',"maxima":{')
 local fields={};for k,v in pairs(maximum)do fields[#fields+1]=string.format('"%s":%d',k,v)end
 f:write(table.concat(fields,','),'},"hazard_frames":{')
 fields={};for k,v in pairs(hazard_frames)do fields[#fields+1]=string.format('"%s":%d',k,v)end
 f:write(table.concat(fields,','),'},"launches":',string.format('{"radial":%d,"endpoint_wave":%d}',launches.radial,launches.endpoint_wave),
  ',"nmi_overruns":',overruns,',"slowest_nmi":{')
 fields={};if slowest then for k,v in pairs(slowest)do fields[#fields+1]=string.format('"%s":%.6f',k,v)end end
 f:write(table.concat(fields,','),'},"slowest_sections_us":{')
 fields={};for k,v in pairs(slow_sections)do fields[#fields+1]=string.format('"%s":%.6f',k,v)end
 f:write(table.concat(fields,','),'},"minimum_stack_address":',min_stack,',"star_code_writes_after_boot":',code_writes,
  ',"bonus_star_audit":',string.format('{"frames":%d,"native_calls":%d,"adaptive_calls":%d,"moved_positions":%d,"frozen_positions":%d,"repeated_radii":%d,"hidden_positions":%d,"parked_live_identity_samples":%d,"parked_visible_samples":%d,"max_ordinary_positions":%d}',bonus_stars.frames,bonus_stars.native_calls,bonus_stars.adaptive_calls,bonus_stars.moved,bonus_stars.frozen,bonus_stars.repeated_radii,bonus_stars.hidden,bonus_stars.parked_live,bonus_stars.parked_visible,bonus_stars.max_visible),
  ',"popup_bounds_audit":',string.format('{"samples":%d,"violations":%d}',popup_bounds.samples,popup_bounds.violations),
  ',"death_cleanup_audit":',string.format('{"seeds":%d,"clears":%d,"stale_bullet_pictures":%d,"stale_ready_pictures":%d,"native_particle_residue":%d,"ready_checks":%d,"examples":[%s]}',death_cleanup.seeds,death_cleanup.clears,death_cleanup.stale_bullet_pictures,death_cleanup.stale_ready_pictures,death_cleanup.native_particle_residue,death_cleanup.ready_checks,table.concat(death_cleanup.examples,',')),
  ',"warning_schedule_audit":',string.format('{"published":%d,"released":%d,"arrivals":%d,"visible_renders":%d,"short_previews":%d,"missing_cues":%d,"release_lead_frames":[%d,%d],"arrival_lead_frames":[%d,%d],"visible_render_lead_frames":[%d,%d],"examples":[%s]}',warning_audit.published,warning_audit.released,warning_audit.arrivals,warning_audit.renders,warning_audit.short_previews,warning_audit.missing,warning_audit.min_release,warning_audit.max_release,warning_audit.min_arrival,warning_audit.max_arrival,warning_audit.min_render,warning_audit.max_render,table.concat(warning_audit.examples,',')),
  ',"warning_trigger_audit":',string.format('{"appearance":{"count":%d,"min_frames":%d,"max_frames":%d,"violations":%d},"clear_bonus":{"count":%d,"min_frames":%d,"max_frames":%d}}',warning_audit.appearance_delays.count,warning_audit.appearance_delays.min,warning_audit.appearance_delays.max,warning_audit.appearance_delays.violations,warning_audit.clear_delays.count,warning_audit.clear_delays.min,warning_audit.clear_delays.max),
  ',"entry_cap_audit":',string.format('{"enabled":%s,"releases":%d,"violations":%d,"peak_3_2_1_warps":[%s],"releases_3_2_1_warps":[%s]}',tostring(entry_caps~=nil),entry_releases,entry_violations,table.concat(entry_peaks,','),table.concat(entry_release_counts,',')),
  ',"progression_preparations":[',table.concat(preparations,','),'],"star_quota_frames_0_through_4":[',table.concat(star_quotas,','),'],"captures":[',table.concat(rows,','),']}\n');f:close()
end)
dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))
