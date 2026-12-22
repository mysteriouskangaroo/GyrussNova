-- Declared RAM/PC fixtures. Compare complete sped actor updates with native
-- updates at the same logical time; native vector values never change.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_MOTION_CONFIG')))
local fast_clock=cfg.flight and mem:read_u16(0x233a)==0xa6a3
local frame_clock=fast_clock and 0xa6a3 or 0x4f80
local actor_entry=(cfg.native or cfg.flight) and 0x4905 or 0x2518
local frames,checks,paths,samples=0,0,0,0;local phase='boot';local errors={};local record,view=0x9010,0x9810
local function rb(a)return mem:read_u8(a)end
local function wb(a,v)mem:write_u8(a,v)end
local function check(v,s)checks=checks+1;if not v then error(phase..': '..s)end end
local function invoke(pc,af,bc)
 wb(0xc180,0);wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=pc
 if af then cpu.state.AF.value=af end;if bc then cpu.state.BC.value=bc end
 coroutine.yield()
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,string.format('return from%04X PC%04X SP%04X',pc,cpu.state.PC.value,cpu.state.SP.value))
end
local function clear()
 for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then wb(a,0)end end
 for a=0x9e00,0x9eaf do wb(a,0)end
 for a=0x9500,0x953f do wb(a,255)end
 wb(0x9000,255);wb(0x9001,64);wb(0x9669,1);wb(0x942b,3);wb(0x942c,7)
 wb(0x9605,20);wb(0x939e,0);wb(0x9eaf,10)
end
local function state()
 local r={};for a=record,record+15 do r[#r+1]=rb(a)end
 for a=view,view+7 do r[#r+1]=rb(a)end;return r
end
local function load(r)
 for i=1,16 do wb(record+i-1,r[i])end;for i=17,24 do wb(view+i-17,r[i])end
 cpu.state.IX.value=record;cpu.state.IY.value=view
end
local function same(a,b)
 for i=1,24 do check(a[i]==b[i],string.format('state byte%d got%02X native%02X sample%d',i,a[i],b[i],samples))end
end
local function native_ticks(n,start)
 --31 bytes below9FC8, separate from the fixture stack. No shipping patch.
 local code={0x79,0x32,0x00,0x94,0xc5,0xdd,0x7e,0x00,0xfe,0xfe,0x38,0x0e,0x3c,0x28,0x05,
             0xcd,0x2a,0x25,0x18,0x06,0xdd,0x7e,0x0a,0xcd,0x40,0x25,
             0xc1,0x0c,0x10,0xe2,0xc9}
 for i,v in ipairs(code)do wb(0x9fa7+i,v)end
 invoke(0x9fa8,0,n*256+start)
end
-- The single-pass engine clocks only FF waits and scripted flight.
-- Replay its constituent steps through the ordinary state handlers.
-- Use a non-paint phase for the intermediate position and the actual
-- display phase for the final one. Compare all 24 bytes, including art.
local function flight_reference(r,n,frame)
 if r[1]~=255 or r[11]>1 then n=1 end
 for step=1,n-1 do
  if r[11]==1 and r[8]==0 then
   local base=mem:read_u16(0x577e+2*(r[6]&127))
   if rb(base+2*r[7])>=254 then break end -- terminator owns the last step
  end
  local quiet=(r[16]+1)%256
  wb(0x9e40,quiet);wb(0x9e41,1)
  native_ticks(1,quiet)
  wb(0x9e41,0);wb(0x9e40,frame)
  cpu.state.IX.value=record;cpu.state.IY.value=view
  r=state()
 end
 native_ticks(1,frame)
end
local function run_path(c)
 local slot=c.slot or 0
 record=slot<10 and 0x9010+slot*16 or 0x9e00+(slot-10)*16
 view=slot<10 and 0x9810+slot*8 or 0x9e80+(slot-10)*8
 clear();wb(0x9b2d,c.profile);wb(0x91ae,c.chance and 51 or 0)
 wb(0x960d,c.art or 0);wb(0x960b,c.stage or 0);wb(0x960a,c.difficulty or 5);wb(0x9478,0)
 wb(0x9010,c.activity or 255);wb(0x9011,c.heading or 64)
 wb(0x9012,0x79);wb(0x9013,0xb3);wb(0x9014,c.source or 0)
 wb(0x9015,c.route or 0);wb(0x9016,0);wb(0x9017,c.timer or 0)
 wb(0x9018,c.wait or 1);wb(0x9019,c.identity or 0);wb(0x901a,c.state or 1)
 wb(0x901b,c.turn or 0);wb(0x901c,64);wb(0x901d,64);wb(0x901f,0)
 wb(0x9810,c.radius or 255);wb(0x9813,c.angle or 0)
 -- Seed the identical native record above, then move it to any of13 views.
 if slot~=0 then
  local actor,picture={},{}
  for i=0,15 do actor[i]=rb(0x9010+i)end;for i=0,7 do picture[i]=rb(0x9810+i)end
  for i=0,15 do wb(record+i,actor[i])end;for i=0,7 do wb(view+i,picture[i])end
 end
 local actual,reference=state(),state()
 local entry=(c.profile&3)+4;local enemy=((c.profile>>2)&3)+4;local bonus=(c.profile>>6)+4
 local ended=false
 for f=0,c.maximum or 500 do
  phase=c.key..'/frame'..f
  load(actual);wb(0x9400,f%256);invoke(frame_clock)
  local routeclock=c.chance or actual[11]==0 or actual[11]==1 or actual[11]==4 or actual[11]==6
  local rate=routeclock and(entry*(c.chance and bonus or 4))or(enemy*4)
  -- Clock allocation is independent; read the scheduled start only for phase
  -- verification below, never for the number of ticks in the reference.
  local p=routeclock and 0x9e42 or 0x9e46
  -- Reverse the known remainder transition to recover the previous fraction.
  local expected_count=((rb(p)-rate)%16+rate)//16
  local n=rb(p+1)
  if fast_clock then
   expected_count=((f+1)*entry)//4-(f*entry)//4
   n=rb(0x9e43)
  end
  check(n==expected_count and n>=1 and n<=3,'native tick budget')
  local start=rb(p+3)+1;start=start%256
  if not cfg.flight and rate==16 then check(start==f%256,'100 percent keeps native AI phase')end
  load(actual);wb(0x922e,0);invoke(actor_entry);actual=state()
  check(rb(0x922e)==1,'count routed actor once per real frame')
  check(rb(0x9400)==f%256 and rb(0x9e41)==0,'restore global frame/subtick state')
  load(reference);wb(0x922e,1)
  if cfg.triple and c.chance and reference[11]==4 then
   -- Replay the unbatched Chance exit vector. The last step goes
   -- through the actual fire, paint and retirement checks.
   for step=1,n-1 do invoke(0x4f11)end
   wb(0x9e43,1);native_ticks(1,f%256);wb(0x9e43,n)
  elseif cfg.flight then flight_reference(reference,n,f%256)
  elseif cfg.attack and not routeclock then native_ticks(1,f%256)
  else native_ticks(n,start) end
  reference=state()
  samples=samples+1;same(actual,reference)
  if c.route_case and actual[11]~=0 and actual[11]~=1 then ended=true;break end
  if actual[1]<254 then ended=true;break end
 end
 if c.route_case then check(ended,'complete route must reach its native terminator')end
 paths=paths+1
end
local co=coroutine.create(function()
 wb(0xc180,0);m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 phase='all-native-vector-words'
 for i,v in ipairs(cfg.vectors)do check(mem:read_u16(0x9bfe+2*i)==v,'vectors must be100 percent')end
 if fast_clock then
  phase='formation-frame-clock'
  clear()
  wb(0x9e47,0x55)
  local quarters=0
  for i=0,47 do
   local speed=(i//5)%3
   wb(0x9400,(252+i)%256)
   wb(0x91ae,i%2)
   wb(0x9b2d,0x30+speed)
   invoke(0x2339)
   quarters=quarters+speed
   check(rb(0x9e40)==(252+i)%256,'real firing frame')
   check(rb(0x9e43)==1+quarters//4 and rb(0x9e42)==64*(quarters%4),'quarter-step carry')
   check(rb(0x9e47)==0x55,'unused independent clock')
   quarters=quarters%4
  end
 end
 phase='all-rate-combinations'
 for entry=0,2 do for enemy=0,2 do for bonus=0,3 do for _,chance in ipairs({false,true})do
  clear();wb(0x9b2d,entry+4*enemy+64*bonus);wb(0x91ae,chance and 51 or 0)
  local totals={0,0}
  for f=0,63 do
   wb(0x9400,f);invoke(0x4f80)
   for i,spec in ipairs({{0x9e42,(entry+4)*(chance and bonus+4 or 4)},{0x9e46,(enemy+4)*4}})do
    local p,rate=spec[1],spec[2];local prev=totals[i];totals[i]=((f+1)*rate)//16
    check(rb(p+1)==totals[i]-prev,'exact speed ratio, including multiplied bonus')
    check(rb(p)==((f+1)*rate)%16,'fractional clock carry')
    if rate==16 then check(rb(p+2)==f,'native phase at100 percent')
    else check(rb(p+2)==totals[i]%256 and rb(p+3)==prev%256,'continuous faster AI phase')end
   end
  end
 end end end end
 -- Check independent motion against vector DATA, without replaying the handler.
 if cfg.attack then
  for speed=0,2 do
   clear();wb(0x9b2d,speed*4);wb(0x960a,5)
   local base=mem:read_u16(0x44a2+2*5)
   for f=0,31 do
    phase='curve/'..speed..'/'..f
    wb(0x9400,f);invoke(frame_clock)
    local n=1+((f+1)*speed)//4-(f*speed)//4
    local dir=(f//4)%2
    local heading=(f*31+15)%256
    local turn=(heading+(1-2*dir)*2*n)%256
    local q=(turn+4)%256
    local offset=(q>>2)&62
    local da=mem:read_u16(base+offset)
    local dr=mem:read_u16(base+offset+(q<64 and 48 or -16))
    load({255,heading,121,179,0,128,0,dir,0,0,10,0,64,64,0,0,145,0,0,107,0,0,0,0})
    wb(0x922e,0);invoke(actor_entry)
    check(rb(record+5)==128-n and rb(record+1)==turn,'turn distance and timer')
    check(rb(view+3)*256+rb(record+2)==(0x6b79+n*da)%65536,'fixed-point angle')
    check(rb(view)*256+rb(record+3)==(0x91b3+n*dr)%65536,'fixed-point radius')
    check(rb(0x922e)==1 and rb(0x9400)==f,'one dispatch at real phase')
    phase='orbit/'..speed..'/'..f
    local shape=f%3
    load({254,0,0,0,0,0,0,shape,24,0,8,0,0,0,0,0,112,0,0,65,0,0,0,0})
    invoke(actor_entry)
    check(rb(record+8)==24-n and rb(record+7)==shape,'orbit duration and shape')
    check(rb(view+3)==65+(shape-1)*n,'orbit angle')
    wb(record+8,1);invoke(actor_entry)
    check(rb(record+10)==9 and rb(record+8)==0,'exit orbit without timer wrap')
   end
  end
 end
 for _,c in ipairs(cfg.cases)do run_path(c)end
 phase='one-fire-opportunity-per-real-frame'
 clear();record=0x9010;view=0x9810;wb(0x9b2d,cfg.native and 0 or 2)
 local shots,expected=0,0
 local gate=mem:read_u8(0x26e9)==0x3a and 0x0bc8 or 0x2bb6
 local fire=mem:install_read_tap(gate,gate,'real-frame-firing-input',function()
  local pc=cpu.state.PC.value;if pc==gate or pc==gate+1 then
   shots=shots+1;check(cpu.state.AF.value>>8==expected,'shot sees actual frame')
  end
 end)
 for f=0,127 do
  expected=f;wb(0x9400,f);invoke(frame_clock)
  wb(record,255);wb(record+4,0);wb(record+10,1);wb(record+7,200);wb(record+1,64)
  cpu.state.IX.value=record;cpu.state.IY.value=view
  local before=shots;invoke(actor_entry);check(shots-before==1,'speed must not multiply firing opportunities')
 end
 if cfg.attack then
  phase='independent-real-frame-fire'
  wb(0x9b2d,8)
  for f=0,127 do
   expected=f;wb(0x9400,f);invoke(frame_clock)
   load({255,64,0,0,0,128,0,0,0,0,10,0,64,64,0,0,145,0,0,67,0,0,0,0})
   local before=shots;invoke(actor_entry)
   check(shots-before==1,'one independent fire check even on a double step')
  end
 end
 fire:remove()
 phase='done'
end)
emu.register_frame_done(function()
 frames=frames+1;if frames<700 then return end
 local ok,e=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(e)end
 if not ok or coroutine.status(co)=='dead'then
  local f=assert(io.open('motion-clock.json','w'));f:write(string.format('{"passed":%s,"phase":%q,"frames":%d,"paths":%d,"samples":%d,"checks":%d,"errors":[',tostring(ok and phase=='done'),phase,frames,paths,samples,checks))
  for i,s in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',s))end
  f:write(']}');f:close();m:exit()
 end
end)
