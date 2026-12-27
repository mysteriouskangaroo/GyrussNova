-- Diagnostic only: original clocks and native inputs. Optional lower admission
-- limits substitute compiled table DATA reads, never instructions or CPU state.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_BUDGET_CONFIG')))
local taps={};local pending={};local returns={};local totals={};local maxima={};local counts={};local frames=0
local caps={};local actor_states={}
local beam_trace_path=os.getenv('GYRUSS_BEAM_BUDGET_TRACE')
local beam_trace=beam_trace_path and assert(io.open(beam_trace_path,'w'))or nil
if beam_trace then beam_trace:write('frame,board,state,ship,depth,nested,beam_start,beam_end,entering,pending,movers,bullets,half_width,total_us,beam_us,enemies_us,collisions_us,bullets_us\n')end
local function count_live(first,last,stride)
 local n=0;for a=first,last,stride do if mem:read_u8(a)==255 then n=n+1 end end;return n
end
local function count_entering()
 local n=0
 for _,range in ipairs({{0x9010,0x90a0},{0x9e00,0x9e10}})do
  for a=range[1],range[2],16 do
   if mem:read_u8(a)==255 and mem:read_u8(a+9)<36 and mem:read_u8(a+10)==1 then n=n+1 end
  end
 end
 return n
end
local function tap(a,name,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,name,function()
  local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end
 end)
end
local funcs={{0x2339,'routed_actors'},{0x2518,'actor'},{0xa6bb,'clock_wrapper'},
 -- These inclusive timers share return addresses. A scan includes
 -- initialization on success, and launch includes speed and division.
 {0x2bc6,'fire_eligible'},{mem:read_u16(0x2bf1),'shot_aim'},{0x9bb0,'shot_cap'},
 {0x2c0f,'shot_scan'},{0x2c55,'shot_launch'},{mem:read_u16(0x2c7d),'shot_speed'},
 {0x2df7,'shot_divide'},{0x2c82,'tuning_multiply'},{0x5cac,'shot_sound'},
 {0x2bb3,'fire_attempt'},{0x335a,'fire_mask'},{0x23b0,'parked'},{0x3155,'bullet_art'},
 {mem:read_u8(0x233a)==0xa3 and 0xa6a3 or 0x4f80,'clock_frame'},{0x2190,'enemy_bullets'},{0x590e,'collisions'},
 {0x324b,'center_allocator'},{0x9a00,'expanded_allocator'},{0x22f3,'all_enemies'},
 {0x4516,'asteroid'},{0x4816,'beam'},{0x3831,'native_stars'},{0x9eb7,'adaptive_stars'},
 {0x4edb,'vector'},{0x2d81,'actor_view'},{0x26cf,'entry_route'},
 {0x3171,'chance_view'},{0x52e6,'warning_forecast'},{0x0ea1,'misc_frame'},
 {0x09a6,'wave_completion'},{0x0dba,'wave_advance'},{0x0e43,'stage_cleanup'},
 {0x09d2,'save_parked'},{0x41d3,'early_profile'},{0x3349,'prog_init'},
 {0x35af,'ring_destinations'},{0x4b7c,'stage_tail'},{0x1136,'warning_tail'},
 {0x9b68,'private_cleanup'},{0x9adb,'profile_load'}}
if mem:read_u16(0x4ed3)==0x473a then
 funcs[#funcs+1]={0x4ecb,'independent_move'} -- Includes both one- and two-increment moves.
end
if mem:read_u16(0x2360)==0x4905 then
 funcs[#funcs+1]={0x4905,'compiled_actor'}
 local vector=mem:read_u8(0x2339)==0x3a and 0xa6c8 or 0x3c41
 funcs[#funcs+1]={vector,'double_vector'}
end
for _,v in ipairs(funcs)do
 local address,name=v[1],v[2]
 tap(address,'budget-start-'..name,function()
  if frames<800 then return end
  local sp=cpu.state.SP.value;local target=mem:read_u16(sp)
  pending[#pending+1]={name=name,sp=(sp+2)&65535,target=target,start=emu.time()}
  if not returns[target]then
   returns[target]=true
   tap(target,'budget-return-'..target,function()
    for i=#pending,1,-1 do local p=pending[i]
     if p.target==target and p.sp==cpu.state.SP.value then
      local us=(emu.time()-p.start)*1000000
      totals[p.name]=(totals[p.name]or 0)+us
      maxima[p.name]=math.max(maxima[p.name]or 0,us)
      counts[p.name]=(counts[p.name]or 0)+1
      table.remove(pending,i)
     end
    end
   end)
  end
 end)
end
-- Track the four already-allocated ship pieces, including raster slot reuse.
-- Sample the display bank at release, before the video CPU starts reading it.
local sub=m.devices[":sub"].spaces.program
local video={frames=0,pieces=0,incomplete=0,stale=0,late=0,latest_us=0,completion_us=0,unfinished=0}
local want,begin,waiting
local launch={}
video.launches=0
video.launch_pieces=0
video.launch_missing=0
video.launch_late=0
local function finish_ship()
 for _ in pairs(launch)do video.launch_missing=video.launch_missing+1 end
 launch={}
 if want and next(want) then video.incomplete=video.incomplete+1 end
 want=nil
end
taps[#taps+1]=mem:install_write_tap(0xa701,0xa701,"ship-release",function(_,data)
 if data==0 or frames<900 then return end
 finish_ship()
 local state=mem:read_u8(0x942c)
 if mem:read_u8(0x942b)~=3 or (state~=5 and state~=6 and state~=7 and state~=17)
    or mem:read_u8(0x9000)~=255 or mem:read_u8(0x943f)~=0 or not begin then return end
 video.frames=video.frames+1
 if waiting then video.unfinished=video.unfinished+1 end
 waiting=begin
 want={}
 local bank=0xa200-mem:read_u8(0xa700)*512
 if data>=128 then
  video.launches=video.launches+1
  for i=0,(data&3)-1 do
   launch[bank+256+(data&24)+4*i]=true
  end
 end
 for offset=0,12,4 do
  local piece=mem:read_u32(0x9800+offset)
  if piece~=mem:read_u32(bank+offset) then video.stale=video.stale+1 end
  want[piece]=true
 end
end)
taps[#taps+1]=sub:install_write_tap(0x4040,0x40ff,"ship-piece",function(a,d)
 if not want or a%4~=3 then return end
 -- Reassemble in Z80 byte order. The video CPU is big endian.
 local piece=sub:read_u8(a-3)|(sub:read_u8(a-2)<<8)|(sub:read_u8(a-1)<<16)|(d<<24)
 if (piece&0xffff00)==0x085b00 then
  for source in pairs(launch)do
   if mem:read_u32(source)==piece then
    launch[source]=nil
    video.launch_pieces=video.launch_pieces+1
    local line=sub:read_u8(0)
    if line>=16 and line<240 and line>=241-d then video.launch_late=video.launch_late+1 end
    break
   end
  end
 end
 if want[piece] then
  video.pieces=video.pieces+1
  -- The board scanline register wraps during blanking. Compare only
  -- active lines against the first visible row of this upright sprite.
  local line=sub:read_u8(0)
  if line>=16 and line<240 and line>=241-d then video.late=video.late+1 end
  video.latest_us=math.max(video.latest_us,(emu.time()-begin)*1e6)
  want[piece]=nil
 end
end)
taps[#taps+1]=sub:install_write_tap(0x6710,0x6710,"video-completion",function()
 if waiting then
  video.completion_us=math.max(video.completion_us,(emu.time()-waiting)*1e6)
  waiting=nil
 end
end)
local nmi_stack={};local completed={regular={},chance={},regular_single={},chance_single={}};local nested=0
tap(0x0103,'budget-nmi-start',function()
 finish_ship();begin=emu.time()
 if #nmi_stack>0 then nested=nested+1;for _,n in ipairs(nmi_stack)do n.nested=true end end
 nmi_stack[#nmi_stack+1]={start=emu.time(),totals={},board=mem:read_u8(0x9609)+1,
  chance=mem:read_u8(0x91ae)~=0,live=mem:read_u8(0x9669)~=0}
 if beam_trace then
  local n=nmi_stack[#nmi_stack]
  n.depth=#nmi_stack;n.state=mem:read_u8(0x942c);n.ship=mem:read_u8(0x9000)
  n.beam=mem:read_u8(0x92be)~=0;n.entering=count_entering();n.pending=mem:read_u8(0x9601)
  n.movers=count_live(0x9010,0x90a0,16)+count_live(0x9e00,0x9e10,16)
  n.bullets=count_live(0x9330,0x93c0,16);n.half_width=mem:read_u8(0x9e34)
 end
 for k,v in pairs(totals)do nmi_stack[#nmi_stack].totals[k]=v end
end)
tap(0x01a8,'budget-nmi-end',function()
 local n=table.remove(nmi_stack);if not n or not n.live or frames<900 then return end
 local us=(emu.time()-n.start)*1000000;local kind=n.chance and'chance'or'regular'
 if beam_trace and not n.chance then
  local function delta(k)return(totals[k]or 0)-(n.totals[k]or 0)end
  beam_trace:write(string.format('%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%.6f,%.6f,%.6f,%.6f,%.6f\n',
   frames,n.board,n.state,n.ship,n.depth,n.nested and 1 or 0,n.beam and 1 or 0,
   mem:read_u8(0x92be)~=0 and 1 or 0,n.entering,n.pending,n.movers,n.bullets,n.half_width,
   us,delta('beam'),delta('all_enemies'),delta('collisions'),delta('enemy_bullets')))
 end
 local function record(r)
  r.count=(r.count or 0)+1;r.over=(r.over or 0)+(us>16500.0165 and 1 or 0)
  if not r.peak_us or us>r.peak_us then
   r.peak_us=us;r.board=n.board;r.frame=frames;r.sections={}
   for k,v in pairs(totals)do r.sections[k]=v-(n.totals[k]or 0)end
   local native=mem:read_u8(0x2339)==0x3a
   r.entry_ticks=native and 1 or mem:read_u8(0x9e43)
   r.enemy_ticks=(native or mem:read_u8(0x233a)==0xa3) and 1 or mem:read_u8(0x9e47)
  end
 end
 record(completed[kind]);if not n.nested then record(completed[kind..'_single'])end
end)
if cfg.table then
 taps[#taps+1]=mem:install_read_tap(0x9f1a,0x9f9d,'budget-lower-admission-data',function(a)
  return cfg.table[a-0x9f1a+1]
 end)
end
if cfg.profiles then
 taps[#taps+1]=mem:install_read_tap(0x9b2d,0x9b2d,'budget-cached-profile-data',function()
  if frames>800 then return cfg.profiles[mem:read_u8(0x9609)//24+1]end
 end)
end
local function json(v)
 if type(v)=='number'or type(v)=='boolean'then return tostring(v)end
 if type(v)=='string'then return string.format('%q',v)end
 local t={};for k,x in pairs(v)do t[#t+1]=string.format('%q:',k)..json(x)end
 return'{'..table.concat(t,',')..'}'
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if frames>900 and mem:read_u8(0x9669)~=0 then
  local key=mem:read_u8(0x9eaf)..'/'..((mem:read_u8(0x9ead)&15)+mem:read_u8(0x9eae))
  caps[key]=(caps[key]or 0)+1
 end
end)
emu.register_stop(function()
 finish_ship()
 if beam_trace then beam_trace:close()end
 local f=assert(io.open('motion-budget.json','w'))
 f:write(json({ship_video=video,frames=frames,nested=nested,completed=completed,function_max_us=maxima,
  function_total_us=totals,function_counts=counts,effective_bullet_center_caps=caps,pending=#pending}));f:close()
end)
dofile(assert(os.getenv('GYRUSS_BUDGET_GAMEPLAY')))
