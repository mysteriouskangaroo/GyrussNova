-- Test-only mapped-RAM fixtures. Execute native completion and score commits.
local cpu=manager.machine.devices[":maincpu"];local mem=cpu.spaces["program"]

-- Support current five-byte scores and preserved source-built six-digit controls.
local wide_score=mem:read_u16(0x06c1)==0x9b30
local function score_addr(p)return wide_score and(0x9b30+p*5)or(0x9663+p*3)end

local glyphs={0x2b,0x2c,0x2d,0x2e,0x2f,0x56,0x57,0x81,0x95}
local cases={}
for player=0,1 do for flip=0,1 do
 for _,flag in ipairs({0,128})do
 for index=0,8 do cases[#cases+1]={player=player,flip=flip,index=index,flag=flag,kind="regular"}end
 end
 for planet=0,65 do cases[#cases+1]={player=player,flip=flip,index=5,flag=planet>=64 and 128 or 0,planet=planet,kind="chance"}end
end end
local frames,index,current,phase,commits=0,0,nil,0,0
local errors={};local chain=0;local score_before=0
local function fail(s)if #errors<12 then errors[#errors+1]=string.format("case%d phase%d %s",index,phase,s)end end
local function bcd(a)
 local n=0
 for k=2,0,-1 do local v=mem:read_u8(a+k);n=n*100+(v>>4)*10+(v&15)end
 return n
end
local function jump(pc)
 mem:write_u8(0xc180,0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state["SP"].value=0x9ff0;cpu.state["PC"].value=pc
end
local function setup(c)
 if wide_score then for a=0x9b30,0x9b39 do mem:write_u8(a,0)end end
 for a=0x9000,0x99ff do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u8(0x9669,1);mem:write_u8(0x9662,c.player);mem:write_u8(0x9407,c.flip)
 mem:write_u8(0x961e,c.flag+c.index);mem:write_u8(0x935d,2);mem:write_u8(0x91fe,1)
 local stage=c.planet and c.planet*4+3 or 0
 mem:write_u8(0x9609,stage%256);mem:write_u8(0x960b,stage%24)
 mem:write_u8(0x91ae,c.kind=="chance"and 1 or 0)
 mem:write_u8(0x9060,1);mem:write_u8(0x9838,128);mem:write_u8(0x983b,64)
 cpu.state["IX"].value=0x9060;cpu.state["IY"].value=0x9838
 phase=1;current=c;jump(0x2a7c)
end
local stop=mem:install_read_tap(0x05f4,0x05f4,"formation-score-dequeue-return",function()
 local pc=cpu.state["PC"].value
 if phase==2 and(pc==0x05f4 or pc==0x05f5)then
  cpu.state["PC"].value=0x9fa0;cpu.state["SP"].value=0x9ff2
 end
end)
local function report()
 local f=assert(io.open("formation-bonus.json","w"))
 f:write(string.format('{"passed":%s,"cases":%d,"native_score_commits":%d,"errors":[',tostring(#errors==0),index,commits))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
 f:write(']}');f:close();manager.machine:exit()
end
emu.register_frame_done(function()
 assert(stop);frames=frames+1;if frames<700 then return end
 if current then
  if cpu.state["PC"].value~=0x9fa0 then fail("native path did not return");report();return end
  local c=current;local idx=c.kind=="chance"and math.min(c.planet,8)or c.index
  if phase==1 then
   if mem:read_u8(0x9839)~=glyphs[idx+1]then fail("popup glyph")end
   if mem:read_u8(0x983a)~=(c.flip==0 and 0x48 or 0x88)then fail("popup palette/orientation")end
   if mem:read_u8(0x9060)~=32 then fail("popup lifecycle")end
   if mem:read_u8(0x961e)~=c.flag+(c.kind=="chance"and c.index or math.min(c.index+1,8))then fail("progression/cap/chance isolation")end
   if mem:read_u8(0x935d)~=(c.kind=="chance"and 2 or 3)then fail("native per-wave count changed")end
   local paid=0;local commands=0
   for p=0x9500,0x953e,2 do
    if mem:read_u8(p)==4 then
     if mem:read_u8(p+1)~=6 then fail("unexpected award packet")end
     paid=paid+500;commands=commands+1
    end
   end
   if paid~=1000+idx*500 or commands~=idx+2 then fail("queued bonus amount")end
   phase=2
  else commits=commits+1 end
  if mem:read_u8(0x9433)~=mem:read_u8(0x9432)then jump(0x05f7);return end
  if bcd(score_addr(c.player))~=1000+idx*500 then fail("actual BCD score total")end
  if bcd(score_addr(1-c.player))~=0 then fail("other player received points")end
  current=nil
  if #errors>0 then report();return end
 end
 if index==#cases then report();return end
 index=index+1;setup(cases[index])
end)
