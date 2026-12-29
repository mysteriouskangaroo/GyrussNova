-- Exact-package attract/game-over/initials lifecycle observation.
-- Initials scenario seeds score RAM once; all deaths and confirmation inputs
-- then run normally. No ROM, PC, clock, life or collision-state changes.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_STABILITY_CONFIG')))
local frames,resets,seeded,entered,finished=0,0,false,false,false
local entered_frame=nil;local stop=false;local history={};local failures={};local modes={};local writes={};local taps={}
local min_stack=0xa000;local deaths=0;local last_mode=nil;local confirmations=0
local function tap(a,name,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,name,function()
  local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end
 end)
end
local function event(a)
 local r={address=a,frame=frames,af=cpu.state.AF.value,sp=cpu.state.SP.value,
  mode=mem:read_u8(0x942b),state=mem:read_u8(0x942c),stack={}}
 for i=0,7 do r.stack[#r.stack+1]=mem:read_u16((r.sp+2*i)%65536)end
 return r
end
for _,a in ipairs(cfg.branches)do tap(a,'stability-branch-'..a,function()
 history[#history+1]=event(a);if #history>24 then table.remove(history,1)end
end)end
for _,a in ipairs({0,0x4ea})do tap(a,'stability-reset-'..a,function()
 if frames>700 then resets=resets+1;failures[#failures+1]=event(a);stop=true end
end)end
tap(0x0a1a,'stability-initials-entry',function()if mem:read_u8(0x9669)~=0 and not entered then entered=true;entered_frame=frames end end)
taps[#taps+1]=mem:install_write_tap(0x9000,0x9000,'stability-deaths',function(a,d)
 if seeded and d==0xf0 and mem:read_u8(a)==255 then deaths=deaths+1 end
end)
taps[#taps+1]=mem:install_write_tap(0x941a,0x941a,'stability-initials-confirmations',function(a,d)
 local old=mem:read_u8(a)
 if entered and old>=1 and old<=3 and d==old-1 then confirmations=confirmations+1 end
end)
taps[#taps+1]=mem:install_write_tap(0x9e00,0x9fff,'stability-stack',function(a)
 local sp=cpu.state.SP.value;if a>=sp-2 and a<=sp+1 then min_stack=math.min(min_stack,a)end
end)
for _,r in ipairs({{0x9680,0x9719},{0xa720,0xa7ef},{0x9a00,0x9aff},{0x9b68,0x9bff},{0x9eb0,0x9f17},{0x9f1a,0x9f9d}})do
 taps[#taps+1]=mem:install_write_tap(r[1],r[2],'stability-immutable-'..r[1],function(a,d)
  if frames>700 and #writes<16 then local e=event(cpu.state.PC.value);e.write=a;e.data=d;writes[#writes+1]=e end
 end)
end
local function json(v)
 if type(v)=='boolean'or type(v)=='number'then return tostring(v)end
 if type(v)=='string'then return string.format('%q',v)end
 local t={};local list=#v>0
 for k,x in pairs(v)do t[#t+1]=(list and ''or string.format('%q:',k))..json(x)end
 return(list and '['or '{')..table.concat(t,',')..(list and ']'or '}')
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 local sys=m.ioport.ports[':SYSTEM'].fields;local p1=m.ioport.ports[':P1'].fields
 if cfg.scenario=='initials'then
  m.ioport.ports[':DSW2'].fields['Lives'].user_value=3
  m.ioport.ports[':DSW2'].fields['Difficulty'].user_value=0
  if frames==600 then sys['Coin 1']:set_value(1)elseif frames==606 then sys['Coin 1']:set_value(0)end
  if not seeded and mem:read_u8(0x9669)~=0 and mem:read_u8(0x9000)==255 then
   local n=12345678
   for i=0,2 do local b=n%100;mem:write_u8(0x9b30+i,(b//10)*16+b%10);n=n//100 end
   mem:write_u8(0x9b33,n%10);mem:write_u8(0x9b34,n//10);seeded=true
  end
  -- Drive Start once per frame so an idle initials input cannot cancel game start.
  local start_game=frames>=660 and frames<666
  local confirm=entered and frames>entered_frame+180 and frames%30<5 and not finished
  sys['1 Player Start']:set_value((start_game or confirm) and 1 or 0)
  if entered and (mem:read_u8(0x942b)~=3 or mem:read_u8(0x942c)~=10) and frames>entered_frame+240 then finished=true end
 end
 local mode=mem:read_u8(0x942b)*256+mem:read_u8(0x942c)
 if mode~=last_mode and #modes<200 then modes[#modes+1]={frame=frames,mode=mode};last_mode=mode end
 if stop or frames>=cfg.frames then
  local r={scenario=cfg.scenario,frames=frames,resets=resets,seeded=seeded,initials_entered=entered,initials_finished=finished,
   initials_confirmations=confirmations,deaths=deaths,minimum_stack_address=min_stack,immutable_writes=writes,reset_events=failures,last_branches=history,modes=modes}
  local f=assert(io.open('result.json','w'));f:write(json(r));f:close();m:exit()
 end
end)
