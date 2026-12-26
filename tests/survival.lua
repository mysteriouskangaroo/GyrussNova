-- Declared mapped-RAM fixtures; every behavior call executes the packaged ROM.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program

-- Support current five-byte scores and preserved source-built six-digit controls.
local wide_score=mem:read_u16(0x06c1)==0x9b30
local function score_addr(p)return wide_score and(0x9b30+p*5)or(0x9663+p*3)end

local cfg=dofile(assert(os.getenv('GYRUSS_SURVIVAL_CONFIG')))
local frames,checks,commits=0,0,0;local errors={};local phase='boot';local taps={}
local function check(ok,s)checks=checks+1;if not ok then error(s)end end
local commit_mode=false
local function tap(a,fn)taps[#taps+1]=mem:install_read_tap(a,a,'survival-'..a,function()local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end end)end
tap(0x05f4,function()if commit_mode then cpu.state.PC.value=0x9fa0;cpu.state.SP.value=0x9ff2;commits=commits+1 end end)
local function invoke(a)
 mem:write_u8(0xc000,0);mem:write_u8(0xc180,0)
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=a;coroutine.yield()
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,string.format('return PC%04X SP%04X from%04X',cpu.state.PC.value,cpu.state.SP.value,a))
end
local function clear()
 for a=0x9e00,0x9eaf do mem:write_u8(a,0)end
 mem:write_u8(0x9ead,1) -- Entry fixture admits the one reserved native slot.
 if wide_score then for a=0x9b30,0x9b39 do mem:write_u8(a,0)end end
 for a=0x9000,0x99ff do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
 for a=0x9b00,0x9b2f do mem:write_u8(a,0)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9669,1);mem:write_u8(0x9000,255);mem:write_u8(0x942b,3);mem:write_u8(0x942c,7)
end
-- Independent canonical source-built table, not the candidate's coordinates.
local function coords(id)
 local p=cfg.native_positions[id+1];return p[1],p[2]
end
local co=coroutine.create(function()
 phase='cold-vector-expansion'
 for i,v in ipairs(cfg.words)do check(mem:read_u16(0x9c00+(i-1)*2)==v,'expanded word '..i)end
 phase='all-stage-eligibility'
 for stage=0,255 do
  clear();mem:write_u8(0x9609,stage);mem:write_u8(0x960b,stage%24);mem:write_u8(0x9602,1);mem:write_u8(0x960a,7)
  invoke(0x5052);check(mem:read_u8(0x961f)==((stage>=4 and stage%4==2)and 1 or 0),'stage predicate '..stage)
  check((cpu.state.AF.value>>8)==7,'parameter index replay')
 end
 phase='no-early-survival-creation'
 for _,state in ipairs({5,6,7,20})do
  clear();mem:write_u8(0x9609,6);mem:write_u8(0x960b,6);mem:write_u8(0x942c,state)
  for a=0x9860,0x98ef do mem:write_u8(a,0xa5)end
  invoke(0x5052)
  check(mem:read_u8(0x961f)==1 and mem:read_u8(0x9602)==0,'parameter refresh created survival enemies')
  for id=0,35 do check(mem:read_u8(0x90b0+id*16)==0,'early live target')end
  for a=0x9860,0x98ef do check(mem:read_u8(a)==0xa5,'early output write')end
 end
 phase='native-vector-arithmetic'
 for i=0,7 do for heading=0,255 do
  mem:write_u8(0x9011,heading);mem:write_u8(0x9012,0x79);mem:write_u8(0x9013,0xb3)
  mem:write_u8(0x9813,0x6b);mem:write_u8(0x9810,0x91)
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810;cpu.state.HL.value=0x9c00+i*64
  local q=(heading+4)%256;local offset=(q>>2)&62
  local function signed(index)local v=cfg.words[i*32+index//2+1];return v>=32768 and v-65536 or v end
  local angular=signed(offset)*2;local radial=signed(offset+(q<64 and 48 or -16))*2
  invoke(0x4f37)
  check(mem:read_u8(0x9813)*256+mem:read_u8(0x9012)==(0x6b79+angular)%65536,'angular arithmetic')
  check(mem:read_u8(0x9810)*256+mem:read_u8(0x9013)==(0x91b3+radial)%65536,'radial arithmetic')
 end end
 phase='first-full-ring-and-concurrent-entries'
 for _,stage in ipairs({6,10,14,18,22,26,254})do
  clear();mem:write_u8(0x9609,stage);mem:write_u8(0x960b,stage%24);mem:write_u8(0x9601,36);mem:write_u8(0x9475,20)
  for a=0x90be,0x92ee,16 do mem:write_u8(a,0x5a)end
  invoke(0x5052)
  check(mem:read_u8(0x9602)==0,'eligibility must not seed during old-wave cleanup')
  invoke(0x5139)
  check(mem:read_u8(0x9602)==12,'twelve identities reserved')
  check(mem:read_u8(0x960d)==0 and mem:read_u8(0x913e)==0x5a,'seed frame altered cohort state/global tail')
  for id=0,11 do
   local a=0x90b0+id*16;local s=0x9860+id*4;local angle,radius=coords(id)
   check(mem:read_u8(a)==255 and mem:read_u8(a+9)==id,'real seeded target')
   check(mem:read_u8(a+12)==angle and mem:read_u8(a+13)==radius,'canonical compact seed position')
   check(mem:read_u8(s+3)==(angle+20)%256 and mem:read_u8(s)==radius,'seed output ring')
   local bearing=(angle+20+8)%256;local art=cfg.parked_art[((bearing>>4)&7)+1]
   local attribute=art[3]~(bearing>=128 and 192 or 0)
   local green=mem:read_u8(0x9780+2*id)==0x81
   local tint=green and 9 or cfg.parked_colors[(id>>2)+1]
   check(mem:read_u8(s+1)==art[1]and mem:read_u8(s+2)==(attribute+tint)%256,'initial sprite pose and armor tint')
   check(mem:read_u8(a+14)==(id==11 and 0 or 0x5a),'global tail/initial candidate reset')
  end
  mem:write_u8(0x9605,12);mem:write_u8(0x924e,0) -- Ownership sentinel above is not a pending orb request.
  for batch=0,3 do
   invoke(0x3530)
   check(mem:read_u8(0x960d)==batch+1 and mem:read_u8(0x91fe)==6,'four six-target cohorts')
   local saved={}
   for j=0,5 do
    local a=0x9030+j*16;local id=12+batch*6+j;local angle,radius=coords(id)
    check(mem:read_u8(a)==255 and mem:read_u8(a+9)==id,'unique incoming identity')
    check(mem:read_u8(a+12)==angle and mem:read_u8(a+13)==radius,'native compact center destination')
    saved[j+1]={};for k=0,13 do saved[j+1][k+1]=mem:read_u8(a+k)end
   end
   if batch==0 then
    for attempt=0,15 do
     mem:write_u8(0x921e,1);mem:write_u8(0x90fe,0);mem:write_u8(0x916e,attempt)
     invoke(0x5080)
    end
    local count=0;for a=0x9010,0x9020,16 do if mem:read_u8(a)==255 then count=count+1 end end
    check(count==1,'one native center attack coexists with six entries')
    for j=0,5 do for k=0,13 do check(mem:read_u8(0x9030+j*16+k)==saved[j+1][k+1],'center attack overwrote cohort')end end
   end
   for j=0,5 do cpu.state.IX.value=0x9030+j*16;cpu.state.IY.value=0x9820+j*8;invoke(0x27a4)end
   invoke(0x35ca);check(mem:read_u8(0x902e)==0,'cohort barrier must ignore the center attacker')
  end
  mem:write_u8(0x903e,0)
  invoke(0x3530);check(mem:read_u8(0x9601)==0 and mem:read_u8(0x9602)==36,'entry completion without a fifth cohort')
  local targets=0
  for a=0x90b0,0x92e0,16 do if mem:read_u8(a)==255 then targets=targets+1 end end
  for a=0x9010,0x9020,16 do if mem:read_u8(a)==255 then targets=targets+1 end end
  check(targets==36,'all escaped targets retained exactly once')
 end
 phase='reserved-center-slot-during-entry'
 for first_group=0,7 do
  clear();mem:write_u8(0x9609,6);mem:write_u8(0x960b,6);invoke(0x5052);invoke(0x5139)
  mem:write_u8(0x9601,6);mem:write_u8(0x9605,12);mem:write_u8(0x960d,1)
  mem:write_u8(0x90fe,255);mem:write_u8(0x912e,0);mem:write_u8(0x921e,0);mem:write_u8(0x916e,first_group)
  local allocated=false
  for attempt=1,8 do
   invoke(0x5122)
   if mem:read_u8(0x9010)==255 then allocated=true;break end
  end
  check(allocated,'free center slot did not attack within eight candidate scans')
  local group=mem:read_u8(0x916e);local burst=mem:read_u8(0x921e)
  for i=1,8 do invoke(0x5122)end
  check(mem:read_u8(0x916e)==group and mem:read_u8(0x921e)==burst,'busy center slot kept scanning')
  for a=0x9020,0x9090,16 do check(mem:read_u8(a)==0,'second ordinary attacker allocated')end
 end
 phase='settled-survival-orb-priority'
 clear();mem:write_u8(0x9609,6);mem:write_u8(0x960b,6);mem:write_u8(0x960a,6)
 invoke(0x2e5d);invoke(0x5139)
 mem:write_u8(0x9605,12);mem:write_u8(0x924e,1)
 mem:write_u8(0x9010,255) -- An existing attacker cannot stall a free orb group.
 invoke(0x5080)
 check(mem:read_u8(0x924e)==0 and mem:read_u8(0x9070)~=0 and mem:read_u8(0x9090)~=0,'settled wave orb priority')
 check(mem:read_u8(0x9010)==255 and mem:read_u8(0x9020)==0,'orb release must not launch an attacker')
 -- When the special records are busy, only the first five native slots
 -- are available to the ordinary fallback. The pending group survives.
 mem:write_u8(0x924e,1)
 for i=1,32 do invoke(0x5080)end
 check(mem:read_u8(0x9020)==255 and mem:read_u8(0x9060)==0 and mem:read_u8(0x924e)==1,'orb-busy fallback respects reserved slots')
 phase='cohort-score-isolation'
 for _,mode in ipairs({0,1})do for _,a in ipairs({0x9010,0x9020,0x9030,0x9080})do for attribute=0,255 do
  clear();mem:write_u8(0x961f,mode);mem:write_u8(0x9601,1);mem:write_u8(0x9605,5);mem:write_u8(0x91fe,2)
  cpu.state.IX.value=a;cpu.state.IY.value=0x9810+(a-0x9010)//2;mem:write_u8(cpu.state.IY.value+2,attribute)
  invoke(0x2a4b)
  check(mem:read_u8(0x91fe)==((attribute==0x48 or attribute==0x88 or mode==1 and a<0x9030)and 2 or 1),'center kill changed incoming formation bonus count')
 end end end
 phase='per-player-ring-restore-and-transition'
 for _,side in ipairs({0,1})do
  clear();mem:write_u8(0x9609,6);mem:write_u8(0x960b,6);mem:write_u8(0x9602,36)
  mem:write_u8(0x9458,1);mem:write_u8(0x9662,side);mem:write_u8(0x942c,6)
  for id=0,35 do local a=0x90b0+id*16;mem:write_u8(a,(id%3==0)and 255 or 0);mem:write_u8(a+9,id);mem:write_u8(a+12,99);mem:write_u8(a+13,99)end
  invoke(0x5052)
  for id=0,35 do local a=0x90b0+id*16;local angle,radius=coords(id)
   check(mem:read_u8(a+12)==angle and mem:read_u8(a+13)==radius,'per-player ring restore')
   check(mem:read_u8(a)==((id%3==0)and 255 or 0)and mem:read_u8(a+9)==id,'restore resurrected or renamed enemy')
  end
  mem:write_u8(0x9610,19);cpu.state.AF.value=0;invoke(0x517c)
  check(mem:read_u8(0x9610)==0,'fresh-stage native clear preserved')
  invoke(0x5152);check(mem:read_u8(0x961f)==0,'chance clears survival flag')
 end
 phase='last-enemy-deathless-award'
 for player=0,1 do for _,mode in ipairs({0,1})do for death=0,255 do
  clear();mem:write_u8(0x961f,mode);mem:write_u8(0x961d,death);mem:write_u8(0x9662,player)
  mem:write_u8(0x9605,1);mem:write_u8(0x9601,0);mem:write_u8(0x961e,6);mem:write_u8(0x935d,2)
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810;mem:write_u8(0x9019,0)
  invoke(0x2a4b)
  local boosted=mode==1 and death<128;local points=boosted and 2500 or 1000;local packets=boosted and 5 or 2
  check(mem:read_u8(0x9811)==(boosted and 0x2e or 0x2b),'last-enemy popup')
  check(mem:read_u8(0x9432)==packets*2,'last-enemy packet count')
  check(mem:read_u8(0x9010)==32,'last-enemy popup lifetime')
  check(mem:read_u8(0x961d)==death and mem:read_u8(0x961e)==6 and mem:read_u8(0x935d)==2,'last-enemy altered death/formation state')
  commit_mode=true
  while mem:read_u8(0x9433)~=mem:read_u8(0x9432)do invoke(0x05f7)end
  commit_mode=false
  local function score(p)local n=0;for k=0,2 do local v=mem:read_u8(score_addr(p)+k);n=n+((v>>4)*10+(v&15))*100^k end;return n end
  check(score(player)==points and score(1-player)==0,'actual last-enemy BCD award/player isolation')
 end end end
 phase='last-enemy-during-player-death'
 for player=0,1 do for _,state in ipairs({0xf0,0xb4,0,0xfe})do
  clear();mem:write_u8(0x961f,1);mem:write_u8(0x961d,0);mem:write_u8(0x9000,state);mem:write_u8(0x9662,player)
  mem:write_u8(0x9605,1);cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
  invoke(0x2a4b)
  check(mem:read_u8(0x9811)==0x2b and mem:read_u8(0x9432)==4,'pending death received clean-wave bonus')
  commit_mode=true
  while mem:read_u8(0x9433)~=mem:read_u8(0x9432)do invoke(0x05f7)end
  commit_mode=false
  check(mem:read_u8(score_addr(player)+1)==0x10,'pending-death actual1000-point BCD commit')
 end end
 phase='completion-score-and-player-isolation'
 for player=0,1 do for _,survival in ipairs({0,1})do
  clear();mem:write_u8(0x961f,survival);mem:write_u8(0x9662,player);mem:write_u8(0x961e,6);mem:write_u8(0x935d,2)
  cpu.state.AF.value=0 -- Native 09C3 completion gate
  invoke(0x50d9);check(mem:read_u8(0x9432)==0,'no wave completion packets')
  commit_mode=true
  while mem:read_u8(0x9433)~=mem:read_u8(0x9432)do invoke(0x05f7)end
  commit_mode=false
  local function score(p)local n=0;for k=0,2 do local v=mem:read_u8(score_addr(p)+k);n=n+((v>>4)*10+(v&15))*100^k end;return n end
  check(score(player)==0 and score(1-player)==0,'no completion points for either player')
  check(mem:read_u8(0x961e)==6 and mem:read_u8(0x935d)==2,'formation bonus progression preserved')
  check(mem:read_u8(0x960c)==255,'native completion state')
 end end
 phase='done'
end)
local function report()
 local f=assert(io.open('result.json','w'));f:write(string.format('{"passed":%s,"phase":%q,"checks":%d,"commits":%d,"errors":[',tostring(#errors==0),phase,checks,commits))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end;f:write(']}');f:close();m:exit()
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1;if frames<700 then return end
 local ok,why=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(why);report();return end
 if coroutine.status(co)=='dead'then report()end
end)
