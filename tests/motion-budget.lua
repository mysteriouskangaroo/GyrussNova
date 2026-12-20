-- Diagnostic only: original clocks and native inputs. Optional lower admission
-- limits substitute compiled table DATA reads, never instructions or CPU state.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_BUDGET_CONFIG')))
local taps={};local pending={};local returns={};local totals={};local maxima={};local counts={};local frames=0
local caps={};local actor_states={}
local function tap(a,name,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,name,function()
  local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end
 end)
end
local funcs={{0x2339,'routed_actors'},{0x2518,'actor'},{0xa6bb,'clock_wrapper'},
 {0x4f80,'clock_frame'},{0x2190,'enemy_bullets'},{0x590e,'collisions'},
 {0x324b,'center_allocator'},{0x9a00,'expanded_allocator'},{0x22f3,'all_enemies'},
 {0x4516,'asteroid'},{0x4816,'beam'},{0x3831,'native_stars'},{0x9eb7,'adaptive_stars'},
 {0x4edb,'vector'},{0x2d81,'actor_view'},{0x26cf,'entry_route'},
 {0x3171,'chance_view'},{0x52eb,'warning_forecast'},{0x0ea1,'misc_frame'},
 {0x09a6,'wave_completion'},{0x0dba,'wave_advance'},{0x0e43,'stage_cleanup'},
 {0x09d2,'save_parked'},{0x41d3,'early_profile'},{0x3349,'prog_init'},
 {0x35af,'ring_destinations'},{0x4b7c,'stage_tail'},{0x1136,'warning_tail'},
 {0x9b68,'private_cleanup'},{0x9adb,'profile_load'}}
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
local nmi_stack={};local completed={regular={},chance={},regular_single={},chance_single={}};local nested=0
tap(0x0103,'budget-nmi-start',function()
 if #nmi_stack>0 then nested=nested+1;for _,n in ipairs(nmi_stack)do n.nested=true end end
 nmi_stack[#nmi_stack+1]={start=emu.time(),totals={},board=mem:read_u8(0x9609)+1,
  chance=mem:read_u8(0x91ae)~=0,live=mem:read_u8(0x9669)~=0}
 for k,v in pairs(totals)do nmi_stack[#nmi_stack].totals[k]=v end
end)
tap(0x01a8,'budget-nmi-end',function()
 local n=table.remove(nmi_stack);if not n or not n.live or frames<900 then return end
 local us=(emu.time()-n.start)*1000000;local kind=n.chance and'chance'or'regular'
 local function record(r)
  r.count=(r.count or 0)+1;r.over=(r.over or 0)+(us>16500.0165 and 1 or 0)
  if not r.peak_us or us>r.peak_us then
   r.peak_us=us;r.board=n.board;r.frame=frames;r.sections={}
   for k,v in pairs(totals)do r.sections[k]=v-(n.totals[k]or 0)end
   r.entry_ticks=mem:read_u8(0x9e43);r.enemy_ticks=mem:read_u8(0x9e47)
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
 local f=assert(io.open('motion-budget.json','w'))
 f:write(json({frames=frames,nested=nested,completed=completed,function_max_us=maxima,
  function_total_us=totals,function_counts=counts,effective_bullet_center_caps=caps,pending=#pending}));f:close()
end)
dofile(assert(os.getenv('GYRUSS_BUDGET_GAMEPLAY')))
