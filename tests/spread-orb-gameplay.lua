-- Declared fixture: seed later group once, hit all its departed orbs together.
-- No score, ROM, PC, clocks or allocation writes. Temporarily retain the ship
-- until the seeded group is scored, then return to ordinary native deaths.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local seed=tonumber(os.getenv('GYRUSS_ORB_AWARD_SEED'));local taps,errors={},{}
local frames=0;local seeded,hit=false,false;local slots,expected=nil,0;local pending=nil
local awards,total,max_nmi,max_award_nmi,nested=0,0,0,0,0;local nmi=nil;local award_frame=false
local popups={};local snapshot_at=nil;local snapshot=false
local function rb(a)return mem:read_u8(a)end
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()
 local p=cpu.state.PC.value;if p==a or p==a+1 then fn()end
end)end
tap(0x3481,'spread-award-seed',function()
 if not seeded and rb(0x9669)~=0 and rb(0x9000)==255 and rb(0x9601)==0 and rb(0x9070)==0 and rb(0x9080)==0 and rb(0x9090)==0 then
  mem:write_u8(0x900f,seed);seeded=true
  slots=seed==3 and{0x9060,0x9070,0x9080,0x9090}or{0x9070,0x9080,0x9090}
 end
end)
taps[#taps+1]=mem:install_write_tap(0x9000,0x9000,'spread-award-retain-ship',function(a,d)
 if rb(0x9669)~=0 and awards<(seed==3 and 4 or 3) and d==0xf0 and rb(a)==255 then return 255 end
end)
local function selected()
 if not hit or awards>=#slots then return end
 local actor=cpu.state.IX.value;local ours=false
 for _,p in ipairs(slots)do if p==actor then ours=true end end
 if not ours then return end
 if rb(0x928e)~=expected then fail('spread group did not start at zero/advance by destruction order')end
 pending=expected;expected=expected+1;award_frame=true
end
tap(0x5192,'spread-normal-orb-selected',selected)
tap(0x2af1,'spread-powerup-orb-selected',selected)
tap(0x2b31,'spread-popup-queued',function()
 if pending==nil then return end
 local i=pending;local shadow=cpu.state.IY.value
 if rb(shadow+1)~=0x2c+i then fail('wrong actual orb popup glyph')end
 --2B31 precedes the native orientation store. Check final attributes after
 -- the NMI returns, rather than mistaking the old orb palette for a popup.
 popups[#popups+1]=shadow
 local tail=rb(0x9432)
 for j=1,3+i do
  local p=0x9500+(tail-2*j)%64
  if rb(p)~=4 or rb(p+1)~=6 then fail('orb points missing from native queue')end
 end
 awards=awards+1;total=total+1500+500*i;pending=nil
 if awards==#slots then snapshot_at=frames+4 end
end)
tap(0x103,'spread-award-nmi',function()if nmi then nested=nested+1 end;nmi=emu.time();award_frame=false end)
tap(0x1a8,'spread-award-nmi-end',function()
 if nmi then local dt=emu.time()-nmi;max_nmi=math.max(max_nmi,dt)
  if award_frame then max_award_nmi=math.max(max_award_nmi,dt)end;nmi=nil
 end
end)
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 for _,shadow in ipairs(popups)do
  if rb(shadow+2)~=0x48 and rb(shadow+2)~=0x88 then fail('wrong completed orb popup orientation')end
 end
 popups={}
 if snapshot_at and not snapshot and frames>=snapshot_at then m.video:snapshot();snapshot=true end
 if seeded and not hit then
  local ready=rb(0x9601)==0 and rb(0x900f)>=3
  for _,p in ipairs(slots)do if rb(p)~=255 or rb(p+10)~=9 then ready=false end end
  if ready then for _,p in ipairs(slots)do mem:write_u8(p,0xf0)end;hit=true end
 end
 if frames%60==0 then
  local passed=#errors==0 and seeded and hit and awards==#slots and total==(seed==3 and 9000 or 6000)and max_award_nmi>0 and max_nmi<1/60.606 and nested==0
  local f=assert(io.open('spread-orb-observer.json','w'))
  f:write(string.format('{"passed":%s,"seed":%d,"hit_fixture":%s,"awards":%d,"queued_points":%d,"max_nmi_us":%.3f,"max_award_nmi_us":%.3f,"nested_nmi":%d,"errors":[',tostring(passed),seed,tostring(hit),awards,total,max_nmi*1000000,max_award_nmi*1000000,nested))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close()
 end
end)
dofile(assert(os.getenv('GYRUSS_GAMEPLAY_SCRIPT')))
