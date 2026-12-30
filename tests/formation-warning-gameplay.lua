-- Observer-only in ordinary mode. Stage-walk mode uses the existing declared
-- developer selector; neither mode changes the physical ROM or warning state.
if os.getenv("GYRUSS_BONUS_OBSERVER")then dofile(os.getenv("GYRUSS_BONUS_OBSERVER"))end
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local config=dofile(assert(os.getenv("GYRUSS_WARNING_CONFIG")))
local lifetime=240
local max_frames=math.floor(4*60.606)
local walk=os.getenv("GYRUSS_WARNING_WALK")=="1"
local full_fire=os.getenv("GYRUSS_WARNING_FULL_FIRE")=="1"
local no_fire=os.getenv("GYRUSS_WARNING_NO_FIRE")=="1"
local four_orb_groups=0
local audit_depth=0
local function rb(a)audit_depth=audit_depth+1;local v=mem:read_u8(a);audit_depth=audit_depth-1;return v end
local function rw(a)audit_depth=audit_depth+1;local v=mem:read_u16(a);audit_depth=audit_depth-1;return v end
local unowned_pcs={}
local allocated={}
for _,f in ipairs(config.formations)do allocated[f.glyph_code]=true end
for _,c in ipairs(config.arrow_codes)do allocated[c]=true end
local frames,groups,actors,expired,cancelled,restored,arrivals=0,0,0,0,0,0,0
local errors,taps,angles,directions,types,palettes={},{},{},{},{},{}
local episode,recent=nil,nil;local snapshots={};local snapshot_count=0;local pending_snapshot=nil
local min_sp=65535;local native_ram_accesses=0;local candidate_cells={}
local sub=m.devices[":sub"].spaces["program"]
local origin_checks,max_origin_dx,max_origin_dy=0,0,0;local origin_types={}
local direction_checks,max_direction_error=0,0;local direction_types,opening_directions={},{}
local overruns={}
local nmi,max_nmi,nested=nil,0,0;local resets=0;local nmi_context={};local slowest={0,0,0,0}
local per_stage={};local dev=nil;local wanted=1;local stage_started=0
local leader_retries={};local leader_retry_count=0
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function readtap(a,n,fn)taps[#taps+1]=mem:install_read_tap(a,a,n,function()
 local pc=cpu.state["PC"].value;if pc==a or pc==a+1 then fn()end
end)end
readtap(0x3508,"four-orb-stress-allocation",function()
 for p=0x9060,0x9090,16 do if rb(p)~=254 or rb(p+10)~=7 or rb(p+8)~=79 then return end end
 four_orb_groups=four_orb_groups+1
end)
local function transformed(a,r,e)
 local phase=e.stage%4
 if phase==1 then a=128-a;r=r~128 elseif phase==2 then a=-a;r=r~128 end
 if e.reverse~=0 then a=-a;r=r~128 end
 return(a+e.rotation+e.side*128)%256,r
end
local function stack()min_sp=math.min(min_sp,cpu.state["SP"].value)end
local clock_starts,clear_overrides,clear_expected=0,0,nil
local queue_previews,release_sounds=0,0;local min_lead,max_lead=nil,0
local lifetime_expiries,max_visible_frames=0,0
readtap(0x55fe,"warning-last-enemy-clock-override",function()
 if episode then episode.rapid_clear=true end
 if episode and #episode.cells==0 and rb(0x9b0e)==3 and rb(0x9000)==255 then
  clear_expected=episode;clear_overrides=clear_overrides+1
 end
end)
readtap(config.prepare_done_address,"warning-queued-preview",function()
 if rb(0x9669)==0 or rb(0x942b)~=3 then return end
 local stage,batch=rb(0x960b),rb(0x960d)-1
 if batch<0 or batch>3 then fail("invalid batch at preview");return end
 local id=math.floor(stage/4)*4+batch+(stage%4==3 and 24 or 0)
 local f=config.formations[id+1]
 if episode then fail("new preview before previous warning cleared")end
 episode={base=rb(0x961f)==1 and 0x9030 or 0x9010,limit=rb(0x961f)==1 and 6 or #f.records,stage=stage,batch=batch,id=id,formation=f,rotation=rb(0x9b00),reverse=rb(0x9b01),side=rb(0x9407),cells={},frame=frames,entered={}}
 episode.queue_actor_count=0
 for p=episode.base,episode.base+((rb(0x961f)==1 and 6 or 10)-1)*16,16 do
  if rb(p)~=0 then episode.queue_actor_count=episode.queue_actor_count+1 end
 end
 episode.queue_state=rb(0x942c)
 local bin_found=false;for _,bin in ipairs(f.entry_rotation_bins)do if bin==episode.rotation then bin_found=true end end
 if not bin_found then fail("queued entrance outside the formation bins")end
 queue_previews=queue_previews+1
 if rb(0x9b03)~=0 or rb(0x9b0e)~=1 then fail("forecast was not deferred to foreground")end
 stack()
end)
readtap(0x3581,"warning-native-group-release",function()
 if rb(0x9669)==0 or rb(0x9478)~=0 or cpu.state["IX"].value~=(rb(0x961f)==1 and 0x9030 or 0x9010) then return end
 local stage,batch=rb(0x960b),rb(0x960d)-1
 if not episode or episode.stage~=stage or episode.batch~=batch then fail("released group had no queued entrance");return end
 if #episode.cells==0 then fail("native release had no visible warning")end
 recent=episode;recent.release_frame=frames
 local lead=frames-recent.frame;min_lead=math.min(min_lead or lead,lead);max_lead=math.max(max_lead,lead)
 if lead<1 then fail("native release had no readable preview frame")end
 if rb(0x9b02)~=0 then fail("release kept warning hold flag")end
 groups=groups+1;angles[recent.rotation]=true;directions[recent.reverse]=true;types[recent.id]=true
 per_stage[stage]=per_stage[stage]or {};per_stage[stage][batch]=true
end)
readtap(0x5ca6,"warning-native-appearance-sound",function()
 if rb(0x9669)==0 or not recent or rb(0x9478)~=0 then return end
 if recent.release_frame~=frames then fail("appearance sound moved away from native group release")end
 release_sounds=release_sounds+1
end)
readtap(0x280,"warning-published-cells",function()
 if not episode or #episode.cells>0 or rb(0x9b03)==0 then return end
 local f=episode.formation;local n=rb(0x9b03);local final_codes={}
 if n~=(f.paired and 4 or 2)then fail("live entry stream count")end
 for i=0,n-1 do
  local a=0x9b10+i*5;local address=rw(a)
  local column=math.floor((address-0x8400)/32)
  if column<2 or column>29 then fail(string.format("clipped warning cell stage%d id%d address%04X",episode.stage,episode.id,address))end
  if address%32<3 then fail(string.format("warning intrudes into top HUD stage%d id%d address%04X",episode.stage,episode.id,address))end
  episode.cells[#episode.cells+1]={address=address,code=rb(a+4),old=rb(a+2),color=rb(a+3)}
  final_codes[address]=rb(a+4)
 end
 for address,code in pairs(final_codes)do
  if rb(address)~=code or rb(address-1024)~=0x21 then fail("live preview/background priority")end
 end
 episode.aim=rb(0x9b0b)
 episode.frame=frames
 episode.lifetime_ticks=0
 if rb(0x9b2c)~=lifetime or rb(0x9b0e)~=2 then fail("first draw did not arm a single shared lifetime")end
 -- READY can queue a non-opening batch after death has already erased every
 -- routed actor. Test overlap where the preview was queued during a live cohort;
 -- the separate native death/READY suite checks those resumption previews.
 if episode.batch>0 and not episode.rapid_clear and episode.queue_actor_count>0 then
  local overlapping=0
  for p=episode.base,episode.base+((rb(0x961f)==1 and 6 or 10)-1)*16,16 do
   if rb(p)~=0 then overlapping=overlapping+1 end
  end
  episode.overlap_count=overlapping
  if overlapping==0 then fail(string.format("late overlap stage%d batch%d queue_state%d publish_state%d",episode.stage,episode.batch,episode.queue_state,rb(0x942c)))end
 end
 if not episode.rapid_clear then clock_starts=clock_starts+1 end
 stack()
end)
readtap(0x53d0,"warning-shared-source-badge",function()
 if episode then episode.shared_badge=true end
end)
readtap(0x5552,"warning-visible-lifetime-update",function()
 if episode and #episode.cells>0 and rb(0x9b03)>0 then
  episode.lifetime_ticks=(episode.lifetime_ticks or 0)+1
 end
end)
readtap(0x35c8,"warning-native-actor-ready",function()
 if not recent or rb(0x9478)~=0 then return end
 local index=math.floor((cpu.state["IX"].value-(recent.base or 0x9010))/16)+1
 local r=recent.formation.records[index];if not r then fail("unexpected actor index");return end
 local a,route=transformed(r[1],r[2],recent)
 local p=cpu.state["IX"].value;local s=cpu.state["IY"].value
 if rb(s+3)~=a or rb(p+5)~=route then fail("live preview/actor transform mismatch")end
 actors=actors+1
end)
readtap(0x26c8,"warning-first-native-arrival",function()
 if recent and rb(0x9000)==255 and rb(cpu.state["IX"].value+8)==0 then
  arrivals=arrivals+1
  -- The cue remains through initialization and erases at the first0461 appearance.
 end
end)
local function component(angle,radius,base)
 local p=base+angle*2;local mag=math.floor(radius*sub:read_u8(p+1)/256)
 if sub:read_u8(p)>=128 then if mag>128 then return nil end;return -mag end
 if mag>=128 then return nil end;return mag
end
local function position(a)
 return 232-math.floor((a-0x8400)/32)*8,(a%32)*8
end
-- Saved cells are in screen order. The arrow can occupy either half.
local function stream_cells(stream)
 local left,right=recent.cells[stream*2-1],recent.cells[stream*2]
 for _,code in ipairs(config.arrow_codes)do
  if left.code==code then return right,left end
  if right.code==code then return left,right end
 end
 error("missing arrow in published pair")
end
local function stream_for_actor(actor)
 if not recent or recent.stage~=rb(0x960b)or rb(0x9478)~=0 then return nil end
 local index=math.floor((actor-(recent.base or 0x9010))/16)+1;local f=recent.formation
 if not f.inner then return index==1 and 1 or(f.paired and index==math.floor((#f.records+1)/2)+1 and 2 or nil)end
 -- Use the first surviving actor on each exact stream route. A player bullet
 -- can destroy the nominal leader before its later outward crossing.
 local r=f.records[index];if not r then return nil end
 for stream,i in ipairs(f.paired and {1,math.floor((#f.records+1)/2)+1}or {1})do
  local leader=f.records[i]
  if r[1]==leader[1]and r[2]==leader[2]then return stream end
 end
 return nil
end
local function missing_leader_gone(e)
 local f=e.formation
 for stream,i in ipairs(f.paired and {1,math.floor((#f.records+1)/2)+1}or {1})do
  if not e.entered[stream]then
   local leader=f.records[i]
   for j,r in ipairs(f.records)do
    if j<=(e.limit or #f.records)and((f.inner and r[1]==leader[1]and r[2]==leader[2])or(not f.inner and j==i))then
     local actor=(e.base or 0x9010)+(j-1)*16
     local _,route=transformed(r[1],r[2],e)
     if rb(actor)==255 and rb(actor+10)==1 and rb(actor+5)==route then return false end
    end
   end
  end
 end
 return true
end
local function native_point(shadow)
 local r=sub:read_u8(0xe000+rb(shadow));local a=rb(shadow+3)
 local function axis(base)
  local p=base+a*2;local n=math.floor(r*sub:read_u8(p+1)/256)
  return sub:read_u8(p)>=128 and -n or n
 end
 return axis(0xe400),axis(0xe600)
end
-- Both ordinary and combined movement reach these final pose decisions.
local function after_flight(name,callback)
 readtap(0x26e9,name.."-regular",callback)
 readtap(0x3171,name.."-chance",callback)
end
after_flight("warning-rendered-origin",function()
 if not recent or #recent.cells==0 or recent.stage~=rb(0x960b)then return end
 local actor=cpu.state["IX"].value
 local index=math.floor((actor-(recent.base or 0x9010))/16)+1
 local f=recent.formation
 local stream=stream_for_actor(actor)
 if not stream or recent.entered[stream]or rb(actor+10)~=1 then return end
 local shadow=cpu.state["IY"].value;local radius=sub:read_u8(0xe000+rb(shadow));local angle=rb(shadow+3)
 local limit=f.id>=12 and f.id<16 and (f.id%2==1 and 207 or 202) or (f.paired and 186 or 207)
 if f.inner and rb(shadow)>limit or not f.inner and(rb(shadow)<40 or rb(shadow)>=45) then return end
 local x=component(angle,radius,0xe400);local y=component(angle,radius,0xe600)
 if not x or not y then return end
 local raw_y=(120+x)%256;local raw_x=(((rb(shadow+2)&16)~=0 and 120 or 124)+y)%256
 if raw_y<2 or raw_y>240 then return end
 if f.inner and not f.paired and (angle-recent.aim)%256>1 then
  fail(string.format("Center firing line missed id%d rotation%d predicted%d actual%d",f.id,recent.rotation,recent.aim,angle))
 end
 recent.entered[stream]=true
 recent.last_entry_frame=frames
 local shape,arrow=stream_cells(stream)
 local wx,wy=position(shape.address)
 local ax,ay=position(arrow.address)
 if ax>raw_y-2 or ax+7<raw_y-17 or ay>raw_x+15 or ay+7<raw_x then
  fail(string.format("arrow missed ship stage%d id%d at %d,%d sprite %d,%d",recent.stage+1,recent.id,ax,ay,raw_y-17,raw_x))
 end
 if f.inner and not f.paired then
  -- Check the actual curved arrow on the first outward crossing.
  if ax+3<raw_y-17 or ax+4>raw_y-2 or ay+3<raw_x or ay+4>raw_x+15 then
   fail(string.format("arrow center missed ship id%d at %d,%d sprite %d,%d",recent.id,ax,ay,raw_y-17,raw_x))
  end
 end
 local height=8
 -- The native sprite comprises two16x8 upright pieces. Its centering flag
 -- shifts by4px and its second piece can wrap independently across the edge.
 -- Require overlap with the actual first-entry footprint, not its centroid.
 local left,right=math.max(0,raw_y-17),math.min(223,raw_y-2)
 local dx=math.max(wx-right,left-(wx+7),0)
 local function gap(y)return math.max(wy-math.min(255,y+7),y-(wy+height-1),0)end
 local dy=math.min(gap(raw_x),gap((raw_x+8)%256))

 max_origin_dx=math.max(max_origin_dx,dx);max_origin_dy=math.max(max_origin_dy,dy)
 origin_checks=origin_checks+1;origin_types[f.id]=true
 if dx>0 or dy>0 then fail(string.format("warning missed rendered origin id%d dx%.1f dy%.1f",f.id,dx,dy))end
end)
after_flight("warning-live-outgoing-direction",function()
 local actor=cpu.state["IX"].value;local stream=stream_for_actor(actor)
 if not stream or not recent.entered[stream]or recent.cancelled or rb(actor+10)~=1 then return end
 recent.probes=recent.probes or {};local probe=recent.probes[stream]
 local x,y=native_point(cpu.state["IY"].value)
 if not probe then recent.probes[stream]={x=x,y=y,count=0,actor=actor};return end
 if probe.actor~=actor then return end
 if probe.count>=16 then return end
 probe.count=probe.count+1
 if recent.id==13 or recent.id==15 then
  local shape,arrow=stream_cells(stream)
  local sx=position(shape.address)
  local ax=position(arrow.address)
  -- Upright sprite center is 120+x-9.5. Either centering mode has
  -- that same horizontal center. Allow a tie on a vertical exit.
  if math.abs(107+x-ax)>math.abs(107+x-sx) then
   fail(string.format("Low Curl crossed toward the D at step %d, rotation %d",probe.count,recent.rotation))
  end
 end
 if probe.count==16 then
  local _,arrow=stream_cells(stream);local code=arrow.code;local index=nil
  for i,c in ipairs(config.arrow_codes)do if c==code then index=i-1;break end end
  if not index then fail("unrecognized outgoing arrow");return end
  local actual=math.atan(y-probe.y,x-probe.x)*180/math.pi
  local head=(index%16)*22.5;local error=math.abs((head-actual+180)%360-180)
  direction_checks=direction_checks+1;direction_types[recent.id]=true
  if recent.stage<3 then opening_directions[recent.stage]=true end
  max_direction_error=math.max(max_direction_error,error)
  if error>30 then fail(string.format("wrong live arrow stage%d id%d stream%d error%.2f",recent.stage,recent.id,stream,error))end
 end
end)
local function observe_warning_end()
 if clear_expected then
  if clear_expected~=episode or #episode.cells==0 or episode.frame~=frames then fail("last-enemy bonus did not publish the ready cue immediately")end
  clear_expected=nil
 end
 if not episode then return end
 stack()
 local count=rb(0x9b03)
 if #episode.cells==0 then
  if rb(0x9b0e)==0 and rb(0x9b02)==0 and not episode.release_frame then
   cancelled=cancelled+1;episode.cancelled=true;episode=nil
  end
  return
 end
 if count~=0 then
  if episode.expire_frame then fail("expired warning reappeared before the queued formation entered")end
  for _,cell in ipairs(episode.cells)do
   if rb(cell.address)==cell.code then
    local attr=rb(cell.address-1024)
    palettes[attr]=true;if attr~=0x21 and attr~=0x2f then fail("foreground or unrecognized warning attribute")end
   else fail("one part of a live formation warning disappeared")end
  end
  local key=(episode.stage%4==3 and "chance-"or "combat-")..episode.formation.planet.."-"..episode.batch
  if not snapshots[key]then
   snapshot_count=snapshot_count+1;snapshots[key]=snapshot_count;pending_snapshot=frames
  end
  return
 end
 if not episode.restoration_checked then
  local duration=frames-episode.frame
  max_visible_frames=math.max(max_visible_frames,duration)
  if duration>max_frames then fail(string.format("warning exceeded four seconds (%d frames, stage %d)",duration,episode.stage))end
  if rb(0x9b02)==128 and rb(0x9b0e)==2 and rb(0x9b2c)==0 then
   if episode.lifetime_ticks~=lifetime then fail("timer expired on the wrong update")end
   episode.expire_frame=frames;lifetime_expiries=lifetime_expiries+1
  end
 for _,cell in ipairs(episode.cells)do
  if rb(cell.address)==cell.old and rb(cell.address-1024)==cell.color then restored=restored+1
  elseif rb(cell.address)==cell.code and(rb(cell.address-1024)==0x21 or rb(cell.address-1024)==0x2f)then fail("warning residue after expiry")end
 end
  episode.restoration_checked=true
 end
 -- Artwork may expire while its formation is still queued. Keep tracking that
 -- same choice through native release; expiry must neither reroll nor rearm it.
 if episode.expire_frame and not episode.release_frame and rb(0x9b02)==128 and rb(0x9b0e)==2 then return end
 if episode.release_frame then expired=expired+1 else cancelled=cancelled+1;episode.cancelled=true end
 episode=nil
end
readtap(0x5c22,"warning-after-nmi-update",observe_warning_end)
readtap(0x48f,"warning-first-appearance-cleanup",function()
 if episode and #episode.cells==0 then cancelled=cancelled+1;episode=nil;clear_expected=nil;return end
 observe_warning_end()
end)

for _,kind in ipairs({"install_read_tap","install_write_tap"})do
 taps[#taps+1]=mem[kind](mem,0x9b00,0x9b2f,"warning-state-ownership-"..kind,function(a,d)
  if audit_depth>0 then return end
  local pc=cpu.state["PC"].value
  if a==0x9b2d and pc>=0xa600 and pc<0xa700 then return end -- Reviewed progression helpers own only this cache byte.
  if walk and a==0x9b2d and pc==0x0df2 then return end -- Declared developer-selector cache seed.
  -- RESET_ENTRY_STATE at 14C7 zeroes the first byte, then propagates it
  -- with LDIR on new credits and turn restores. Only that copy is legal.
  local reading=kind=='install_read_tap'
  if pc==0x14ce and not reading and a==0x9b00 and d==0 then return end
  if pc==0x14d0 and cpu.state.HL.value+1==cpu.state.DE.value and
     ((reading and a==cpu.state.HL.value)or(not reading and a==cpu.state.DE.value and d==0))then return end
  -- Native double-vector forecast (A6C8) uses the same virtual actor as
  -- the scaled helpers below. Match each instruction, operand and direction.
  if cpu.state.IX.value==0x9b24 and cpu.state.IY.value==0x9b08 then
   if reading and ((pc==0xa6cb and a==0x9b25)or(pc==0xa6e6 and a==0x9b26)or
     (pc==0xa6e9 and a==0x9b0b)or(pc==0xa6f4 and a==0x9b27)or(pc==0xa6f7 and a==0x9b08))then return end
   if not reading and ((pc==0xa6ee and a==0x9b0b)or(pc==0xa6f1 and a==0x9b26)or
     (pc==0xa6fc and a==0x9b08)or(pc==0xa6ff and a==0x9b27))then return end
  end
  if reading and pc==0x453c and a==0x9b2f then return end -- Published icon bank.
  if reading and cpu.state.IX.value==0x9b24 and cpu.state.IY.value==0x9b08 and
     ((pc==0x5373 and a==0x9b2e) or (pc==0x5379 and a==0x9b28))then return end
  -- Low Curl reads the forecast actor's route at 544A (PC after operands).
  if pc==0x544d and kind=='install_read_tap' and a==0x9b29 and
     cpu.state.IX.value==0x9b24 and cpu.state.IY.value==0x9b08 then return end
  -- Accelerated updates use the same 9B24/9B08 forecast fixture.
  -- Admit only its heading and two split position words at these helpers.
  if cpu.state.IX.value==0x9b24 and cpu.state.IY.value==0x9b08 and (
    (pc>=0x1924 and pc<=0x1927 and a==0x9b25 and kind=='install_read_tap')or
    (pc>=0x466e and pc<=0x4680 and (a==0x9b26 or a==0x9b0b))or
    (pc>=0x11a1 and pc<=0x11b3 and (a==0x9b27 or a==0x9b08)))then return end
  if not(pc>=0x5409 and pc<0x5411 or pc>=0x5b68 and pc<0x5b79 or pc>=0x9aab and pc<0x9abb or pc>=0x4f16 and pc<0x4f48 or pc>=0x4fa8 and pc<0x4fae or pc>=0x1550 and pc<0x155c or pc>=0x4f80 and pc<0x4fa8 or pc>=0x9680 and pc<0x9780 or pc>=0x1ee5 and pc<0x1f1c or pc>=0x4194 and pc<0x41df or pc>=0x422b and pc<0x4251 or pc>=0x1540 and pc<0x154c or pc>=0x4f and pc<0x60 or pc>=0x26f and pc<0x27b or pc>=0x27b and pc<0x4ab or pc>=0x1136 and pc<0x114f or pc>=0x3346 and pc<0x3362 or pc>=0x4abb and pc<0x4ada or pc>=0x53d9 and pc<0x5409 or pc>=0x5250 and pc<0x526f or pc>=0x52a7 and pc<0x52c3 or pc>=0x52e6 and pc<0x5329 or pc>=0x5399 and pc<0x53d9 or pc>=0x549e and pc<0x54ba or pc>=0x54f8 and pc<0x5536 or pc>=0x5552 and pc<0x556e or pc>=0x558a and pc<0x55a6 or pc>=0x55e4 and pc<0x5622 or pc>=0x565a and pc<0x5676 or pc>=0x56d0 and pc<0x570e or (pc==0x301d or pc>=0xa6f0 and pc<0xa700)and groups==0 or pc>=0x26ef and pc<0x2735 or pc>=0x4ecb and pc<0x4f11 or pc>=0xbbc and pc<0xbe7 or pc>=0xbe9 and pc<0xbfc)then
   native_ram_accesses=native_ram_accesses+1;if not unowned_pcs[pc]then unowned_pcs[pc]=true;fail(string.format("unowned RAM access PC%04X",pc))end
  end
 end)
end
taps[#taps+1]=mem:install_write_tap(0x8000,0x87ff,"warning-art-bank-audit",function(a,d)
 local tile=a>=0x8400 and a or a+1024
 if a>=0x8400 and allocated[d] or a<0x8400 and(d&32)~=0 then candidate_cells[tile]=true end
end)
readtap(0x103,"warning-nmi-start",function()if nmi then
 nested=nested+1
 overruns[#overruns+1]=string.format('{"elapsed_us":%.3f,"frame":%d,"stage":%d,"state":%d,"owned":%d,"sp":%d,"interrupted_pc":%d}',(emu.time()-nmi)*1000000,frames,rb(0x960b),rb(0x942c),rb(0x9b03),cpu.state.SP.value,rw(cpu.state.SP.value))
 end;nmi=emu.time();nmi_context={frames,rb(0x960b),rb(0x942c),rb(0x9b03),groups,rb(0x960d)}end)
readtap(0x1a8,"warning-nmi-finish",function()if nmi then local dt=emu.time()-nmi;if dt>max_nmi then nmi_context[7]=groups;nmi_context[8]=rb(0x960d);nmi_context[9]=rb(0x9b03);slowest=nmi_context end;max_nmi=math.max(max_nmi,dt);nmi=nil end end)
local last_integrity="none"
local trace,trace_index={},0
local entry_sp,entry_return,return_sp,return_pc
readtap(0x103,"warning-interrupt-stack-entry",function()entry_sp=cpu.state['SP'].value;entry_return=rw(entry_sp)end)
readtap(0x1a8,"warning-interrupt-stack-return",function()return_sp=cpu.state['SP'].value;return_pc=rw(return_sp)end)
if os.getenv("GYRUSS_WARNING_TRACE")=="1"then
 taps[#taps+1]=mem:install_read_tap(0,0x5fff,"warning-debug-execution",function(a)
  local pc=cpu.state["PC"].value
  if not nmi and(a==pc or a==pc-1)then trace_index=trace_index%160+1;trace[trace_index]=string.format("%04X",pc)end
 end)
end
for _,a in ipairs({0x0da8,0x0db9,0x46d4,0x46e0,0x2e2c,0x2e38,0x24cd,0x4fb5})do
 readtap(a,"warning-integrity-trace-"..a,function()last_integrity=string.format("%04X AF%04X frame%d",a,cpu.state["AF"].value,frames)end)
end
readtap(0x4ea,"warning-reset",function()if groups>0 then
 resets=resets+1;local sp=cpu.state["SP"].value
 fail(string.format("reset after %s stack%04X:%04X/%04X/%04X",last_integrity,sp,rw(sp),rw(sp+2),rw(sp+4)))
 fail(string.format("interrupt stack %04X:%04X -> %04X:%04X",entry_sp,entry_return,return_sp,return_pc))
 if #trace>0 then local t={};for i=1,160 do t[#t+1]=trace[(trace_index+i-1)%160+1]end;print("RESET TRACE "..table.concat(t," "))end
end end)
if walk then
 local install=dofile(assert(os.getenv("GYRUSS_DEV_CONTROLS")))
 dev=install({keyboard=false});m.ioport.ports[":DSW2"].fields["Lives"].user_value=0
end
local function count(t)local n=0;for _ in pairs(t)do n=n+1 end;return n end
local function report()
 local valid=#errors==0 and resets==0 and nested==0 and max_nmi<1/60.606 and native_ram_accesses==0
 local f=assert(io.open("warning-observer.json","w"))
 f:write(string.format('{"four_orb_groups":%d,',four_orb_groups))
 f:write(string.format('"passed":%s,"frames":%d,"groups":%d,"actors":%d,"expired":%d,"cancelled":%d,"restored_cells":%d,"arrivals":%d,"rotation_values":%d,"direction_values":%d,"catalog_types":%d,"palette_values":%d,"snapshots":%d,"min_observed_sp":%d,"unowned_ram_accesses":%d,"resets":%d,"nested_nmi":%d,"max_nmi_us":%.3f,"stage_walk_completed":%s,"lifetime_expiries":%d,"max_visible_frames":%d,"errors":[',tostring(valid),frames,groups,actors,expired,cancelled,restored,arrivals,count(angles),count(directions),count(types),count(palettes),snapshot_count,min_sp,native_ram_accesses,resets,nested,max_nmi*1000000,tostring(walk and wanted>24),lifetime_expiries,max_visible_frames))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
 f:write(string.format(' ],"missing_leader_stage_retries":%d,"forward_clock_starts":%d,"clear_clock_overrides":%d,"queue_previews":%d,"release_sounds":%d,"min_warning_lead_frames":%d,"max_warning_lead_frames":%d,"origin_checks":%d,"origin_catalog_types":%d,"max_origin_dx":%.3f,"max_origin_dy":%.3f,"direction_checks":%d,"direction_catalog_types":%d,"opening_direction_stages":%d,"max_direction_error_degrees":%.3f,"slowest_context":[',leader_retry_count,clock_starts,clear_overrides,queue_previews,release_sounds,min_lead or 0,max_lead,origin_checks,count(origin_types),max_origin_dx,max_origin_dy,direction_checks,count(direction_types),count(opening_directions),max_direction_error)..table.concat(slowest,',')..'],"overruns":['..table.concat(overruns,',')..']}');f:close()
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if pending_snapshot and frames>=pending_snapshot+3 then m.video:snapshot();pending_snapshot=nil end
 for address in pairs(candidate_cells)do
  local code=rb(address);local attr=rb(address-1024)
  if allocated[code]and(attr&32)~=0 then
   local owned=false
   for i=0,rb(0x9b03)-1 do if rw(0x9b10+i*5)==address then owned=true end end
   if not owned then fail(string.format("native use of allocated warning art at%04X",address))end
  else candidate_cells[address]=nil end
 end
 if walk then
  assert(dev.taps)
  local sys=m.ioport.ports[":SYSTEM"].fields;local p=m.ioport.ports[":P1"].fields
  if frames==600 then sys["Coin 1"]:set_value(1)elseif frames==606 then sys["Coin 1"]:set_value(0)
  elseif frames==640 then sys["1 Player Start"]:set_value(1)elseif frames==646 then sys["1 Player Start"]:set_value(0)end
  p["P1 Left"]:set_value(frames%160<80 and 1 or 0);p["P1 Right"]:set_value(frames%160>=80 and 1 or 0)
  -- Observe the complete16-update outgoing vector before allowing new shots.
  -- Releasing fire at the gate alone could kill the probe after its crossing.
  local direction_complete=recent and recent.probes and recent.probes[1]and recent.probes[1].count>=16
    and(not recent.formation.paired or recent.probes[2]and recent.probes[2].count>=16)
  local waiting_inner=not full_fire and(episode~=nil and episode~=recent or recent and not recent.cancelled and not direction_complete)
  p["P1 Button 1"]:set_value(not no_fire and not waiting_inner and frames%6<3 and 1 or 0)
  local stage=rb(0x960b)
  local batch_count=4
  local entered=recent and(recent.cancelled or recent.entered[1]and(not recent.formation.paired or recent.entered[2])and recent.last_entry_frame and frames-recent.last_entry_frame>=20)
  -- A separate full-fire timing tour may destroy a leader before its selected
  -- crossing. Do not invent a crossing check for that actor; proceed after500frames.
  if full_fire and recent and frames-recent.frame>500 then entered=true end
  -- A shot already in flight can kill the last batch's tracked leader even
  -- while this tour withholds new fire. Replay the same native stage, with a
  -- bounded retry count; no arrival/direction observation is synthesized.
  if not full_fire and recent and recent.batch==batch_count-1 and not entered and not recent.retry_requested and frames-recent.frame>500 and missing_leader_gone(recent)and not dev.pending()then
   leader_retries[stage]=(leader_retries[stage]or 0)+1
   if leader_retries[stage]>3 then fail("tracked leaders unavailable after three stage retries")
   else
    leader_retry_count=leader_retry_count+1;recent.retry_requested=true
    per_stage[stage]={};stage_started=frames;dev.request(wanted)
   end
  end
  if rb(0x942b)==3 and stage==wanted-1 and count(per_stage[stage]or {})==batch_count and not episode and recent and recent.batch==batch_count-1 and entered and not dev.pending()then
   wanted=wanted+1;stage_started=frames
   if wanted<=24 then dev.request(wanted)end
  end
  -- Keep collecting the complete no-fire timing tour after a direction failure.
  -- Errors and the original30-degree/deadline assertions still fail the report.
  if wanted>24 or frames>60000 or frames-stage_started>6000 and wanted>1 or not no_fire and #errors>0 then
   report();m:exit();return
  end
 end
 if frames%60==0 then report()end
end)
if not walk then dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))end
