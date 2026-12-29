-- Declared mapped-RAM/register fixtures execute packaged code, not a model ROM.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local sub=m.devices[':sub'].spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_ENCOUNTER_CONFIG')))
local a=cfg.addresses;local frames,checks=0,0;local phase='boot';local errors={};local override=nil
local target=nil;local taps={}
taps[#taps+1]=mem:install_read_tap(0x9f1a,0x9f9d,'encounter-test-table-data',function(p,d)
 if override then return override[p-0x9f1a+1]end
end)
taps[#taps+1]=mem:install_read_tap(0x2cb5,0x2cb5,'encounter-actual-shot-target',function()
 local pc=cpu.state.PC.value;if pc==0x2cb5 or pc==0x2cb6 then target=(cpu.state.AF.value>>8)&255 end
end)
local function check(ok,s)checks=checks+1;if not ok then error(phase..': '..s)end end
local function clear()
 for p=0x9000,0x995f do if p<0x9680 or p>=0x9780 then mem:write_u8(p,0)end end
 for p=0x9e00,0x9eaf do mem:write_u8(p,0)end
 for p=0x9500,0x953f do mem:write_u8(p,255)end
 mem:write_u8(0x9000,255);mem:write_u8(0x9669,1);mem:write_u8(0x942b,3);mem:write_u8(0x942c,7)
end
local function invoke(pc)
 mem:write_u8(0xc180,0);mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=pc;coroutine.yield()
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,string.format('return PC%04X SP%04X from%04X',cpu.state.PC.value,cpu.state.SP.value,pc))
end
local function bootstrap()
 for i=0,207 do check(mem:read_u8(0xa720+i)==sub:read_u8(0xfd84+i),'shared source bootstrap '..i)end
 for i=0,255 do check(mem:read_u8(0x9680+i)==sub:read_u8(0xfe54+i),'private source bootstrap '..i)end
 for i=0,255 do check(mem:read_u8(0xa600+i)==sub:read_u8(0xfc00+i),'resident page restored '..i)end
end
local co=coroutine.create(function()
 bootstrap();mem:write_u8(0xc180,0);sub:write_u8(0x2000,0)
 phase='new-game-entry-continuation'
 clear();mem:write_u8(0x9b30,0x99);mem:write_u8(0x9b35,0x99)
 local continuation=mem:install_read_tap(0x5f7f,0x5f7f,'stop-at-native-new-game-continuation',function()return 0xc9 end)
 invoke(0x5f73)
 check(mem:read_u8(0x9b30)==0 and mem:read_u8(0x9b35)==0 and cpu.state.HL.value==0,'native entry clears scores and arrives with HL0')
 continuation:remove()
 phase='all-board-table-selection';override=cfg.variant
 for board=0,279 do for pending=0,1 do
  clear();mem:write_u8(0x9609,board%256);mem:write_u8(0x9601,pending)
  if board>=256 then mem:write_u8(0x961e,0x88)end
  invoke(a.CAP_LOAD_PROFILE)
  local trip=math.min(board//24,10)
  local row=trip*10;local profile=cfg.rows[trip+1]
  for i=0,6 do check(mem:read_u8(a.TUNE_SPEED_COEF+i)==override[row+4+i],'all seven controls selected')end
  if a.TUNE_SPLIT_AIM==1 then
   check(mem:read_u8(a.TUNE_FORMATION_COEF)==cfg.formation[trip+1],'formation coefficient follows stage and rollover')
  end
  local cap=profile.total
  if pending~=0 and board%4<3 then cap=math.min(cap,profile.entry[board%4+1])end
  cap=math.min(cap,12)
  local extra=math.min(math.max(cap-1,0),2)
  check(mem:read_u8(a.CAP_NATIVE_MAX)==cap-extra+(profile.spacing==125 and 64 or 0)+(profile.random and 128 or 0),'effective native cap/spacing')
  check(mem:read_u8(a.CAP_EXTRA_MAX)==extra and mem:read_u8(a.CAP_SHOT_MAX)==profile.shots,'private/shot caps')
  check(mem:read_u8(a.TUNE_HALF)==16,'stage starts native beam width')
  mem:write_u8(a.TUNE_HALF,11)
  for _,value in ipairs({pending,1-pending,pending})do
   mem:write_u8(0x9601,value);invoke(a.CAP_LOAD_PROFILE)
   local expected=math.min(profile.total,12)
   if value~=0 and board%4<3 then expected=math.min(expected,profile.entry[board%4+1])end
   local private=math.min(math.max(expected-1,0),2)
   check(mem:read_u8(a.CAP_NATIVE_MAX)==expected-private+(profile.spacing==125 and 64 or 0)+(profile.random and 128 or 0),'cached native cap')
   check(mem:read_u8(a.CAP_EXTRA_MAX)==private and mem:read_u8(a.CAP_SHOT_MAX)==profile.shots,'cached private/shot caps')
   check(mem:read_u8(a.TUNE_HALF)==11,'same stage keeps live beam width')
  end
  mem:write_u8(0x9e30,0);invoke(a.CAP_LOAD_PROFILE)
  check(mem:read_u8(a.TUNE_HALF)==16,'invalid cache reloads stage')
 end end
 override=nil
 -- Alternate both inputs without clearing RAM. An exact repeated key must
 -- skip the deterministic multiply. RNG still runs in the real callers.
 phase='all-byte-products'
 -- Execute 64 products per call. A and E are the operands. C is
 -- incremented by the fixture after observing each exact product.
 local products_checked=0
 local product_check=mem:install_read_tap(0x9fac,0x9fac,'check-shot-product',function()
  local pc=cpu.state.PC.value
  if pc~=0x9fac and pc~=0x9fad then return end
  local x=products_checked%256
  local y=products_checked//256
  check(cpu.state.BC.value==(64-x%64)*256+x and cpu.state.DE.value==0x5a00+y,'multiply changed BC or DE')
  check(cpu.state.HL.value==x*y,'incorrect 16-bit product')
  products_checked=products_checked+1
 end)
 for i,v in ipairs({0x79,0xcd,0x82,0x2c,0x0c,0x10,0xf9,0xc9})do mem:write_u8(0x9fa7+i,v)end
 for y=0,255 do for x=0,255,64 do
  cpu.state.BC.value=0x4000+x
  cpu.state.DE.value=0x5a00+y
  invoke(0x9fa8)
 end end
 product_check:remove()
 check(products_checked==65536,'did not see every 8-bit input pair')
 phase='bounded-shot-products'
 local products=0
 local product_tap=mem:install_read_tap(0x2c82,0x2c82,'deterministic-shot-products',function()
  local pc=cpu.state.PC.value;if pc==0x2c82 or pc==0x2c83 then products=products+1 end
 end)
 for _,pc in ipairs({0x3d79,0x3d99})do
  clear();mem:write_u8(0x9e4f,0xa5);mem:write_u8(0x9e3f,0x5a)
  for _,operand in ipairs({0,1,7,15,16,23,32,52,77,103})do
   for _,coefficient in ipairs({1,64,84,128,255})do
    local before=products
    for repeat_index=1,2 do
     cpu.state.AF.value=operand<<8;cpu.state.DE.value=0x4100+coefficient
     invoke(pc)
     local expected=(operand*coefficient+(pc==0x3d99 and 255 or 0))//256
     check(cpu.state.HL.value>>8==expected,'exact fixed-point floor or ceiling')
     check(products==before+1,'reuse only exact product')
     if pc==0x3d79 then check(cpu.state.DE.value==0x4100+coefficient,'preserve firing cone')end
    end
   end
  end
  check(mem:read_u8(0x9e4f)==0xa5 and mem:read_u8(0x9e3f)==0x5a,'product cache boundaries')
 end
 product_tap:remove()
 phase='actual-speed-fields';local fast=0;local slow=1000
 for _,percent in ipairs({100,101,110,125,133,150})do for _,velocity in ipairs({409,435,460,486,512})do
 for sample=0,255,8 do
  clear();mem:write_u8(a.TUNE_SPEED_COEF,(percent-100)*256//100)
  cpu.state.IX.value=0x9330;cpu.state.DE.value=(65536-velocity)&65535;cpu.state.BC.value=(sample*17&255)<<8
  cpu.state.R.value=sample
  mem:write_u16(0x9ff4,0x9010) -- saved actor IX for a regular launch
  invoke(mem:read_u16(0x2c7d)) -- Follow the real shot-speed call, including the full interval.
  local signed=mem:read_u8(0x9337)*256+mem:read_u8(0x9338);local speed=65536-signed
  check(speed>=velocity and speed<=velocity*percent//100,'configured speed bound')
  if percent==100 then check(speed==velocity,'100 percent native velocity')end
  if percent==133 then fast=math.max(fast,speed/velocity*100);slow=math.min(slow,speed/velocity*100)end
 end end end
 check(fast>=130 and slow<110,'randomized speeds actually cover slow and fast ends')
 if a.TUNE_SPLIT_SPEED==0 and mem:read_u16(0x2c7d)==0x3cd6 then
  -- Inject every possible sampled byte after XOR B, independently
  -- of the refresh source. Check both velocity bytes including carry.
  phase='all-fast-speed-samples'
  for _,coefficient in ipairs({64,128})do for x=0,255 do
   cpu.state.IX.value=0x9330;cpu.state.DE.value=0xfe00
   cpu.state.BC.value=coefficient;cpu.state.AF.value=x<<8
   invoke(0x3ced)
   local range=math.min(256,2*coefficient+1)
   local signed=mem:read_u8(0x9337)*256+mem:read_u8(0x9338)
   check(signed==0xfe00-(x*range//256),'sample to fixed-point velocity')
  end end
 end
 phase='formation-frequency-and-speed'
 -- Use real compiled profiles and the real launch/stack path. Change the
 -- state of the same shooter without reloading the stage between shots.
 local masks={0x11,0x13,0x33,0x37}
 for trip,settings in ipairs(cfg.shots)do
  clear();mem:write_u8(0x9609,(trip-1)*24)
  invoke(a.CAP_LOAD_PROFILE)
  mem:write_u8(0x9b2d,mem:read_u8(0x4121+trip))
  mem:write_u8(0x939e,1);mem:write_u8(0x92ae,32);mem:write_u8(0x908e,8)
  mem:write_u8(a.CAP_SHOT_MAX,10);mem:write_u8(0x9605,20);mem:write_u8(0x960a,8)
  mem:write_u8(a.TUNE_SPREAD_COEF,0);mem:write_u8(a.TUNE_FORMATION_COEF,0)
  mem:write_u8(0x9001,64);mem:write_u8(0x9010,255)
  mem:write_u8(0x9810,160);mem:write_u8(0x9813,64)
  local base=65536-mem:read_u16(0x4474+16)
  for _,state in ipairs({1,2,1,4})do
   local kind=state==1 and 2 or 1
   local mask=masks[(settings[kind]-100)//10+1]
   local coef=(settings[kind+2]-100)*256//100
   mem:write_u8(0x901a,state)
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   for block=0,7 do
    cpu.state.BC.value=(block*16+4)<<8
    invoke(0x335a)
    check((cpu.state.AF.value&0x40~=0)==(mask&(1<<block)~=0),'wrong optional firing block '..block..' state '..state)
   end
   local peak=0
   for r=0,127,8 do
    mem:write_u8(0x9330,0);mem:write_u8(0x90be,0)
    cpu.state.R.value=r
    invoke(0x2bb3)
    check(mem:read_u8(0x9330)==255 and cpu.state.IX.value==0x9010 and cpu.state.IY.value==0x9810,'real launch and actor restore')
    local speed=65536-mem:read_u8(0x9337)*256-mem:read_u8(0x9338)
    check(speed>=base and speed<=base+base*coef//256,'wrong launch speed cap, state '..state)
    peak=math.max(peak,speed-base)
   end
   check(peak>=base*coef//512,'missing speed range, state '..state)
  end
 end
 phase='formation-aim-transition'
 -- Alternate actors and then change state on the same actor, with no stage reload.
 for _,pair in ipairs({{0,255},{255,0},{64,128},{128,64}})do
  clear()
  mem:write_u8(a.TUNE_SPREAD_COEF,pair[1]);mem:write_u8(a.TUNE_FORMATION_COEF,pair[2])
  for _,state in ipairs({1,4,1,2,3,5,6,7})do
   local ix=state==4 and 0x9210 or 0x9200
   mem:write_u8(ix+10,state)
   local expected=state==1 and a.TUNE_SPLIT_AIM==1 and pair[2] or pair[1]
   local peak=0
   for r=0,127,8 do
    cpu.state.IX.value=ix;cpu.state.AF.value=0;cpu.state.BC.value=0x2000
    cpu.state.DE.value=0x4100;cpu.state.R.value=r
    invoke(mem:read_u16(0x2bf1))
    peak=math.max(peak,math.abs(((cpu.state.AF.value>>8)+128)%256-128))
   end
   local width=32*expected//256
   check(peak<=width and (width==0 or peak>width//2),'wrong aim range for state '..state)
  end
 end
 phase='stock-and-randomized-aim'
 for _,coef in ipairs({0,1,64,128,255})do for _,cone in ipairs({0,1,16,32})do for base=0,255,51 do
 for sample=0,255,32 do
  clear();mem:write_u8(a.TUNE_SPREAD_COEF,coef)
  cpu.state.AF.value=base<<8;cpu.state.BC.value=cone<<8;cpu.state.DE.value=(2*cone+1)<<8;cpu.state.R.value=sample
  invoke(mem:read_u16(0x2bf1)) -- Follow the actual current/lead aim call.
  local aim=(cpu.state.AF.value>>8)&255;local delta=(aim-base+128)%256-128
  check(math.abs(delta)<=cone*coef//256,'aim within configured extra cone, including wrap')
  check(cpu.state.DE.value>>8==2*cone+1,'native firing cone register retained')
  if coef==0 then check(aim==base,'100 percent leaves stock target unchanged')end
 end end end end
 phase='full-shot-stock-current-and-lead-targets'
 for _,direction in ipairs({0,15})do for _,base in ipairs({0,64,128,255})do
  clear();mem:write_u8(a.TUNE_SPEED_COEF,0);mem:write_u8(a.TUNE_SPREAD_COEF,0)
  mem:write_u8(0x939e,1);mem:write_u8(0x92ae,32);mem:write_u8(0x908e,8);mem:write_u8(a.CAP_SHOT_MAX,10)
  mem:write_u8(0x9001,base);mem:write_u8(0x900d,(base+16)%256);mem:write_u8(0x943c,direction)
  mem:write_u8(0x9010,255);mem:write_u8(0x9810,128)
  local expected=direction==15 and(base+16)%256 or base
  mem:write_u8(0x9813,expected);cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810;target=nil
  invoke(0x2bb3);check(target==expected,'real allocator/trajectory consumes native target')
  check(mem:read_u8(0x9330)==255,'real shot allocated')
 end end
 phase='maximum-reachable-cone'
 clear()
 local samples=0
 local aim_pc=mem:read_u16(0x2bf1)
 local aim_tap=mem:install_read_tap(aim_pc,aim_pc,'aim-after-reach-test',function()
  if cpu.state.PC.value==aim_pc or cpu.state.PC.value==aim_pc+1 then samples=samples+1 end
 end)
 local filtered=mem:read_u8(0x2beb)==0xc3
 mem:write_u8(0x939e,1);mem:write_u8(a.TUNE_SPREAD_COEF,255)
 mem:write_u8(0x9001,250);mem:write_u8(0x900d,3);mem:write_u8(0x9810,160)
 mem:write_u8(0x908e,8);mem:write_u8(a.CAP_SHOT_MAX,0)
 for _,width in ipairs({0,1,12,24,32,63,64,65,127,128,255})do
  mem:write_u8(0x92ae,width)
  for delta=0,255 do
   local lead=delta%2==1
   mem:write_u8(0x943c,lead and 15 or 0)
   mem:write_u8(0x9813,((lead and 3 or 250)+delta)&255)
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   local before=samples
   invoke(0x2bc6)
   local within=math.min(delta,256-delta)<=2*width
   check(samples-before==((not filtered or within)and 1 or 0),'wrapped distance to current or lead target')
  end
 end
 aim_tap:remove()
 phase='fragmented-shot-pools'
 -- Exercise every pattern, including multiple holes and a completely
 -- full pool. Each old view is marked so a stray write is detectable.
 for mask=0,1023 do
  clear()
  mem:write_u8(0x939e,1);mem:write_u8(0x92ae,32);mem:write_u8(0x908e,8)
  mem:write_u8(a.CAP_SHOT_MAX,10);mem:write_u8(0x9605,20);mem:write_u8(0x960a,8)
  mem:write_u8(0x9001,64);mem:write_u8(0x9010,255)
  mem:write_u8(0x9810,160);mem:write_u8(0x9813,64)
  local selected=nil
  for i=0,9 do
   local busy=(mask&(1<<i))~=0
   if not busy and not selected then selected=i end
   mem:write_u8(0x9330+16*i,busy and 255 or 0)
   mem:write_u32(0x9e50+4*i,0x11111111+i)
  end
  cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
  invoke(0x2bb3)
  for i=0,9 do
   local active=(mask&(1<<i))~=0 or selected==i
   check(mem:read_u8(0x9330+16*i)==(active and 255 or 0),'slot order')
   local v=0x9e50+4*i
   if i==selected then
    check(mem:read_u8(v)==160 and mem:read_u8(v+3)==64,'wrong shot view')
   else
    check(mem:read_u32(v)==0x11111111+i,'overwrote a different view')
   end
  end
 end
 phase='randomized-native-timer-reloads'
 for _,kind in ipairs({'AST','BEAM'})do for _,range in ipairs({{0,0},{1,1},{1,255},{20,40},{255,255}})do for sample=0,255,16 do
  clear();mem:write_u8(a['TUNE_'..kind..'_MIN'],range[1]);mem:write_u8(a['TUNE_'..kind..'_MAX'],range[2])
  local p=kind=='AST'and 0x906e or 0x92ce;mem:write_u8(p,77);cpu.state.R.value=sample
  invoke(a['TUNE_'..kind..'_ROLL']);local n=mem:read_u8(p)
  check(range[1]==0 and n==77 or range[1]>0 and n>=range[1]and n<=range[2],'timer within inclusive range / stock unchanged')
 end end end
 phase='real-asteroid-launch-and-countdown'
 clear();mem:write_u8(a.TUNE_AST_MIN,12);mem:write_u8(a.TUNE_AST_MAX,24)
 mem:write_u8(0x914e,1);mem:write_u8(0x9605,20);mem:write_u8(0x902e,1)
 invoke(0x4516)
 check(mem:read_u8(0x915e)==255 and mem:read_u8(0x9e20)==255,'asteroid allocates its dedicated record')
 check(mem:read_u8(0x906e)>=12 and mem:read_u8(0x906e)<=24,'asteroid schedules at actual appearance')
 mem:write_u8(0x906e,2);invoke(0x1686);invoke(0x1686);check(mem:read_u8(0x906e)==0,'asteroid native one-frame timer clock')
 invoke(a.TUNE_AST_END);check(mem:read_u8(0x906e)==0,'retirement does not restart configured start-to-start interval')
 phase='beam-width-angle-and-art'
 clear()
 cpu.state.IY.value=0x98a4
 for half=16,51 do for tick=0,7 do
  local center=(half*27+tick*13)%256
  mem:write_u8(0x932e,center);mem:write_u8(0x9400,tick);mem:write_u8(a.TUNE_HALF,half)
  invoke(a.TUNE_BEAM_SWEEP)
  check(mem:read_u8(0x98a7)==(center+tick*half//4-half)%256,'beam phase and wrap')
 end end
 for angle=0,255 do for ring=0,3 do
  mem:write_u8(0x98a4,ring*64+31);mem:write_u8(0x98a7,angle)
  local mask=(angle%2)*192
  cpu.state.DE.value=mask
  invoke(0x4b1e)
  check(mem:read_u8(0x98a6)==(mem:read_u8(0x4b44+angle//64)~mask),'beam color')
  check(mem:read_u8(0x98a5)==mem:read_u8(0x4b48+ring*8+((angle>>4)&7)),'beam glyph')
 end end
 phase='real-beam-placement-sweep-and-collision'
 -- Test the real width sampler across its full refresh-register period.
 clear();mem:write_u8(a.TUNE_WIDTH_EXTRA,35)
 local seen={}
 for sample=0,127 do
  cpu.state.BC.value=0;cpu.state.R.value=sample
  invoke(a.TUNE_BEAM_START)
  local width=mem:read_u8(a.TUNE_HALF)
  check(width>=16 and width<=51,'250 percent cap')
  seen[width]=true
 end
 for width=16,51 do check(seen[width],'missing width '..width) end
 for _,extra in ipairs({0,4,9,19,35})do
  for side=1,(extra==35 and 2 or 1)do for center=0,255,17 do
  clear();mem:write_u8(a.TUNE_BEAM_MIN,15);mem:write_u8(a.TUNE_BEAM_MAX,30);mem:write_u8(a.TUNE_WIDTH_EXTRA,extra)
  mem:write_u8(0x9605,20);mem:write_u8(0x92de,1);mem:write_u8(0x9610,3)
  for i,spec in ipairs({{0x9100,0x9874},{0x9170,0x9890},{0x91c0,0x98a4}})do
   mem:write_u16(0x9611+(i-1)*4,spec[1]);mem:write_u16(0x9613+(i-1)*4,spec[2])
  end
  mem:write_u8(0x900a,center);mem:write_u8(0x900b,center)
  invoke(0x4816);local half=mem:read_u8(a.TUNE_HALF)
  check(mem:read_u8(0x92be)==255,'native three-piece beam activated')
  check(half>=16 and half<=16+extra,'sampled endpoint separation range')
  check(mem:read_u8(0x9877)==(center+half)%256 and mem:read_u8(0x9893)==(center-half)%256,'actual endpoints share selected width')
  check(mem:read_u8(0x92ce)>=15 and mem:read_u8(0x92ce)<=30,'beam schedules at actual appearance')
  for phase_index=0,7 do
   mem:write_u8(0x9400,phase_index);cpu.state.IY.value=0x98a4
   invoke(a.TUNE_BEAM_SWEEP)
   local expected=(center+(phase_index*half)//4-half)%256
   check(mem:read_u8(0x98a7)==expected,'sweep spans actual endpoints')
  end
  -- Exercise both endpoint actors at the maximum configuration.
  local actor=side==1 and 0x9100 or 0x9170
  local view=side==1 and 0x9874 or 0x9890
  -- Existing endpoint collision follows the moved endpoint, not its old angle.
  mem:write_u8(0x9000,255);mem:write_u8(0x9001,mem:read_u8(view+3));mem:write_u8(view,0x29)
  mem:write_u8(actor+1,255);cpu.state.IX.value=actor;cpu.state.IY.value=view
  mem:write_u8(actor+3,0x40)
  invoke(0x4954);check(mem:read_u8(0x9000)==0xf0,'ship collision follows widened endpoint')
  check(mem:read_u8(actor+3)==0x29 and mem:read_u8(view)==0x28,'beam feeds the prior radius into the next step')
  mem:write_u8(0x9400,0);mem:write_u8(actor+1,255);mem:write_u8(0x92fe,2)
  mem:write_u8(0x98a4,255)
  mem:write_u8(0x9300,255);mem:write_u8(0x9900,mem:read_u8(view));mem:write_u8(0x9903,mem:read_u8(view+3))
  invoke(0x49c2)
  check(mem:read_u8(0x9300)==0xf0 and mem:read_u8(actor+1)==0x20,'player shot hits widened endpoint')
  check(mem:read_u8(0x98a4)==0 and mem:read_u8(0x92fe)==2,'endpoint hit clears sweep before native death countdown')
  for tick=1,32 do invoke(0x4954)end
  check(mem:read_u8(0x92fe)==1,'endpoint retires once after native death countdown')
  for _,offset in ipairs({0,32})do
   mem:write_u8(0x9000,255);mem:write_u8(0x9001,(mem:read_u8(0x98a7)+offset)%256)
   cpu.state.IY.value=0x98a4;cpu.state.AF.value=0x2800
   invoke(0x4917)
   check(mem:read_u8(0x9000)==(offset==0 and 0xf0 or 255),'sweep collision follows its displayed angle, with a genuine miss')
  end
  end end
 end
 phase='configured-beam-half-rate-clock'
 clear();mem:write_u8(0x92ce,2);mem:write_u8(0x9400,0);invoke(0x1686);check(mem:read_u8(0x92ce)==2,'beam clock even phase')
 mem:write_u8(0x9400,1);invoke(0x1686);invoke(0x1686);check(mem:read_u8(0x92ce)==0,'beam clock odd phase')
 phase='warm-reset-bootstrap'
 override=nil;sub:write_u8(0x2000,1);cpu.state.PC.value=0x04ea
 for i=1,180 do coroutine.yield()end
 bootstrap();phase='done'
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1;if frames<300 then return end
 local ok,err=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(err)end
 -- Include all 36 half-widths, the sampler period and the wider collision cases.
 if not ok or coroutine.status(co)=='dead'or frames>19000 then
  local f=assert(io.open('result.json','w'));f:write(string.format('{"passed":%s,"phase":%q,"frames":%d,"checks":%d,"errors":[',tostring(ok and phase=='done'),phase,frames,checks))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close();m:exit()
 end
end)
