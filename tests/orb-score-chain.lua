-- Physical packaged award selection and native queue writes; mapped RAM only.
local cpu=manager.machine.devices[":maincpu"];local mem=cpu.spaces["program"]
local cfg=dofile(assert(os.getenv("GYRUSS_ORB_SCORE_CONFIG")))
local cases={}
for _,power in ipairs({1,0})do for flip=0,1 do for n=0,(cfg.nova and 255 or 2)do
 cases[#cases+1]={power=power,flip=flip,count=n}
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
  cpu.state["PC"].value=0x9e00;cpu.state["SP"].value=0x9df2
 end
end)
local function setup(c)
 mem:write_u8(0xc180,0)
 for a=0x9000,0x967f do mem:write_u8(a,0)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x928e,c.count);mem:write_u8(0x930e,c.power);mem:write_u8(0x9407,c.flip)
 mem:write_u8(0x9669,1);mem:write_u8(0x9662,c.flip)
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00)
 mem:write_u16(0x9df0,0x9e00)
 cpu.state["SP"].value=0x9df0;cpu.state["IX"].value=0x9060;cpu.state["IY"].value=0x9838
 cpu.state["PC"].value=0x2b03;current=c;row=nil;packet=nil;phase=1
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
  if cpu.state["PC"].value~=0x9e00 or cpu.state["SP"].value~=0x9df2 then fail("native call did not return");report();return end
  local n=cfg.nova and math.min(current.count,2)or current.count
  local i=n+current.power*2;local expected=0x2b22+i*2
  if phase==2 then
   local award=cfg.table[i*2+2]
   for k=0,2 do
    if mem:read_u8(0x9663+current.flip*3+k)~=cfg.scores[award*3+k+1]then fail("native BCD score award was not committed")end
    if mem:read_u8(0x9663+(1-current.flip)*3+k)~=0 then fail("other player score changed")end
   end
   score_commits=score_commits+1;current=nil
   if #errors>0 then report();return end
  else
  if row and(row<0x2b22 or row>0x2b2a or row%2~=0)then outside=outside+1 end
  if row~=expected then fail(string.format("row%04X expected%04X",row or 0,expected))end
  if mem:read_u8(0x9839)~=cfg.table[i*2+1]or packet~=0x400+cfg.table[i*2+2]then fail("native glyph/award changed")end
  if mem:read_u8(0x9500)~=4 or mem:read_u8(0x9501)~=cfg.table[i*2+2]then fail("native award queue packet changed")end
  if mem:read_u8(0x928e)~=(current.count+1)%256 then fail("native hit counter changed")end
  if mem:read_u8(0x9060)~=32 or mem:read_u8(0x983a)~=(current.flip==0 and 72 or 136)then fail("native animation/orientation changed")end
  if #errors>0 then report();return end
  phase=2;cpu.state["SP"].value=0x9df0;cpu.state["PC"].value=0x05f7;return
  end
 end
 if index==#cases then report();return end
 index=index+1;setup(cases[index])
end)
