-- Declared mapped-RAM/CPU-register fixtures execute the exact packaged code.
-- No ROM writes, clock changes or extra memory; none are shipping dependencies.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local subcpu=m.devices[':sub'];local sub=subcpu.spaces.program
local config=dofile(assert(os.getenv('GYRUSS_CAPACITY_CONFIG')))
local cap=config.addresses
local checks,frames,render_cases=0,0,0;local phase='boot';local errors={}
local render_address=nil;local render_result=nil;local render_taps={}
-- Declared test-only table-data substitution. No instruction/ROM patches;
-- exercise values that differ between loops even though shipped defaults match.
local density_variant=nil;local density_override=nil
local density_tap=mem:install_read_tap(cap.CAP_DENSITY_TABLE,cap.CAP_DENSITY_TABLE+131,'density-fixture-table',function(a,d)
 if density_override then
  local offset=(a-cap.CAP_DENSITY_TABLE)%10
  if a>=cap.CAP_DENSITY_TABLE+110 then return end
  if offset==0 then return (density_override[1]+density_override[2])|(density_override[3]<<4)end
  if offset==1 then local n=density_override[1]+density_override[2];return n|(n<<4)end
  if offset==2 then return density_override[1]+density_override[2]end
  return
 end
 if density_variant==nil then return end
 local offset=a-cap.CAP_DENSITY_TABLE
 if offset>=110 then return end
 local loop=math.floor(offset/10);local field=offset%10
 local function total(phase)return ((loop*4+phase)+density_variant)%14 end
 if field==0 then return total(3)|(((loop*4+3+density_variant)%11)<<4)end
 if field==1 then return total(0)|(total(1)<<4)end
 if field==2 then return total(2)end
 return

end)
for _,spec in ipairs({{0xf135,0x6400},{0xf202,0x6500}})do
 render_taps[#render_taps+1]=sub:install_read_tap(spec[1],spec[1],'capacity-render-complete-'..spec[1],function()
  local pc=subcpu.state.PC.value
  if not render_address or(pc~=spec[1]and pc~=spec[1]+1)then return end
  local result={view={},queues={}}
  for i=0,7 do result.view[i+1]=sub:read_u8(render_address+i)end
  for bucket=0,3 do
   local a=spec[2]+bucket*64;local q={}
   for j=1,sub:read_u8(a)do q[#q+1]=sub:read_u8(a+j)end
   result.queues[#result.queues+1]=q
  end
  render_result=result;render_address=nil
  sub:write_u8(0x6701,0) -- Pause the NEXT native IRQ at its ordinary main-ready gate.
 end)
end
local function check(ok,s)checks=checks+1;if not ok then error(phase..': '..s)end end
local function invoke(a)
 mem:write_u8(0xc180,0)
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=a
 coroutine.yield()
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,string.format('main return %04X SP%04X from%04X',cpu.state.PC.value,cpu.state.SP.value,a))
end
local function render(v)
 render_address=v;render_result=nil
 sub:write_u8(0x6701,1);sub:write_u8(0x6702,1);sub:write_u8(0x2000,1)
 for i=1,3 do coroutine.yield();if render_result then break end end
 check(render_result~=nil,string.format('native IRQ renderer completed PC%04X CC%02X flags%02X/%02X req%02X mode%02X',subcpu.state.PC.value,subcpu.state.CC.value,sub:read_u8(0x6701),sub:read_u8(0x6702),sub:read_u8(0x67f6),sub:read_u8(0x67ff)))
 return render_result
end
local function clear()
 for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
 for a=0x9e00,0x9eaf do mem:write_u8(a,0)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(cap.CAP_NATIVE_MAX,0x8a);mem:write_u8(cap.CAP_EXTRA_MAX,2);mem:write_u8(cap.CAP_SHOT_MAX,10)
 mem:write_u8(0x9669,1);mem:write_u8(0x9000,255);mem:write_u8(0x942b,3);mem:write_u8(0x942c,7)
end
local function bootstrap()
 for i=0,255 do check(mem:read_u8(0x9a00+i)==sub:read_u8(0xf800+i),'page1 byte '..i)end
 for i=0,151 do check(mem:read_u8(0x9b68+i)==sub:read_u8(0xf900+i),'page2 byte '..i)end
 for i=0,103 do check(mem:read_u8(0x9eb0+i)==sub:read_u8(0xf998+i),'page2 star byte '..i)end
 for i=0,255 do check(mem:read_u8(0xa600+i)==sub:read_u8(0xfc00+i),'page3 resident byte '..i)end
end
local co=coroutine.create(function()
 phase='self-contained-cold-bootstrap';bootstrap()
 for i=0,131 do check(mem:read_u8(cap.CAP_DENSITY_TABLE+i)==sub:read_u8(0xfd00+i),'cold boot copies immutable density DATA')end
 local boot_total=mem:read_u8(cap.CAP_DENSITY_TABLE)&15
 local boot_code=mem:read_u8(cap.CAP_DENSITY_TABLE+110+boot_total)
 check(mem:read_u8(cap.CAP_NATIVE_MAX)==(boot_code&15)|(mem:read_u8(cap.CAP_DENSITY_TABLE+2)&64),'cold native cache')
 check(mem:read_u8(cap.CAP_EXTRA_MAX)==boot_code>>4 and mem:read_u8(cap.CAP_SHOT_MAX)==mem:read_u8(cap.CAP_DENSITY_TABLE)>>4,'cold private/shot cache')
 mem:write_u8(0xc180,0);sub:write_u8(0x2000,0)
 phase='thirteen-record-population'
 clear()
 for a=0x9010,0x90a0,16 do mem:write_u8(a,254);mem:write_u8(a+10,12)end
 for a=0x9e00,0x9e20,16 do mem:write_u8(a,254);mem:write_u8(a+10,12)end
 invoke(0x2339);check(mem:read_u8(0x922e)==12,'all twelve ordinary records counted once; dedicated asteroid excluded')
 phase='all-extra-slots-shot-and-body-collision'
 for i=0,1 do for _,paired in ipairs({false,true})do
  clear();local a=0x9e00+i*16;local v=0x9e80+i*8
  mem:write_u8(a,255);mem:write_u8(v,80);mem:write_u8(v+3,64)
  cpu.state.HL.value=0x4050;cpu.state.DE.value=paired and 0x0510 or 0x0409
  invoke(paired and 0x5b66 or 0x5b53)
  check(mem:read_u8(a)==0xf0,'extra target hittable '..i)
 end
  clear();local a=0x9e00+i*16;local v=0x9e80+i*8
  mem:write_u8(0x9001,64);mem:write_u8(a,255);mem:write_u8(a+10,3)
  mem:write_u8(v,0x28);mem:write_u8(v+3,64)
  invoke(0x5943);check(mem:read_u8(a)==0xf0 and mem:read_u8(0x9000)==0xf0,'extra body collision '..i)
 end
 phase='routed-order-and-swept-bounds'
 for _,paired in ipairs({false,true})do for _,delta in ipairs({-16,-15,5,6})do
  clear()
  -- An inactive slot, then an angular miss, then two contenders, one
  -- in each pool. A radial miss must still advance to the next angle.
  for _,item in ipairs({{0x9020,0x9818,80,128},{0x90a0,0x9858,80+delta,64},
                        {0x9e00,0x9e80,80,64},{0x9e10,0x9e88,80,64}})do
   mem:write_u8(item[1],255);mem:write_u8(item[2],item[3]);mem:write_u8(item[2]+3,item[4])
  end
  cpu.state.HL.value=0x4050;cpu.state.DE.value=paired and 0x0510 or 0x050b
  invoke(paired and 0x5b66 or 0x5b53)
  local hit=delta>=-15 and delta<=5
  check(mem:read_u8(0x90a0)==(hit and 240 or 255),'swept boundary')
  check(mem:read_u8(0x9e00)==(hit and 255 or 240) and mem:read_u8(0x9e10)==255,'first hit wins')
 end end
 phase='stale-views'
 -- Matching stale views must not hide the next eligible slot. With
 -- 915E set, body contact skips the tenth native slot but still sees
 -- private attackers. Shots always scan all ten native slots.
 for _,body in ipairs({false,true})do
  for _,limited in ipairs({0,1})do
   clear()
   mem:write_u8(0x9001,2)
   mem:write_u8(0x915e,limited)
   for _,item in ipairs({{0x9010,0x9810,0},{0x90a0,0x9858,255},
                         {0x9e00,0x9e80,240},{0x9e10,0x9e88,255}})do
    mem:write_u8(item[1],item[3]);mem:write_u8(item[1]+10,3)
    mem:write_u8(item[2],40);mem:write_u8(item[2]+3,255)
   end
   cpu.state.HL.value=0x0228;cpu.state.DE.value=0x050b
   invoke(body and 0x5943 or 0x5b53)
   local native=not body or limited==0
   check(mem:read_u8(0x9010)==0 and mem:read_u8(0x9e00)==240,'stale record unchanged')
   check(mem:read_u8(0x90a0)==(native and 240 or 255) and
         mem:read_u8(0x9e10)==(native and 255 or 240),'first active across pools')
   check(mem:read_u8(0x9000)==(body and 240 or 255),'ship hit only by contact')
  end
 end
 phase='native-ship-body-bounds'
 -- The ship spans 24..30 hex radially and -5..+7 angularly.
 -- Straddle angle zero and keep incoming state 1 immune on contact.
 for i=0,9 do
  for _,c in ipairs({{0x24,-5,3,true},{0x30,7,3,true},{0x23,0,3,false},
                    {0x31,0,3,false},{0x28,-6,3,false},{0x28,8,3,false},
                    {0x28,0,1,false},{0x28,0,3,false,0xfe}})do
   clear()
   local a,v=0x9010+i*16,0x9810+i*8
   mem:write_u8(0x9001,2)
   mem:write_u8(a,c[5] or 255)
   mem:write_u8(a+10,c[3])
   mem:write_u8(v,c[1])
   mem:write_u8(v+3,(2+c[2])%256)
   invoke(0x5943)
   check(mem:read_u8(a)==(c[4] and 0xf0 or c[5] or 255) and
         mem:read_u8(0x9000)==(c[4] and 0xf0 or 255),'body collision slot '..i)
  end
 end
 phase='identity-transfer-and-barrier'
 for i=0,1 do
  clear();local a=0x9e00+i*16;local v=0x9e80+i*8
  mem:write_u16(0x946b,0x9100);mem:write_u16(0x946d,0x9874)
  mem:write_u8(0x9100,255);mem:write_u8(0x9109,5);mem:write_u8(0x9874,0xd8);mem:write_u8(0x9877,64)
  mem:write_u8(0x9605,20);mem:write_u8(0x921e,1)
  mem:write_u16(0x9ea8,a);mem:write_u16(0x9eaa,v)
  invoke(cap.CAP_SELECT)
  check(mem:read_u8(a)==255 and mem:read_u8(a+9)==5 and mem:read_u8(0x9100)==0,'identity transfer '..i)
  check(mem:read_u8(v)==0xd8 and mem:read_u8(v+3)==64 and mem:read_u8(0x9874)==0,'view transfer '..i)
  invoke(cap.CAP_WAIT);check((cpu.state.AF.value&0x40)==0,'death wait includes extra '..i)
 end
 phase='retired-slots-are-not-active'
 for i=3,4 do
  clear();local a=0x9e00+i*16;local v=0x9e80+i*8
  mem:write_u8(a,254);mem:write_u8(a+10,12)
  invoke(0x2339);check(mem:read_u8(0x922e)==0,'retired mover excluded from updates')
  mem:write_u8(a,255);mem:write_u8(v,80);mem:write_u8(v+3,64)
  cpu.state.HL.value=0x4050;cpu.state.DE.value=0x0409
  invoke(0x5b53);check(mem:read_u8(a)==255,'retired mover excluded from hit tests')
  invoke(cap.CAP_WAIT);check((cpu.state.AF.value&0x40)~=0,'retired mover excluded from barrier')
 end
 phase='two-short-output-copies-and-gap-canaries'
 for _,bank in ipairs({0xa000,0xa200})do
  clear()
  for i=0,39 do mem:write_u8(0x9e50+i,17+i)end
  for i=0,23 do mem:write_u8(0x9e80+i,97+i)end
  for i=0,87 do mem:write_u8(bank+0x180+i,0xa5)end
  cpu.state.HL.value=0x9000;cpu.state.DE.value=bank+0x137;cpu.state.BC.value=1
  invoke(cap.CAP_COPY)
  for i=0,39 do check(mem:read_u8(bank+0x180+i)==17+i,'all ten bullet views copied')end
  for i=0,23 do check(mem:read_u8(bank+0x1b0+i)==97+i,'all three mover views copied')end
  for i=0,7 do check(mem:read_u8(bank+0x1a8+i)==0xa5,'retired bullet gap untouched')end
  for i=0,15 do check(mem:read_u8(bank+0x1c8+i)==0xa5,'retired mover tail untouched')end
 end
 phase='cohort-and-hazard-ownership'
 for i=0,2 do for mode=0,1 do
  clear();mem:write_u8(0x961f,mode);mem:write_u8(0x91fe,6);cpu.state.HL.value=0x91fe;cpu.state.IX.value=0x9e00+i*16
  invoke(cap.CAP_COHORT);check(mem:read_u8(0x91fe)==6 and(cpu.state.AF.value&0x40)==0,'extra kill outside cohort')
 end end
 for _,id in ipairs({0,35,40,44})do
  clear();mem:write_u8(0x9019,id);cpu.state.IX.value=0x9010
  invoke(cap.CAP_CAPTURE);check(mem:read_u8(0x9610)==(id<36 and 1 or 0),'saved hazard pointer bounds')
  if id<36 then check(mem:read_u16(0x9611)==0x90b0+16*id,'saved logical identity')end
 end
 phase='ten-bullet-update-and-boundaries'
 clear();mem:write_u8(0xa7fd,0)
 mem:write_u8(0x9e4f,0xa5);mem:write_u8(0x9e78,0x5a)
 for i=0,9 do local a=0x9330+i*16;local v=0x9e50+i*4
  mem:write_u8(a,255);mem:write_u8(a+7,0xfe);mem:write_u8(a+8,0);mem:write_u8(a+5,255);mem:write_u8(v,0xa0)
 end
 invoke(0x2190)
 for i=0,9 do check(mem:read_u8(0x9e50+i*4)==0x9e,'bullet radial update '..i)end
 check(mem:read_u8(0x9e4f)==0xa5 and mem:read_u8(0x9e78)==0x5a,'bullet output bounds')
 for i=10,11 do
  clear();local a=0x9330+i*16;local v=0x9e50+i*4
  mem:write_u8(a,255);mem:write_u8(a+7,0xfe);mem:write_u8(a+5,255);mem:write_u8(v,0xa0)
  invoke(0x2190);check(mem:read_u8(v)==0xa0,'retired bullet not updated')
  mem:write_u8(0x9001,64);mem:write_u8(v,0x28);mem:write_u8(v+3,64)
  invoke(0x5921);check(mem:read_u8(0x9000)==255,'retired bullet cannot hit ship')
 end
 phase='all-ten-bullets-hit-and-miss-the-ship'
 for i=0,9 do for _,hit in ipairs({true,false})do
  clear();mem:write_u8(0x9001,64)
  local a=0x9330+i*16;local v=0x9e50+i*4
  mem:write_u8(a,255);mem:write_u8(v,0x28);mem:write_u8(v+3,hit and 64 or 96)
  invoke(0x5921)
  check(mem:read_u8(0x9000)==(hit and 0xf0 or 255),'ship collision bullet '..i)
  check(mem:read_u8(a)==(hit and 0xf0 or 255),'bullet collision state '..i)
 end end
 phase='stage-and-population-shot-caps'
 for stage=0,8 do for population=0,36 do
  mem:write_u8(0x908e,stage);mem:write_u8(0x9605,population)
  invoke(cap.CAP_BULLET_LIMIT)
  check(cpu.state.AF.value>>8==math.min(10,math.ceil(stage*1.5),3*(37-population)),'scaled cap')
 end end
 phase='every-board-and-density-profile-selection'
 for variant=0,13 do for stage=0,255 do for pending=0,1 do
  density_variant=variant
  mem:write_u8(0x9609,stage);mem:write_u8(0x9601,pending);mem:write_u8(cap.CAP_STAR_QUOTA,0xa5)
  invoke(cap.CAP_LOAD_PROFILE)
  local overall=math.floor(stage/24)*4+3
  local row=math.floor(stage/24)*4+(pending==1 and stage%4 or 3);local total=math.min((row+variant)%14,(overall+variant)%14)
  total=math.min(total,12)
  local extra=math.min(math.max(total-1,0),2)
  check(mem:read_u8(cap.CAP_NATIVE_MAX)==total-extra,'numeric wave/settled policy selected')
  check(mem:read_u8(cap.CAP_EXTRA_MAX)==extra,'private cap selected')
  check(mem:read_u8(cap.CAP_SHOT_MAX)==(overall+variant)%11,'shot ceiling selected')
  check(mem:read_u8(cap.CAP_STAR_QUOTA)==0xa5,'density cache preserves star quota')
 end end end
 density_variant=nil
 phase='all-effective-center-caps'
 for total=0,13 do for _,during in ipairs({false,true})do for pending=0,1 do for free=0,9 do
  clear();local limit=(pending==1 and not during)and 0 or math.min(total,12)
  local extra=math.min(math.max(limit-1,0),2);local native=limit-extra
  mem:write_u8(cap.CAP_NATIVE_MAX,native);mem:write_u8(cap.CAP_EXTRA_MAX,extra)
  mem:write_u8(0x9601,pending);mem:write_u8(0x9605,20);mem:write_u8(0x921e,1)
  mem:write_u8(0x91fe,6);mem:write_u8(0x9b30,0x77)
  for i=0,9 do mem:write_u8(0x9010+i*16,254)end
  mem:write_u8(0x9010+free*16,0)
  mem:write_u16(0x946b,0x9100);mem:write_u16(0x946d,0x9874)
  mem:write_u8(0x9100,255);mem:write_u8(0x9109,5);mem:write_u8(0x9874,0xd8)
  invoke(cap.CAP_SELECT)
  local allowed=free<native and(pending==0 or during)
  check(mem:read_u8(0x9100)==(allowed and 0 or 255),'native center transfer respects cap and permission')
  check(mem:read_u8(0x9010+free*16)==(allowed and 255 or 0),'only eligible free slot used')
  check(mem:read_u8(0x91fe)==6 and mem:read_u8(0x9b30)==0x77,'cohort and score untouched')
 end end end end
 phase='two-center-attackers-during-entry-and-replacements'
 -- This lifecycle fixture requires exactly two slots, independent of the
 -- workbook's entry limits and spacing flag. Real rows are tested below.
 density_override={1,1,10}
 clear();mem:write_u8(0x9609,6);mem:write_u8(0x9601,4)
 invoke(cap.CAP_LOAD_PROFILE)
 check(mem:read_u8(cap.CAP_NATIVE_MAX)==1 and mem:read_u8(cap.CAP_EXTRA_MAX)==1,'1-warp entry shares cap2 across both allocators')
 local function candidate(id,private)
  mem:write_u8(0x9605,20);mem:write_u8(0x921e,1)
  mem:write_u16(0x946b,0x9100);mem:write_u16(0x946d,0x9874)
  mem:write_u8(0x9100,255);mem:write_u8(0x9109,id);mem:write_u8(0x9874,0xd8)
  if private then mem:write_u16(cap.CAP_REQUEST,0x9e00);mem:write_u16(cap.CAP_REQUEST_VIEW,0x9e80)
  else mem:write_u8(cap.CAP_REQUEST+1,0)end
  invoke(cap.CAP_SELECT)
 end
 candidate(5,false);check(mem:read_u8(0x9019)==5 and mem:read_u8(0x9100)==0,'first native attacker admitted')
 candidate(6,true);check(mem:read_u8(0x9e09)==6 and mem:read_u8(0x9100)==0,'second private attacker admitted')
 candidate(7,false);check(mem:read_u8(0x9100)==255 and mem:read_u8(0x9020)==0,'third cannot spill into another native slot')
 -- Run the actual private scheduler with its first record occupied: it must
 -- not allocate the second/third private records despite their being free.
 mem:write_u8(0x902e,1);mem:write_u8(0x90b0,255);mem:write_u8(0x90b9,8);mem:write_u8(0x9860,0xd8)
 invoke(cap.CAP_SCHEDULE)
 check(mem:read_u8(0x9e10)==0 and mem:read_u8(0x9e20)==0,'private scheduler cannot exceed two combined attackers')
 -- Simulate completed retirement, then execute the real native transfer.
 mem:write_u8(0x9010,0);candidate(9,false)
 check(mem:read_u8(0x9019)==9 and mem:read_u8(0x9100)==0,'replacement allowed after native slot frees')
 mem:write_u8(0x9e00,0);candidate(10,true)
 check(mem:read_u8(0x9e09)==10 and mem:read_u8(0x9100)==0,'replacement allowed after private slot frees')
 density_override=nil
 for _,stage in ipairs({4,5,6,28,29,30,252,253,254})do
  mem:write_u8(0x9609,stage);mem:write_u8(0x9601,1);invoke(cap.CAP_LOAD_PROFILE)
  local total=mem:read_u8(cap.CAP_NATIVE_MAX)&15;total=total+mem:read_u8(cap.CAP_EXTRA_MAX)
    local row=config.loops[math.floor(stage/24)+1]
    check(total==math.min(12,row.total,row.entry[stage%4+1]),'wave-specific workbook cap selected')
  mem:write_u8(0x9601,0);invoke(cap.CAP_LOAD_PROFILE)
    check((mem:read_u8(cap.CAP_NATIVE_MAX)&15)+mem:read_u8(cap.CAP_EXTRA_MAX)==math.min(row.total,12),'entry completion restores workbook overall cap')
 end
 phase='native-high-population-eligibility-preserved'
 for total=0,13 do for population=22,36 do for free=0,9 do
  clear();total=math.min(total,12);local extra=math.min(math.max(total-1,0),2);local native=total-extra
  mem:write_u8(cap.CAP_NATIVE_MAX,native+128);mem:write_u8(cap.CAP_EXTRA_MAX,extra)
  mem:write_u8(0x9605,population);mem:write_u8(0x921e,1)
  for i=0,9 do mem:write_u8(0x9010+i*16,254)end
  mem:write_u8(0x9010+free*16,0)
  mem:write_u16(0x946b,0x9100);mem:write_u16(0x946d,0x9874)
  mem:write_u8(0x9100,255);mem:write_u8(0x9109,5);mem:write_u8(0x9874,0xd8)
  invoke(cap.CAP_SELECT)
  local limit=math.min(native,math.floor((36-population)/2)+3)
  check(mem:read_u8(0x9100)==(free<limit and 0 or 255),'native high-population slot limit retained')
 end end end
 phase='private-center-admission-in-real-scheduler'
 for total=0,13 do for _,during in ipairs({false,true})do for free=0,2 do
  clear();local limit=during and math.min(total,12)or 0;local extra=math.min(math.max(limit-1,0),2)
  density_override={limit-extra,extra,10}
  mem:write_u8(0x9601,1);mem:write_u8(0x9605,20);mem:write_u8(0x902e,1)
  for i=0,9 do mem:write_u8(0x9010+i*16,254)end
  for i=0,2 do mem:write_u8(0x9e00+i*16,254)end
  mem:write_u8(0x9e00+free*16,0)
  mem:write_u8(0x90b0,255);mem:write_u8(0x90b9,0);mem:write_u8(0x9860,0xd8)
  invoke(cap.CAP_SCHEDULE)
  local allowed=free<extra and during
  check(mem:read_u8(0x90b0)==(allowed and 0 or 255),'private center transfer obeys configured budget')
  check(mem:read_u8(0x9e00+free*16)==(allowed and 255 or 0),'private eligibility prefix bounded')
  check(mem:read_u8(cap.CAP_REQUEST+1)==0,'request latch cleared after denied/accepted admission')
 end end end
 density_override=nil
 phase='settled-center-bursts'
 -- Native entry completion (4171, phase 1) and per-life setup (2E5D)
 -- must both start the stage's normal burst, even with a partial old one.
 for _,stage in ipairs({0,6,24,30})do for _,death in ipairs({false,true})do
  for remaining=1,3 do
   clear()
   mem:write_u8(0x9609,stage);mem:write_u8(0x960b,stage%24)
   mem:write_u8(0x960a,stage==0 and 0 or 6);mem:write_u8(0x900e,1)
   mem:write_u8(0x961d,death and 128 or 0);mem:write_u8(0x9605,remaining)
   mem:write_u8(0x921e,1);mem:write_u8(0x90fe,160)
   invoke(death and 0x2e5d or 0x4171)
   check(mem:read_u8(0x961f)==(stage%4==2 and 1 or 0),'stage mode')
   local ids={35,17,0}
   for i=1,remaining do
    local id=ids[i];local a=0x90b0+16*id
    mem:write_u8(a,255);mem:write_u8(a+9,id);mem:write_u8(0x9860+4*id,0xd8)
   end
   local expected=math.min(remaining,mem:read_u8(0x912e),mem:read_u8(0x91de),mem:read_u8(cap.CAP_NATIVE_MAX)&15)
   for frame=1,1+8*remaining do
    invoke(cap.CAP_SCHEDULE)
    -- Mirror 22F3's previous-frame mover count without advancing routes.
    local count=0
    for a=0x9010,0x90a0,16 do if mem:read_u8(a)==255 then count=count+1 end end
    mem:write_u8(0x913e,count)
   end
   check(mem:read_u8(0x913e)==expected,string.format('stage %d death %s remaining %d expected %d movers got %d',stage,tostring(death),remaining,expected,mem:read_u8(0x913e)))
   check(mem:read_u8(0x9605)==remaining and mem:read_u8(0x961d)==(death and 128 or 0),'population and death marker preserved')
  end
 end end
 phase='survival-policy-and-orb-independence'
 for total=0,1 do for _,during in ipairs({false,true})do
  clear();density_override={during and total or 0,0,0}
  mem:write_u8(0x961f,1);mem:write_u8(0x9601,1);mem:write_u8(0x9605,20);mem:write_u8(0x913e,3)
  for i=2,7 do mem:write_u8(0x9010+i*16,254)end
  mem:write_u8(0x90b0,255);mem:write_u8(0x90b9,0);mem:write_u8(0x9860,0xd8)
  invoke(cap.CAP_SCHEDULE)
  check(mem:read_u8(0x90b0)==(total==1 and during and 0 or 255),'survival obeys center cap and entry switch')
 end end
 clear();density_override={0,0,0};mem:write_u8(0x924e,1);mem:write_u8(0x9605,20)
 invoke(cap.CAP_SCHEDULE)
 check(mem:read_u8(0x9070)~=0 and mem:read_u8(0x9080)~=0 and mem:read_u8(0x9090)~=0,'orbs still spawn with center and bullet caps zero')
 check(mem:read_u8(0x924e)==0,'native orb request consumed normally')
 density_override=nil
 phase='all-bullet-ceilings-stage-and-population'
 for ceiling=0,10 do for stage=0,8 do for _,population in ipairs({0,20,34,36})do
  mem:write_u8(cap.CAP_SHOT_MAX,ceiling);mem:write_u8(0x908e,stage);mem:write_u8(0x9605,population)
  invoke(cap.CAP_BULLET_LIMIT)
  check(cpu.state.AF.value>>8==math.min(ceiling,math.ceil(stage*1.5),3*(37-population)),'per-loop shot ceiling respected')
 end end end
 phase='actual-shot-allocation-ceilings-and-chance-veto'
 for ceiling=0,10 do for occupied=0,10 do for _,bonus in ipairs({0,51})do
  clear();mem:write_u8(cap.CAP_SHOT_MAX,ceiling)
  mem:write_u8(0x9001,64);mem:write_u8(0x9010,255);mem:write_u8(0x9012,0x42);mem:write_u8(0x901f,1)
  mem:write_u8(0x9810,0xa0);mem:write_u8(0x9813,64);mem:write_u8(0x939e,1)
  mem:write_u8(0x91ae,bonus);mem:write_u8(0x9b2d,0);mem:write_u8(0x92ae,24);mem:write_u8(0x911e,2)
  mem:write_u8(0x908e,8);mem:write_u8(0x9605,20);mem:write_u8(0x960a,1);mem:write_u8(0x905e,14)
    mem:write_u8(0x9444,4);mem:write_u8(0x9400,1)
    mem:write_u8(0x9e40,1);mem:write_u8(0x9e41,0) -- Real frame, final motion subtick.
  for i=0,occupied-1 do mem:write_u8(0x9330+i*16,255)end
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
  invoke(0x2bb3)
  local active=0;for i=0,9 do if mem:read_u8(0x9330+i*16)==255 then active=active+1 end end
  local added=bonus==0 and occupied<ceiling and 1 or 0
  check(active==occupied+added,'actual allocation respects cap, zero and chance veto')
 end end end
 phase='death-particle-reuse-clears-relocated-bullets'
 clear()
 -- Native1AEC overwrites9300..93D0 with fourteen death-particle identities.
 -- The relocated bullet pictures must be cleared with native death cleanup,
 -- while independently routed enemies remain alive until their normal return.
 for i=0,9 do
  local a=0x9330+i*16;local v=0x9e50+i*4
  mem:write_u8(a,255);mem:write_u8(a+7,0xfe);mem:write_u8(a+5,255)
  mem:write_u8(v,80);mem:write_u8(v+1,0x3e);mem:write_u8(v+2,8);mem:write_u8(v+3,64)
 end
 for i=0,2 do
  mem:write_u8(0x9e00+i*16,255);mem:write_u8(0x9e09+i*16,5+i)
  mem:write_u8(0x9e80+i*8,80)
 end
 mem:write_u8(0x9b30,0x77);cpu.state.IY.value=0x9800;cpu.state.IX.value=0x9000
 invoke(0x1aec)
 for i=0,13 do check(mem:read_u8(0x9900+i*4+1)==0x67,'native death particles still seeded')end
 invoke(0x1b4d)
 for i=0,9 do check(mem:read_u8(0x9e50+i*4)==0,'relocated bullet picture cleared at death completion '..i)end
 for a=0x9900,0x9937 do check(mem:read_u8(a)==0,'native particle picture cleared')end
 for i=0,2 do check(mem:read_u8(0x9e00+i*16)==255 and mem:read_u8(0x9e80+i*8)==80,'center attacker retained for native return')end
 check(mem:read_u8(0x9b30)==0x77,'death cleanup preserves score')
 mem:write_u8(0xa7fd,0);invoke(0x2190)
 for i=0,9 do check(mem:read_u8(0x9330+i*16)==0 and mem:read_u8(0x9e50+i*4)==0,'no death-particle identity resurrected as bullet')end
 phase='death-cleanup-rendered-both-banks'
 for _,bank in ipairs({0xa000,0xa200})do
  local shared=bank-0x4000
  for i=0,511 do sub:write_u8(shared+i,0)end
  sub:write_u8(0x6700,shared==0x6200 and 1 or 0)
  sub:write_u8(0x67fc,0);sub:write_u8(0x67fd,0);sub:write_u8(0x67ff,1)
  for i=0,2 do local v=0x9e80+i*8
   mem:write_u8(v,80);mem:write_u8(v+1,0x40);mem:write_u8(v+2,24);mem:write_u8(v+3,64)
   mem:write_u8(v+5,0x41);mem:write_u8(v+6,24)
  end
  cpu.state.HL.value=0x9000;cpu.state.DE.value=bank+0x137;cpu.state.BC.value=1
  invoke(cap.CAP_COPY)
  local result=render(shared+0x180);local attackers=0
  for _,q in ipairs(result.queues)do for _,index in ipairs(q)do
   check(index<0x60 or index>0x69,'cleared bullet not queued after death/READY')
   if index>=0x6c and index<=0x71 then attackers=attackers+1 end
  end end
  check(attackers>0,'surviving added attackers still render')
  render_cases=render_cases+1
 end
 phase='demo-credit-cleanup'
 clear()
 -- A credit during the demo enters this full-screen erase from $13A0.
 -- Both the original activity bytes and the relocated sprite radii must go.
 for i=0,58 do mem:write_u8(0x9000+16*i,255)end
 for i=0,9 do mem:write_u8(0x9e50+4*i,80)end
 for i=0,2 do mem:write_u8(0x9e80+8*i,90)end
 invoke(0x0ecb)
 for i=0,58 do check(mem:read_u8(0x9000+16*i)==0,'credit activity '..i)end
 for i=0,9 do check(mem:read_u8(0x9e50+4*i)==0,'credit bullet '..i)end
 for i=0,2 do check(mem:read_u8(0x9e80+8*i)==0,'credit mover '..i)end
 phase='complete-cleanup-with-score-and-code-preservation'
 clear();mem:write_u8(0x9b30,0x77)
 for a=0x9e00,0x9e40,16 do mem:write_u8(a,255)end
 for a=0x93b0,0x93e0,16 do mem:write_u8(a,255)end
 for a=0x9e50,0x9ea4,4 do mem:write_u8(a,80)end
 local banks={{0x9010,61,16},{0x9810,56,4},{0x9900,14,4}}
 for _,bank in ipairs(banks)do
  for i=0,bank[2]*bank[3]-1 do mem:write_u8(bank[1]+i,0xa5)end
  if bank[1]~=0x9010 then mem:write_u8(bank[1]+bank[2]*bank[3],0x69)end
 end
 invoke(0x0e43)
 for _,bank in ipairs(banks)do
  for i=0,bank[2]*bank[3]-1 do
   check(mem:read_u8(bank[1]+i)==(i%bank[3]==0 and 0 or 0xa5),'cleanup stride')
  end
  check(mem:read_u8(bank[1]+bank[2]*bank[3])==(bank[1]==0x9010 and 0 or 0x69),'cleanup end')
 end
 for a=0x9e00,0x9e40,16 do check(mem:read_u8(a)==0,'mover cleanup')end
 for a=0x93b0,0x93e0,16 do check(mem:read_u8(a)==0,'extended bullet cleanup')end
 for a=0x9e50,0x9ea4,4 do check(mem:read_u8(a)==0,'extended view cleanup')end
 check(mem:read_u8(0x9b30)==0x77,'score preserved');bootstrap()
 phase='adaptive-combat-star-density'
 for parity=0,1 do for movers=0,13 do for shots=0,10 do
  clear();mem:write_u8(0x9400,parity);mem:write_u8(0x922e,movers)
  for i=0,shots-1 do mem:write_u8(0x9330+i*16,255)end
  for i=0,7 do mem:write_u8(0x9938+i*4,160);mem:write_u8(0x9918+i*4,160)end
  invoke(0x9eb0)
  local quota=math.max(0,4-math.floor((movers+shots)/4))
  check(mem:read_u8(0x9eac)==quota,'adaptive quota')
  for i=0,7 do
   check((mem:read_u8(0x9938+i*4)~=0)==(i<quota),'active position '..i)
   check(mem:read_u8(0x9918+i*4)==0,'idle projectile star removed '..i)
   if i>=quota then
    local v=(parity==0 and 0xa138 or 0xa338)+i*4
    check(mem:read_u8(v)==0 and mem:read_u8(v+32)==0,'hidden pair cleared '..i)
   end
  end
 end end end
   phase='adaptive-chance-stars-and-parked-view-removal'
   for parity=0,1 do for movers=0,13 do for shots=0,10 do
    clear();mem:write_u8(0x9400,parity);mem:write_u8(0x922e,movers);mem:write_u8(0x91ae,51)
    for i=0,shots-1 do mem:write_u8(0x9330+i*16,255)end
    for i=0,35 do
     local a=0x9860+i*4
     mem:write_u8(a,160);mem:write_u8(a+1,0x26);mem:write_u8(a+2,4);mem:write_u8(a+3,i)
    end
    for i=0,7 do mem:write_u8(0x9938+i*4,160);mem:write_u8(0x9918+i*4,160)end
    mem:write_u8(0x9810,123);mem:write_u8(0x9e80,125);mem:write_u8(0x9e50,127)
    mem:write_u8(0x9900,129);mem:write_u8(0x9b30,0x77)
    invoke(0x5323)
    local quota=math.max(0,4-math.floor((movers+shots)/4))
    check(mem:read_u8(0x9eac)==quota,'chance uses adaptive pressure quota')
    for i=0,35 do
     local a=0x9860+i*4
     check(mem:read_u8(a)==0,'parked decorative star hidden '..i)
     check(mem:read_u8(a+1)==0x26 and mem:read_u8(a+2)==4 and mem:read_u8(a+3)==i,'only decorative radius changed')
     check(mem:read_u8(0x90b0+i*16)==0,'chance does not create parked identities')
    end
    for i=0,7 do
     local radius=mem:read_u8(0x9938+i*4)
     check(radius==(i<quota and 157 or 0),'visible chance stars move; hidden positions clear')
     check(mem:read_u8(0x9918+i*4)==0,'chance removes idle projectile stars')
     if i>=quota then
      local a=(parity==0 and 0xa138 or 0xa338)+i*4
      check(mem:read_u8(a)==0 and mem:read_u8(a+32)==0,'hidden chance pair cleared in selected bank')
     end
    end
    check(mem:read_u8(0x9810)==123 and mem:read_u8(0x9e80)==125,'routed pictures retained')
    check(mem:read_u8(0x9e50)==127 and mem:read_u8(0x9900)==129,'real shot pictures retained')
    check(mem:read_u8(0x9b30)==0x77,'chance star helper preserves score')
   end end end
   phase='adaptive-stars-native-respawn-radius'
   for _,entry in ipairs({0x9eb0,0x5323})do for parity=0,1 do
    clear();mem:write_u8(0x9400,parity);mem:write_u8(0x922e,0)
    for i=0,7 do mem:write_u8(0x9938+i*4,24)end
    invoke(entry)
    for i=0,3 do check(mem:read_u8(0x9938+i*4)>=192,'native star respawn starts at outer field')end
   end end
   phase='regular-death-native-stars-retained'
   for _,ship in ipairs({0,0xf0,0xb4})do
  clear();mem:write_u8(0x9000,ship);mem:write_u8(0x9eac,0x77)
  for i=0,7 do mem:write_u8(0x9938+i*4,160)end
  invoke(0x9eb0);check(mem:read_u8(0x9eac)==0x77,'death uses native handler')
  for i=0,7 do check(mem:read_u8(0x9938+i*4)~=0,'death keeps full native stars')end
 end
 bootstrap()
 phase='native-versus-relocated-konami-converter'
 for slot=0,2 do for _,bank in ipairs({0x6000,0x6200})do for _,radius in ipairs({32,40,64,128,192,240,255})do for angle=0,255,16 do for _,attr in ipairs({8,24})do
  local control=nil
  for _,relocated in ipairs({false,true})do
   for _,a in ipairs({0x6400,0x6440,0x6480,0x64c0})do for j=0,63 do sub:write_u8(a+j,0)end end
   sub:write_u8(0x4211,0x64);sub:write_u8(0x4212,0);sub:write_u8(0x420c,1)
   local v=bank+(relocated and 0x1b0+slot*8 or 0x10)
   for i=0,511 do sub:write_u8(bank+i,0)end
   sub:write_u8(0x6700,bank==0x6200 and 1 or 0);sub:write_u8(0x67fc,0);sub:write_u8(0x67fd,0);sub:write_u8(0x67ff,1)
   sub:write_u8(v,radius);sub:write_u8(v+1,0x40);sub:write_u8(v+2,attr);sub:write_u8(v+3,angle)
   sub:write_u8(v+5,0x41);sub:write_u8(v+6,attr)
   local result=render(v)
   if not relocated then control=result else
    for i=1,8 do check(result.view[i]==control.view[i],string.format('same polar geometry bank%04X radius%d angle%d attr%d byte%d native%02X clone%02X',bank,radius,angle,attr,i,control.view[i],result.view[i]))end
    for bucket=1,4 do
     check(#result.queues[bucket]==#control.queues[bucket],'same emitted count')
     for j,index in ipairs(control.queues[bucket])do check(result.queues[bucket][j]==((index==4 or index==5)and index+0x68+slot*2 or index),'full high-page queue index')end
    end
    render_cases=render_cases+1
   end
  end
 end end end end end
 phase='every-relocated-bullet-versus-native-converter'
 for slot=0,9 do for _,bank in ipairs({0x6000,0x6200})do for _,radius in ipairs({40,128,240})do for angle=0,255,64 do
  local control=nil
  for _,relocated in ipairs({false,true})do
   for i=0,511 do sub:write_u8(bank+i,0)end
   sub:write_u8(0x6700,bank==0x6200 and 1 or 0);sub:write_u8(0x67fc,0);sub:write_u8(0x67fd,0);sub:write_u8(0x67ff,1)
   local v=bank+(relocated and 0x180+slot*4 or 0x118)
   sub:write_u8(v,radius);sub:write_u8(v+1,0x3e);sub:write_u8(v+2,8);sub:write_u8(v+3,angle)
   local result=render(v)
   if not relocated then control=result else
    for i=1,4 do check(result.view[i]==control.view[i],'same native bullet geometry '..slot)end
    for bucket=1,4 do
     check(#result.queues[bucket]==#control.queues[bucket],'same bullet emitted count')
     for j,index in ipairs(control.queues[bucket])do check(result.queues[bucket][j]==(index==0x46 and 0x60+slot or index),'complete bullet high-page index '..slot)end
    end
    render_cases=render_cases+1
   end
  end
 end end end end
 phase='bounded-score-popups-native-and-private'
 local glyphs={0x2b,0x2c,0x2d,0x2e,0x2f,0x56,0x57,0x81,0x95}
 for _,bank in ipairs({0x6000,0x6200})do for _,offset in ipairs({0x10,0x1b0})do
 for _,attr in ipairs({0x48,0x88})do for _,code in ipairs(glyphs)do
 for angle=0,255,32 do for _,radius in ipairs({1,24,40,128,255})do
  for i=0,511 do sub:write_u8(bank+i,0)end
  sub:write_u8(0x6700,bank==0x6200 and 1 or 0);sub:write_u8(0x67fc,0);sub:write_u8(0x67fd,0);sub:write_u8(0x67ff,1)
  local v=bank+offset
  sub:write_u8(v,radius);sub:write_u8(v+1,code);sub:write_u8(v+2,attr);sub:write_u8(v+3,angle)
  local result=render(v)
  local function component(table)
   local a=table+angle*2
   local magnitude=math.min(100,math.floor(sub:read_u8(0xe000+radius)*sub:read_u8(a+1)/256))
   return sub:read_u8(a)>=128 and -magnitude or magnitude
  end
  check(result.view[1]==124+component(0xe600),'popup vertical clamp before wrapping')
  check(result.view[4]==120+component(0xe400),'popup horizontal clamp before wrapping')
  check(result.view[2]==code and result.view[3]==attr,'popup glyph/palette/orientation preserved')
  local x=result.view[4]-17;local y=result.view[1]
  check(x>=3 and x+15<=218 and y>=24 and y+7<=231,'complete upright16x8 popup within safe playfield')
  local found=0
  for _,q in ipairs(result.queues)do for _,index in ipairs(q)do if index==offset//4 then found=found+1 end end end
  check(found==1,'popup queued exactly once, including originally offscreen positions')
  render_cases=render_cases+1
 end end end end end end
 -- Same attributes with unrelated artwork, and score codes with the high bank
 -- bit set, must still use the native geometry/offscreen rejection.
 for _,spec in ipairs({{0x40,0x48},{0x40,0x88},{0x2b,0x68},{0x95,0xa8}})do
  for i=0,511 do sub:write_u8(0x6000+i,0)end
  sub:write_u8(0x6700,0);sub:write_u8(0x67fc,0);sub:write_u8(0x67fd,0);sub:write_u8(0x67ff,1)
  sub:write_u8(0x6010,1);sub:write_u8(0x6011,spec[1]);sub:write_u8(0x6012,spec[2]);sub:write_u8(0x6013,0)
  local result=render(0x6010);local found=0
  for _,q in ipairs(result.queues)do for _,index in ipairs(q)do if index==4 then found=found+1 end end end
  check(found==0,'unrelated/offscreen sprite is not pulled into playfield')
 end
 phase='gameplay-priority-over-optional-stars'
 for _,bank in ipairs({0x6000,0x6200})do
  local control=nil
  for _,stars in ipairs({false,true})do
   for i=0,511 do sub:write_u8(bank+i,0)end
   sub:write_u8(0x6700,bank==0x6200 and 1 or 0);sub:write_u8(0x67fc,0);sub:write_u8(0x67fd,0);sub:write_u8(0x67ff,1)
   local function pair(v)
    sub:write_u8(v,80);sub:write_u8(v+1,0x40);sub:write_u8(v+2,24);sub:write_u8(v+3,0)
    sub:write_u8(v+5,0x41);sub:write_u8(v+6,24)
   end
   for i=0,9 do pair(bank+0x10+i*8)end
   for i=0,2 do pair(bank+0x1b0+i*8)end
   for i=0,9 do local v=bank+0x180+i*4;sub:write_u8(v,80);sub:write_u8(v+1,0x3e);sub:write_u8(v+2,8);sub:write_u8(v+3,0)end
   if stars then for i=0,7 do local v=bank+0x138+i*4;sub:write_u8(v,80);sub:write_u8(v+1,0x26);sub:write_u8(v+2,4);sub:write_u8(v+3,0);sub:write_u8(v+0x21,0x26);sub:write_u8(v+0x22,4)end end
   local result=render(bank+0x10);local kept={};local star_count=0
   for bucket,cap in ipairs({23,41,41,23})do
    check(#result.queues[bucket]<=cap,'no raw overflow from optional stars')
    for _,index in ipairs(result.queues[bucket])do
     if index>=0x4e and index<=0x5d then star_count=star_count+1 else kept[#kept+1]=index end
    end
   end
   if not stars then control=table.concat(kept,',');check(#kept>=36,'dense actual gameplay fixture')else
    check(table.concat(kept,',')==control,'all gameplay pieces retained with stars')
    check(star_count<16,'some optional stars yielded')
   end
  end
 end
 phase='warm-main-reset-without-konami-reset'
 for i=0,131 do mem:write_u8(cap.CAP_DENSITY_TABLE+i,0xa5)end -- Prove reload, not retained cold data.
 sub:write_u8(0x2000,1);cpu.state.PC.value=0x04ea
 for i=1,180 do coroutine.yield()end
 bootstrap();check(mem:read_u8(0x942b)~=0,'warm restart passed startup')
 for i=0,131 do check(mem:read_u8(cap.CAP_DENSITY_TABLE+i)==sub:read_u8(0xfd00+i),'warm boot reloads immutable density DATA')end
 local warm_total=mem:read_u8(cap.CAP_DENSITY_TABLE)&15
 local warm_code=mem:read_u8(cap.CAP_DENSITY_TABLE+110+warm_total)
 check(mem:read_u8(cap.CAP_NATIVE_MAX)==(warm_code&15)|(mem:read_u8(cap.CAP_DENSITY_TABLE+2)&64),'warm native cache')
 check(mem:read_u8(cap.CAP_EXTRA_MAX)==warm_code>>4 and mem:read_u8(cap.CAP_SHOT_MAX)==mem:read_u8(cap.CAP_DENSITY_TABLE)>>4,'warm private/shot cache')
 phase='done'
end)
emu.register_frame_done(function()
 assert(render_taps);assert(density_tap)
 frames=frames+1
 if frames<300 then return end
 local ok,err=coroutine.resume(co)
 if not ok then errors[#errors+1]=tostring(err)end
 --308 added chance-star cases extend the original17827-frame full run.
 if not ok or coroutine.status(co)=='dead'or frames>19000 then
  local f=assert(io.open('result.json','w'));f:write(string.format('{"passed":%s,"phase":%q,"checks":%d,"renderer_cases":%d,"frames":%d,"errors":[',tostring(ok and phase=='done'),phase,checks,render_cases,frames))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}\n');f:close();m:exit()
 end
end)
