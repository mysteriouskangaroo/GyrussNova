-- Observe actual tile codes, color/bank/flip bits and erasure in ordinary gameplay.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local nova=os.getenv("GYRUSS_FIRE_NOVA")=="1"
local taps,rows,errors={},{},{}
local frame,palette_calls=0,0
local function fail(s)if #errors<10 then errors[#errors+1]=s end end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()
 local pc=cpu.state["PC"].value;if pc==a or pc==a+1 then fn()end
end)end
local function text(id,expected)
 local p=mem:read_u16(0x40a6+id*2);local dest=mem:read_u16(p);p=p+3
 for i=1,64 do local v=mem:read_u8(p);if v==0x9e then return end;expected[dest]=v;dest=dest-32;p=p+1 end
 fail("unterminated caption record")
end
tap(0x38,"caption-render-start",function()
 if mem:read_u8(0x9669)==0 then return end
 local de=cpu.state["DE"].value;local stage=mem:read_u8(0x9609)
 if stage<3 and de>=0x12c and de<=0x12e and not rows[stage]then
  local expected={};for i=0,21 do expected[0x8734-i*32]=0x83 end
  text(de&255,expected);text(0x26+math.floor(mem:read_u8(0x960b)/4),expected)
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
  local count=0;local satisfied=palette_calls>0
  for _,v in pairs(rows)do count=count+1;if v.draw_samples==0 or v.erase_samples==0 then satisfied=false end end
  if count<(nova and 3 or 2)then satisfied=false end
  local f=assert(io.open("warp-caption-observer.json","w"));f:write('{"passed":'..tostring(satisfied and #errors==0)..',"palette_writes_checked":'..palette_calls..',"captions":[')
  local sep=false;for stage,v in pairs(rows)do if sep then f:write(',')end;sep=true;f:write(string.format('{"stage":%d,"text_id":%d,"draw_samples":%d,"erase_samples":%d}',stage,v.id,v.draw_samples,v.erase_samples))end
  f:write('],"errors":[');for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end;f:write(']}');f:close()
 end
end)
dofile(assert(os.getenv("GYRUSS_MUSIC_GAMEPLAY_SCRIPT")))
