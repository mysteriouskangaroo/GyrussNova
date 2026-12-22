-- Observe real formation awards, per-player life progression and queue capacity.
-- Optional declared fixture marks whole entry cohorts hit through nativeF0.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local subcpu=m.devices[":sub"];local sub=subcpu.spaces["program"]
local seeded=os.getenv("GYRUSS_BONUS_SEED")=="1";local seed_applied=false
local expected={[0]=0,[1]=0};local pending=nil;local errors,taps={},{}
local regular,chance,deaths,carries,max_award,popups=0,0,0,0,0,0
local last_stage=nil;local frames=0;local reserved={[0x56]=true,[0x57]=true,[0x81]=true,[0x95]=true}
local forced_groups,forced_death=0,false;local cohorts={};local snapshot_at=nil;local snapshot=false
local function fail(s)if #errors<12 then errors[#errors+1]=s end end
local function readtap(space,device,a,name,fn)
 taps[#taps+1]=space:install_read_tap(a,a,name,function()
  local pc=device.state["PC"].value;if pc==a or pc==a+1 then fn()end
 end)
end
readtap(mem,cpu,0x2a8d,"progressive-regular-award",function()
 if mem:read_u8(0x9669)==0 then return end
 local player=mem:read_u8(0x9662)
 local idx=mem:read_u8(0x961e)&127
 if idx~=expected[player] or idx>8 then fail("regular progression lost across wave/life")end
 local stage=mem:read_u8(0x9609)
 if last_stage and stage~=last_stage and idx>0 then carries=carries+1 end
 last_stage=stage
 pending={index=idx,player=player,regular=true};regular=regular+1
 expected[player]=math.min(idx+1,8)
end)
readtap(mem,cpu,0x2abd,"progressive-chance-award",function()
 if mem:read_u8(0x9669)==0 then return end
 pending={index=mem:read_u8(0x961e)>=128 and 8 or math.min(mem:read_u8(0x9609)//4,8),player=mem:read_u8(0x9662),regular=false}
 chance=chance+1
end)
readtap(mem,cpu,0x2b31,"progressive-award-queued",function()
 if not pending then return end
 local count=pending.index+2;local tail=mem:read_u8(0x9432)
 for i=1,count do
  local a=0x9500+(tail-2*i)%64
  if mem:read_u8(a)~=4 or mem:read_u8(a+1)~=6 then fail("formation bonus queue dropped/misencoded an award")end
 end
 if pending.regular then
  max_award=math.max(max_award,500*count)
  if count==10 and not snapshot_at then snapshot_at=frames+2 end
 end
 if (mem:read_u8(0x961e)&127)~=expected[pending.player]then fail("chance award or completion changed next bonus")end
 pending=nil
end)
readtap(mem,cpu,0x091a,"progressive-life-reset",function()
 if mem:read_u8(0x9669)==0 then return end
 deaths=deaths+1;local p=mem:read_u8(0x9662);expected[p]=0
 if (mem:read_u8(0x961e)&127)~=0 then fail("death did not reset next bonus")end
end)
for _,address in ipairs({0xf273,0xf2dc,0xf386,0xf3f1,0xf670})do
 readtap(sub,subcpu,address,"progressive-sprite-allocation-"..address,function()
  local u=subcpu.state["U"].value
  if sub:read_u8(u)==0 then return end
  local code=sub:read_u8(u+1);local attr=sub:read_u8(u+2)
  if not reserved[code]or attr&32~=0 then return end
  local offset=u%512
  if offset<0x10 or offset>0x58 or(offset-0x10)%8~=0 or(attr~=0x48 and attr~=0x88)then
   fail(string.format("reserved low sprite%02X used by non-popup %04X attr%02X",code,u,attr))
  else popups=popups+1 end
 end)
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if snapshot_at and frames>=snapshot_at and not snapshot then m.video:snapshot();snapshot=true end
 if seeded and mem:read_u8(0x9669)~=0 and mem:read_u8(0x9000)==255 and mem:read_u8(0x91ae)==0 then
  local stage,batch=mem:read_u8(0x9609),mem:read_u8(0x960d)
  local key=stage*4+batch
  if mem:read_u8(0x9601)~=0 and not cohorts[key]then
   local alive,has_entry={},false
   for a=0x9010,0x90a0,16 do
    if mem:read_u8(a)==255 and mem:read_u8(a+10)<=2 then
     alive[#alive+1]=a;if mem:read_u8(a+10)==1 then has_entry=true end
    end
   end
   if #alive>0 and #alive==mem:read_u8(0x91fe)and has_entry then
    -- Test-only simultaneous hits; original hit/death/clear/score work follows.
    for _,a in ipairs(alive)do mem:write_u8(a,240)end
    cohorts[key]=true;forced_groups=forced_groups+1;seed_applied=true
   end
  end
  if regular>=10 and max_award==5000 and not forced_death then
   mem:write_u8(0x9000,240);forced_death=true
  end
 end
 if frames%60==0 then
  local f=assert(io.open("formation-bonus-observer.json","w"))
  f:write(string.format('{"passed":%s,"regular_awards":%d,"chance_awards":%d,"death_resets":%d,"cross_wave_awards":%d,"largest_award":%d,"reserved_popup_samples":%d,"seed_applied":%s,"forced_entry_cohorts":%d,"forced_death":%s,"cap_snapshot":%s,"errors":[',tostring(#errors==0),regular,chance,deaths,carries,max_award,popups,tostring(seed_applied),forced_groups,tostring(forced_death),tostring(snapshot)))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close()
 end
end)
if os.getenv("GYRUSS_BONUS_OBSERVER_ONLY")~="1"then dofile(assert(os.getenv("GYRUSS_GAMEPLAY_SCRIPT")))end
