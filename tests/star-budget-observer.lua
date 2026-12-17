-- Read-only measurement. Counterfactual queue filtering never changes the ROM,
-- game RAM, CPU registers, clocks, sprite queues or displayed scene.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local subcpu=m.devices[':sub'];local sub=subcpu.spaces.program
local taps={};local pending={};local frame=0;local star_us=0;local nmi=nil
local r={calls=0,unmatched_returns=0,max_main_star_us=0,max_nmi_us=0,
 star_us_at_max_nmi=0,queue_observations=0,decorative_pieces=0,
 gameplay_tail_now=0,gameplay_tail_half_stars=0,gameplay_tail_no_stars=0}
local expanded=mem:read_u16(0x08c6)==0x9a00
local function tap(space,device,a,name,fn)
 taps[#taps+1]=space:install_read_tap(a,a,name,function()
  local pc=device.state.PC.value;if pc==a or pc==a+1 then fn()end
 end)
end
for _,pair in ipairs({{0x3a37,0x3a69},{0x39b1,0x39f6},{0x3938,0x396c}})do
 local entry,ret=pair[1],pair[2]
 tap(mem,cpu,entry,'star-cost-entry-'..entry,function()
  pending[cpu.state.SP.value]={entry=entry,start=emu.time()}
 end)
 tap(mem,cpu,ret,'star-cost-return-'..ret,function()
  local sp=cpu.state.SP.value;local p=pending[sp]
  if p and p.entry==entry then
   star_us=star_us+(emu.time()-p.start)*1000000+10/3.072
   pending[sp]=nil;r.calls=r.calls+1
  else r.unmatched_returns=r.unmatched_returns+1 end
 end)
end
tap(mem,cpu,0x0103,'star-budget-nmi-entry',function()nmi=emu.time();star_us=0 end)
tap(mem,cpu,0x01a8,'star-budget-nmi-return',function()
 if not nmi then return end
 local us=(emu.time()-nmi)*1000000
 r.max_main_star_us=math.max(r.max_main_star_us,star_us)
 if us>r.max_nmi_us then r.max_nmi_us=us;r.star_us_at_max_nmi=star_us end
 nmi=nil
end)
local function decorative(index,code,attr)
 if code~=0x26 or(attr&0x20)~=0 then return false end
 if index>=0x4e and index<=0x5d then return attr>=4 and attr<=7 end
 if index>=0x18 and index<=0x3b then return mem:read_u8(0x90b0+(index-0x18)*16)==0 end
 -- In the trial these original eight outputs only hold native stars/debris;
 -- actual enemy shots moved to0180+. Death debris uses other art and is kept.
 if index>=0x46 and index<=0x4d then return expanded or mem:read_u8(0x9330+(index-0x46)*16)==0 end
 return false
end
local function queue(base,bank)
 if mem:read_u8(0x9669)==0 then return end
 r.queue_observations=r.queue_observations+1
 for bucket,cap in ipairs({23,41,41,23})do
  local q=base+(bucket-1)*64;local n=sub:read_u8(q)
  local half_count,no_count,stars=0,0,0
  for j=1,n do
   local index=sub:read_u8(q+j);local a=bank+index*4
   local code,attr=sub:read_u8(a+1),sub:read_u8(a+2)
   local star=decorative(index,code,attr)
   if star then
    stars=stars+1;r.decorative_pieces=r.decorative_pieces+1
    if stars%2==1 then half_count=half_count+1 end
   else half_count=half_count+1;no_count=no_count+1 end
   local y=241-sub:read_u8(a+3);local visible=y<=239 and y+15>=16
   if visible and not star then
    if j>cap then r.gameplay_tail_now=r.gameplay_tail_now+1 end
    if half_count>cap then r.gameplay_tail_half_stars=r.gameplay_tail_half_stars+1 end
    if no_count>cap then r.gameplay_tail_no_stars=r.gameplay_tail_no_stars+1 end
   end
  end
 end
end
for _,v in ipairs({{0xf135,0x6400,0x6000},{0xf202,0x6500,0x6200}})do
 tap(sub,subcpu,v[1],'star-budget-queue-'..v[1],function()queue(v[2],v[3])end)
end
emu.register_frame_done(function()assert(taps);frame=frame+1 end)
emu.register_stop(function()
 local f=assert(io.open('star-budget.json','w'));local rows={}
 for k,v in pairs(r)do rows[#rows+1]=string.format('%q:%.6f',k,v)end
 f:write('{"frames":'..frame..','..table.concat(rows,',')..'}\n');f:close()
end)
dofile(assert(os.getenv('GYRUSS_STAR_BASE_OBSERVER')))
