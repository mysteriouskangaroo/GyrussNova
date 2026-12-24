-- Observe actual tile codes, color/bank/flip bits and erasure in ordinary gameplay.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local taps,rows,errors={},{},{}
local frame,palette_calls=0,0
local function fail(s)if #errors<10 then errors[#errors+1]=s end end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()
 local pc=cpu.state["PC"].value;if pc==a or pc==a+1 then fn()end
end)end
-- Independent expectations: a corrupt text pointer must not also change
-- the expected glyphs. All three opening announcements are for Meptune.
local glyph={[" "]=0x83,["1"]=0x17,["2"]=0x8f,["3"]=0x73,
 W=0x2a,A=0xee,R=0x6d,P=0xfa,S=0x37,T=0x39,O=0xb1,H=0x7f,E=0x0f,
 M=0x3a,N=0x47,U=0xf5,G=0x9d}
local function literal(dest,str,expected)
 for i=1,#str do expected[dest]=assert(glyph[str:sub(i,i)]);dest=dest-32 end
end
local approach,erased,bonus_cleanup,banner
local approach_samples=0
if nova then
 tap(0x0d6b,"bonus-totals-erased",function()
  if mem:read_u8(0x9669)==0 then return end
  for _,a in ipairs({0x8652,0x8632,0x85b2,0x8592,0x85d2,0x8672})do
   if mem:read_u8(a)~=0x83 then fail(string.format("bonus score residue at %04X",a))end
  end
  bonus_cleanup=true
 end)
end
local function text(id,expected)
 local p=mem:read_u16(0x40a6+id*2);local dest=mem:read_u16(p);p=p+3
 for i=1,64 do local v=mem:read_u8(p);if v==0x9e then return end;expected[dest]=v;dest=dest-32;p=p+1 end
 fail("unterminated caption record")
end
tap(0x38,"caption-render-start",function()
 if mem:read_u8(0x9669)==0 then return end
 local de=cpu.state["DE"].value;local stage=mem:read_u8(0x9609)
 if nova and de==0x120 and not approach then approach=frame end
 if nova and de==0x320 and approach and not erased then erased=frame end
 if nova and de==0x114 and approach and not banner then
  banner=frame
  if erased~=frame then fail("planet erase must coincide with chance banner")end
 end
 if stage<3 and de>=0x12c and de<=0x12e and not rows[stage]then
  local expected={};for i=0,21 do expected[0x8734-i*32]=0x83 end
  if nova then
   literal(0x8734,({"3 WARPS TO THE MEPTUNE","2 WARPS TO THE MEPTUNE"," 1 WARP TO THE MEPTUNE"})[stage+1],expected)
  else
   text(de&255,expected);text(0x26+math.floor(mem:read_u8(0x960b)/4),expected)
  end
  rows[stage]={frame=frame,id=de,expected=expected,draw_samples=0,erase_samples=0}
 end
end)
tap(0x25ca,"caption-palette-value",function()
 if mem:read_u8(0x9669)==0 then return end
 local total=mem:read_u8(0x9609)
 local phase=nova and total%4 or(total+1)%4
 if phase==3 then fail("caption color called during chance phase");return end
 local mode=(mem:read_u8(0x9400)>>3)&3
 local expected=mem:read_u8(0x25cf+phase*4+mode)
 local actual=cpu.state["AF"].value>>8
 palette_calls=palette_calls+1
 if actual~=expected or(actual&0xf0)~=0 then fail(string.format("bad caption palette stage%d expected%02X actual%02X",total,expected,actual))end
end)
emu.register_frame_done(function()
 assert(taps);frame=frame+1
 local stage=mem:read_u8(0x9609);local r=rows[stage];local mode=mem:read_u8(0x942c)
 if approach and frame>=approach+3 and (not erased or frame==erased+5)then
  if not erased then approach_samples=approach_samples+1 end
  local expected={}
  literal(0x870a,erased and string.rep(" ",17)or "GO TO THE MEPTUNE",expected)
  for a,v in pairs(expected)do
   if mem:read_u8(a)~=v or (mem:read_u8(a-0x400)&0xe0)~=0 then fail(string.format("approach glyph or cleanup at %04X",a))end
  end
  if frame==approach+10 or frame==approach+100 or erased then m.video:snapshot()end
 end
 if r then
  local age=frame-r.frame
  -- Resume banners intentionally omit the original warp caption after its cleanup.
  if age>=3 and mode==5 and not r.cleanup_frame then
   for a,v in pairs(r.expected)do if mem:read_u8(a)~=v then fail(string.format("caption glyph mismatch stage%d %04X",stage,a))end end
   for i=0,21 do if(mem:read_u8(0x8334-i*32)&0xe0)~=0 then fail("caption selected alternate bank or flip")end end
   r.draw_samples=r.draw_samples+1
   if age==10 then m.video:snapshot()end
  end
  if mode==6 and not r.cleanup_frame then r.cleanup_frame=frame end
  if r.cleanup_frame and frame>=r.cleanup_frame+3 and(mode==6 or mode==7)then
   for i=0,21 do local a=0x8734-i*32
    if mem:read_u8(a)~=0x83 or(mem:read_u8(a-0x400)&0xe0)~=0 then fail(string.format("caption residue stage%d at%04X",stage,a))end
   end
   r.erase_samples=r.erase_samples+1
   if frame==r.cleanup_frame+5 then m.video:snapshot()end
  end
 end
 if frame%60==0 then
  local count=0;local satisfied=palette_calls>0 and (not nova or (erased~=nil and erased==banner and approach_samples>100 and frame>=erased+5 and bonus_cleanup==true))
  for _,v in pairs(rows)do count=count+1;if v.draw_samples==0 or v.erase_samples==0 then satisfied=false end end
  if count<(nova and 3 or 2)then satisfied=false end
  local f=assert(io.open("warp-caption-observer.json","w"));f:write('{"passed":'..tostring(satisfied and #errors==0)..',"palette_writes_checked":'..palette_calls..',"approach_samples":'..approach_samples..',"captions":[')
  local sep=false;for stage,v in pairs(rows)do if sep then f:write(',')end;sep=true;f:write(string.format('{"stage":%d,"text_id":%d,"draw_samples":%d,"erase_samples":%d}',stage,v.id,v.draw_samples,v.erase_samples))end
  f:write('],"errors":[');for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end;f:write(']}');f:close()
 end
end)
dofile(assert(os.getenv("GYRUSS_MUSIC_GAMEPLAY_SCRIPT")))
