-- Real-input survival play; optional declared no-hit/no-fire density fixture.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program

-- Support current five-byte scores and preserved source-built six-digit controls.
local wide_score=mem:read_u16(0x06c1)==0x9b30
local function score_addr(p)return wide_score and(0x9b30+p*5)or(0x9663+p*3)end

local subcpu=m.devices[':sub'];local sub=subcpu.spaces.program
local dev=dofile(assert(os.getenv('GYRUSS_DEV_CONTROLS')))({keyboard=false})
local escape=os.getenv('GYRUSS_SURVIVAL_ESCAPE')=='1'
local target=tonumber(os.getenv('GYRUSS_SURVIVAL_STAGE')or '7')
local sys=m.ioport.ports[':SYSTEM'].fields;local p=m.ioport.ports[':P1'].fields
m.ioport.ports[':DSW2'].fields['Lives'].user_value=0
m.ioport.ports[':DSW2'].fields['Difficulty'].user_value=tonumber(os.getenv('GYRUSS_SURVIVAL_DIP')or '0')
local f=0;local taps={};local errors={};local nmi=nil;local started=false;local requested=false
local r={frames=0,seed_events=0,cohorts=0,center_attacks_during_entries=0,max_primary=0,max_background=0,max_targets=0,
 max_settled_attackers=0,max_resumed_attackers=0,max_resumed_last_three=0,
 max_nmi_us=0,nested_nmi=0,resets=0,deaths=0,awards=0,award_packets=0,round_checks=0,vector_writes_after_boot=0,
 max_raw_buckets={0,0,0,0},queue_builds=0,queue_truncations=0,min_stack=65535,snapshots=0,errors=errors}
local booted=false;local captures={};local award_active=false;local award_stage=nil;local seed_frame=nil;local cleared_frame=nil
local phase='start';local natural_chance=false;local natural_next=false;local full_frame=nil;local hit_applied=false
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function tap(space,device,a,fn)taps[#taps+1]=space:install_read_tap(a,a,'survival-observer-'..a,function()local pc=device.state.PC.value;if pc==a or pc==a+1 then fn()end end)end
local function count(a,b,stride,exact)local n=0;for p=a,b,stride do local v=mem:read_u8(p);if exact and v==255 or not exact and v~=0 then n=n+1 end end;return n end
local function score()local n=0;for k=0,2 do local v=mem:read_u8(score_addr(0)+k);n=n+((v>>4)*10+(v&15))*100^k end;return n end
local function snapshot(key)if not captures[key]then captures[key]=true;m.video:snapshot();r.snapshots=r.snapshots+1 end end
tap(mem,cpu,0x0103,function()booted=true;if nmi then r.nested_nmi=r.nested_nmi+1 end;nmi=emu.time()end)
tap(mem,cpu,0x01a8,function()if nmi then local dt=(emu.time()-nmi)*1000000;if dt>r.max_nmi_us then r.max_nmi_us=dt;r.slowest={f,mem:read_u8(0x9609),mem:read_u8(0x942c),mem:read_u8(0x9601)}end;nmi=nil end end)
tap(mem,cpu,0x04ea,function()if started then r.resets=r.resets+1;fail('unexpected reset')end end)
tap(mem,cpu,0x0db9,function()if started then r.round_checks=r.round_checks+1 end end)
tap(mem,cpu,0x39f7,function()if mem:read_u8(0x9669)~=0 then r.seed_events=r.seed_events+1;seed_frame=f end end)
tap(mem,cpu,0x3581,function()
 if mem:read_u8(0x961f)==1 and mem:read_u8(0x9478)==0 and cpu.state.IX.value==0x9030 then
  r.cohorts=r.cohorts+1;if mem:read_u8(0x91fe)~=6 then fail('entry count differs from six')end
 end
end)
tap(mem,cpu,0x32ee,function()
 if mem:read_u8(0x961f)==1 and mem:read_u8(0x9601)~=0 then
  local a=cpu.state.HL.value
  local private=a>=0x9e00 and a<0x9e00+16*mem:read_u8(0x9eae) and a%16==0 and a<0x9e20
  if a~=0x9010 and a~=0x9020 and not private then fail('center attack outside reserved pool')end
  r.center_attacks_during_entries=r.center_attacks_during_entries+1
 end
end)
tap(mem,cpu,0x50d9,function()
 if mem:read_u8(0x961f)==1 then r.awards=r.awards+1;award_active=true;award_stage=mem:read_u8(0x9609);r.score_before_award=score();cleared_frame=f end
end)
tap(mem,cpu,0x0038,function()
 local ret=mem:read_u16(cpu.state.SP.value)
 if ret==0x50e5 then r.award_packets=r.award_packets+1;if cpu.state.DE.value~=0x0406 then fail('wrong survival score packet')end end
end)
taps[#taps+1]=mem:install_write_tap(0x9c00,0x9dff,'survival-vector-ownership',function(a,d)if booted then r.vector_writes_after_boot=r.vector_writes_after_boot+1;fail(string.format('vector overwrite %04X PC%04X',a,cpu.state.PC.value))end end)
taps[#taps+1]=mem:install_write_tap(0x9e00,0x9fff,'survival-stack-watermark',function(a,d)if booted then r.min_stack=math.min(r.min_stack,a)end end)
taps[#taps+1]=mem:install_write_tap(0x9000,0x9000,'survival-death',function(a,d)
 if started and d==0xf0 and mem:read_u8(a)==255 then
  if escape and not hit_applied and mem:read_u8(0x9609)==target-1 then return 255 end
  r.deaths=r.deaths+1
 end
end)
taps[#taps+1]=mem:install_write_tap(0x9010,0x92e0,'survival-escape-enemy-hits',function(a,d)
 if escape and not hit_applied and a%16==0 and d==0xf0 and mem:read_u8(a)==255 and mem:read_u8(0x9609)==target-1 then return 255 end
end)
local function buckets(base)
 if not started or mem:read_u8(0x9609)~=target-1 then return end
 r.queue_builds=r.queue_builds+1
 for i,cap in ipairs({23,41,41,23})do local n=sub:read_u8(base+(i-1)*64);r.max_raw_buckets[i]=math.max(r.max_raw_buckets[i],n)
  if n>63 then fail('raw queue bucket overflow')end;if n>cap then r.queue_truncations=r.queue_truncations+1 end
 end
end
tap(sub,subcpu,0xf135,function()buckets(0x6400)end);tap(sub,subcpu,0xf202,function()buckets(0x6500)end)
local function report()
 r.frames=f;r.escape_fixture=escape;r.target_stage=target;r.chance_after_clear=natural_chance;r.next_regular_after_clear=natural_next
 r.passed=#errors==0 and r.nested_nmi==0 and r.resets==0 and r.max_nmi_us<1000000/60.606 and r.seed_events>=1 and r.cohorts>=4 and r.center_attacks_during_entries>0 and r.awards==1 and r.award_packets==10 and natural_chance and natural_next and r.round_checks>0
 if escape then r.passed=r.passed and r.max_targets==36 and hit_applied end
 local function enc(v)if type(v)=='table'then local a={};if #v>0 then for _,x in ipairs(v)do a[#a+1]=enc(x)end;return '['..table.concat(a,',')..']'end;for k,x in pairs(v)do a[#a+1]=string.format('%q',k)..':'..enc(x)end;return '{'..table.concat(a,',')..'}'elseif type(v)=='string'then return string.format('%q',v)else return tostring(v)end end
 local file=assert(io.open('survival-live.json','w'));file:write(enc(r));file:close()
end
emu.register_frame_done(function()
 assert(taps and dev.taps);f=f+1
 if f==600 then sys['Coin 1']:set_value(1)elseif f==606 then sys['Coin 1']:set_value(0)elseif f==640 then sys['1 Player Start']:set_value(1)elseif f==646 then sys['1 Player Start']:set_value(0)end
 p['P1 Left']:set_value(f%160<80 and 1 or 0);p['P1 Right']:set_value(f%160>=80 and 1 or 0)
 p['P1 Button 1']:set_value(not escape and f%6<3 and 1 or 0)
 if not requested and mem:read_u8(0x9000)==255 and mem:read_u8(0x942c)==7 and mem:read_u8(0x9669)~=0 then dev.request(target);requested=true end
 local stage=mem:read_u8(0x9609)
 if stage==target-1 and mem:read_u8(0x942b)==3 and mem:read_u8(0x9669)~=0 then
  started=true;local primary=count(0x9010,0x90a0,16)+count(0x9e00,0x9e10,16);local background=count(0x90b0,0x92e0,16,true)
  local total=background+count(0x9e00,0x9e10,16,true)
  for a=0x9010,0x90a0,16 do if mem:read_u8(a)==255 and mem:read_u8(a+9)<36 and mem:read_u8(a+10)~=7 and mem:read_u8(a+10)~=8 and not(a==0x90a0 and mem:read_u8(0x915e)~=0)then total=total+1 end end
  r.max_primary=math.max(r.max_primary,primary);r.max_background=math.max(r.max_background,background);r.max_targets=math.max(r.max_targets,total)
  -- Exclude orbs, explosions and parked views. Only sample actual combat
  -- after the entry barrier, with the ship live and this player's wave active.
  if mem:read_u8(0x942c)==7 and mem:read_u8(0x9000)==255 and mem:read_u8(0x9601)==0 and mem:read_u8(0x961f)==1 then
   local airborne=total-background
   r.max_settled_attackers=math.max(r.max_settled_attackers,airborne)
   if mem:read_u8(0x961d)&128~=0 then
    r.max_resumed_attackers=math.max(r.max_resumed_attackers,airborne)
    if total<=3 then r.max_resumed_last_three=math.max(r.max_resumed_last_three,airborne)end
   end
  end
  if total>36 or primary>12 then fail('pool population overflow')end
  if seed_frame and f-seed_frame==8 then snapshot('three-rings')end
  if r.cohorts>0 and mem:read_u8(0x9010)==255 and f%120==0 then snapshot('concurrent-attacks')end
  if escape and not full_frame and r.cohorts==4 and mem:read_u8(0x9601)==0 and total==36 then full_frame=f;snapshot('all-escaped')end
  if escape and full_frame and f-full_frame>120 and not hit_applied then
   -- Declared collision fixture after retaining all36 targets. Native hit,
   -- explosion, population, queue, completion and next-stage paths run normally.
   hit_applied=true
   for a=0x90b0,0x92e0,16 do if mem:read_u8(a)==255 then mem:write_u8(a,0xf0)end end
   for a=0x9e00,0x9e10,16 do if mem:read_u8(a)==255 then mem:write_u8(a,0xf0)end end
   for a=0x9010,0x90a0,16 do if mem:read_u8(a)==255 then mem:write_u8(a,0xf0)end end
   hit_applied=true
  end
 end
 if cleared_frame then
  if stage==target and mem:read_u8(0x91ae)~=0 then natural_chance=true;if mem:read_u8(0x961f)~=0 then fail('survival leaked into chance')end end
  if stage==target+1 and mem:read_u8(0x942c)==7 then natural_next=true;if mem:read_u8(0x961f)~=0 then fail('survival leaked into next regular')end end
 end
 if natural_next or #errors>0 or f>=24000 then report();m:exit();return end
 if f%600==0 then report()end
end)
