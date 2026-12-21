-- Bounds/retired-slot canaries for source-built private-pool reductions.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_POOL_SCAN_CONFIG')))
local frames,checks=0,0;local phase='boot';local errors={}
local subcpu=m.devices[':sub'];local sub=subcpu.spaces.program
local cursor,ready=nil,false
local renderer=sub:install_read_tap(0xfa00,0xfa00,'pool-paired-cursor',function()
 local pc=subcpu.state.PC.value
 if phase=='render' and (pc==0xfa00 or pc==0xfa01) and not cursor then
  cursor=subcpu.state.U.value
 end
end)
local done={}
for _,pc in ipairs({0xf135,0xf202})do
 done[#done+1]=sub:install_read_tap(pc,pc,'pool-converted-'..pc,function()
  local seen=subcpu.state.PC.value
  if phase=='render' and (seen==pc or seen==pc+1) then ready=true;sub:write_u8(0x6701,0)end
 end)
end
local function rb(a)return mem:read_u8(a)end
local function wb(a,v)mem:write_u8(a,v)end
local function check(v,s)checks=checks+1;assert(v,phase..': '..s)end
local function invoke(pc)
 wb(0xc000,0);wb(0xc180,0);wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state.SP.value=0x9ff0;cpu.state.PC.value=pc
 coroutine.yield();check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,'native return')
end
local function clear()
 for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then wb(a,0)end end
 for a=0x9e00,0x9eaf do wb(a,0)end
 wb(0x9000,255);wb(0x9001,64);wb(0x9669,1);wb(0x9b2d,0)
end
local co=coroutine.create(function()
 wb(0xc180,0);m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 phase='updater-declarations'
 check(rb(0x235d)==cfg.extra,'compiled mover count')
 check(rb(0x21a5)==cfg.bullets and rb(0x5933)==cfg.bullets,'compiled shot update/hit counts')
 phase='private-mover-canaries';clear()
 for i=0,2 do local a=0x9e00+16*i;local v=0x9e80+8*i
  wb(a,255);wb(a+1,64);wb(a+7,100);wb(a+10,1);wb(v,145);wb(v+3,67)
 end
 invoke(0x2339);check(rb(0x922e)==cfg.extra,'only compiled movers counted')
 for i=0,2 do check(rb(0x9e07+16*i)==(i<cfg.extra and 99 or 100),'retired movers must not tick')end
 phase='shot-canaries';clear()
 for i=0,9 do local a=0x9330+16*i;local v=0x9e50+4*i
  wb(a,255);wb(a+5,10);wb(a+7,254);wb(v,145);wb(v+3,67)
 end
 invoke(0x2190)
 for i=0,9 do check(rb(0x9e50+4*i)==(i<cfg.bullets and 143 or 145),'retired shots must not move')end
 phase='shared-copy-canaries';clear()
 for a=0x9e50,0x9ea7 do wb(a,a&255)end
 for a=0xa177,0xa1d7 do wb(a,0xcc)end
 wb(0x94a0,0x5a);cpu.state.HL.value=0x94a0;cpu.state.DE.value=0xa177;cpu.state.BC.value=1
 invoke(0x9abb);check(rb(0xa177)==0x5a,'displaced native suffix')
 for i=0,47 do check(rb(0xa180+i)==(i<cfg.bullets*4 and(0x50+i)or 0xcc),'bullet copy/gap')end
 for i=0,39 do check(rb(0xa1b0+i)==(i<(cfg.dedicated and 3 or cfg.extra)*8 and(0x80+i)or 0xcc),'mover copy/gap')end
 if cfg.dedicated then
  phase='private-collisions'
  for i=0,1 do
   for _,entry in ipairs({0x5b53,0x5b66,0x5943})do
    clear();local a=0x9e00+i*16;local v=0x9e80+i*8
    wb(a,255);wb(a+10,3);wb(v,40);wb(v+3,64)
    cpu.state.HL.value=0x4028;cpu.state.DE.value=0x0510
    invoke(entry);check(rb(a)==(i<cfg.extra and 240 or 255),'active versus retired attacker')
   end
  end
  for i=0,9 do
   clear();local a=0x9330+16*i;local v=0x9e50+4*i
   wb(a,255);wb(v,40);wb(v+3,64)
   invoke(0x5921);check(rb(0x9000)==(i<cfg.bullets and 240 or 255),'shot/ship collision bounds')
  end
  clear();wb(0x9e20,255);invoke(0x9b8f);check(cpu.state.AF.value>>8==255,'asteroid still blocks completion')
 end
 phase='density-admission';clear()
 for stage=0,255 do for entry=0,1 do
  wb(0x9609,stage);wb(0x9601,entry);invoke(0x9adb)
  check(rb(0x9eae)<=cfg.extra,'private allocation cannot reach retired slot')
  check((rb(0x9ead)&15)<=10,'native prefix stays in ten records')
  check(rb(0x9eaf)<=cfg.bullets,'shot admission cannot reach retired slot')
 end end
 if cfg.dedicated then
  assert(renderer and done[1] and done[2])
  phase='render'
  for _,bank in ipairs({0x6000,0x6200})do for death=0,1 do
   for i=0,511 do sub:write_u8(bank+i,0)end
   for i=0,9 do local v=bank+0x180+4*i
    sub:write_u8(v,128);sub:write_u8(v+1,62);sub:write_u8(v+2,8);sub:write_u8(v+3,64)
   end
   sub:write_u8(0x6700,bank==0x6200 and 1 or 0)
   sub:write_u8(0x67fc,0);sub:write_u8(0x67fd,death);sub:write_u8(0x67ff,1)
   cursor=nil;ready=false
   sub:write_u8(0x6701,1);sub:write_u8(0x6702,1);sub:write_u8(0x2000,1)
   for i=1,4 do coroutine.yield();if ready then break end end
   check(ready and cursor==bank+0x1b0,'paired cursor '..tostring(cursor)..' bank '..bank)
   for i=0,9 do local v=bank+0x180+4*i
    local changed=sub:read_u8(v)~=128 or sub:read_u8(v+3)~=64
    check(changed==(i<cfg.bullets and death==0),'active/retired bullet conversion '..i)
   end
  end end
 end
 phase='done'
end)
emu.register_frame_done(function()
 frames=frames+1;if frames<700 then return end
 local ok,e=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(e)end
 if not ok or coroutine.status(co)=='dead'then
  local f=assert(io.open('result.json','w'))
  f:write(string.format('{"passed":%s,"phase":%q,"checks":%d,"frames":%d,"errors":[',tostring(ok and phase=='done'),phase,checks,frames))
  for i,s in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',s))end
  f:write(']}');f:close();m:exit()
 end
end)
