-- Physical packaged award selection and native queue writes; mapped RAM only.
local cpu=manager.machine.devices[":maincpu"];local mem=cpu.spaces["program"]

-- Support current five-byte scores and preserved source-built six-digit controls.
local wide_score=mem:read_u16(0x06c1)==0x9b30
local function score_addr(p)return wide_score and(0x9b30+p*5)or(0x9663+p*3)end

local cfg=dofile(assert(os.getenv("GYRUSS_ORB_SCORE_CONFIG")))
local cases={}
for player=0,1 do for flip=0,1 do for _,power in ipairs({1,0})do
 for _,group in ipairs(cfg.nova and {1,2,3}or{1})do
  local counts={0,1,2}
  if cfg.nova then counts=group==3 and {}or{0,1,2,3,255};if group==3 then for n=0,255 do counts[#counts+1]=n end end end
  for _,n in ipairs(counts)do cases[#cases+1]={power=power,flip=flip,player=player,group=group,count=n,kind=0x2c};if n<4 then cases[#cases+1]={power=power,flip=flip,player=player,group=group,count=n,kind=0x28}end end
 end
end end end
if cfg.edge_only then cases={}end
for player=0,1 do for flip=0,1 do for _,group in ipairs({1,3})do
 cases[#cases+1]={power=0,flip=flip,player=player,group=group,count=0,kind=0,last=true}
end end end
local current,index,frames=nil,0,0
local phase,score_commits=0,0
local errors={};local outside=0;local row,packet=nil,nil
local function fail(s)if #errors<12 then errors[#errors+1]=string.format("case%d power%d count%d %s",index,current.power,current.count,s)end end
local tap=mem:install_read_tap(0x2b2c,0x2b2c,"orb-award-selected",function()
 local pc=cpu.state["PC"].value
 if current and(pc==0x2b2c or pc==0x2b2d)then
  row=cpu.state["HL"].value-1;packet=cpu.state["DE"].value
 end
end)
local stop=mem:install_read_tap(0x05f4,0x05f4,"orb-score-foreground-return",function()
 local pc=cpu.state["PC"].value
 if phase==2 and(pc==0x05f4 or pc==0x05f5)then
  cpu.state["PC"].value=0x9e00;cpu.state["SP"].value=0x9ef2
 end
end)
local function setup(c)
 if wide_score then for a=0x9b30,0x9b39 do mem:write_u8(a,0)end end
 mem:write_u8(0xc180,0)
 for a=0x9000,0x967f do mem:write_u8(a,0)end
 for a=0x9800,0x99ff do mem:write_u8(a,0)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x928e,c.count);mem:write_u8(0x930e,c.power);mem:write_u8(0x9407,c.flip)
 mem:write_u8(0x9669,1);mem:write_u8(0x9662,c.player);mem:write_u8(0x900f,c.group)
 mem:write_u8(0x9069,c.kind);mem:write_u8(0x9605,c.last and 1 or 5);mem:write_u8(0x935d,7);mem:write_u8(0x961e,6)
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00)
 mem:write_u16(0x9ef0,0x9e00)
 cpu.state["SP"].value=0x9ef0;cpu.state["IX"].value=0x9060;cpu.state["IY"].value=0x9838
 cpu.state["PC"].value=0x2a4b;current=c;row=nil;packet=nil;phase=1
end
local function report()
 local f=assert(io.open("result.json","w"))
 f:write(string.format('{"passed":%s,"cases":%d,"score_commits":%d,"out_of_table_reads":%d,"last_selected_row":%d,"errors":[',tostring(#errors==0),index,score_commits,outside,row or 0))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
 f:write(']}');f:close();manager.machine:exit()
end
emu.register_frame_done(function()
 assert(tap and stop);frames=frames+1;if frames<700 then return end
 if current then
  if cpu.state["PC"].value~=0x9e00 or cpu.state["SP"].value~=0x9ef2 then fail("native call did not return");report();return end
  local spread=cfg.nova and current.group>=3 and not current.last
  local n=cfg.nova and math.min(current.count,2)or current.count
  local i=n+current.power*2;local expected=0x2b22+i*2
  local powerup=not spread and current.kind==0x28
  local glyph=spread and 0x2c+math.min(current.count,3)or cfg.table[i*2+1]
  local code=spread and 6 or cfg.table[i*2+2]
  if powerup then glyph=0x2a;code=6 end
  if current.last then glyph=0x2b;code=cfg.nova and 6 or 0x0b end
  local packets=spread and 3+math.min(current.count,3)or(cfg.nova and current.last and 2 or 1)
  local value=0
  if spread then value=1500+500*math.min(current.count,3)
  else for k=0,2 do local v=cfg.scores[code*3+k+1];value=value+((v>>4)*10+(v&15))*100^k end end
  if current.last then value=1000 end
  if phase==2 then
   score_commits=score_commits+1
   if mem:read_u8(0x9433)~=mem:read_u8(0x9432)then
    cpu.state["SP"].value=0x9ef0;cpu.state["PC"].value=0x05f7;return
   end
   local actual=0
   for k=0,2 do
    local v=mem:read_u8(score_addr(current.player)+k);actual=actual+((v>>4)*10+(v&15))*100^k
    if mem:read_u8(score_addr(1-current.player)+k)~=0 then fail("other player score changed")end
   end
   if actual~=value then fail("actual BCD score differs from requested award")end
   current=nil
   if #errors>0 then report();return end
  else
   if not spread and not powerup and not current.last then
    if row and(row<0x2b22 or row>0x2b2a or row%2~=0)then outside=outside+1 end
    if row~=expected then fail(string.format("row%04X expected%04X",row or 0,expected))end
   end
   if mem:read_u8(0x9839)~=glyph or packet~=0x400+code then fail("popup/final award packet")end
   if mem:read_u8(0x9432)~=2*packets then fail("queued award packet count")end
   for j=0,packets-1 do
    if mem:read_u8(0x9500+2*j)~=4 or mem:read_u8(0x9501+2*j)~=code then fail("award queue contents")end
   end
   if mem:read_u8(0x928e)~=((powerup or current.last)and current.count or(current.count+1)%256) then fail("per-group hit counter changed")end
   if mem:read_u8(0x935d)~=7 or mem:read_u8(0x961e)~=6 or mem:read_u8(0x900f)~=current.group then fail("orb award changed formation bonus/group progression")end
   if mem:read_u8(0x9060)~=32 or mem:read_u8(0x983a)~=(current.flip==0 and 72 or 136)then fail("native animation/orientation changed")end
   if #errors>0 then report();return end
   phase=2;cpu.state["SP"].value=0x9ef0;cpu.state["PC"].value=0x05f7;return
  end
 end
 if index==#cases then report();return end
 index=index+1;setup(cases[index])
end)
