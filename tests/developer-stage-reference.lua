-- Mapped-RAM fixture: execute source-built native0DBA sequentially.
local m=manager.machine
local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local stage=1;local returned=false;local values={0};local taps={}
taps[1]=mem:install_read_tap(0x9fa0,0x9fa0,"native-stage-reference-return",function()returned=true end)
local changes={}
taps[2]=mem:install_write_tap(0x9609,0x9609,"reference-counter-writes",function(a,d)if stage>=68 then changes[#changes+1]=string.format("stage%d pc%04X value%d",stage,cpu.state["PC"].value,d)end end)
local function call()
 mem:write_u8(0xc180,0)
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9543,0) -- Fixture does not run the main-loop sound queue consumer.
 mem:write_u8(0x9432,0);mem:write_u8(0x9669,1)
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state["SP"].value=0x9ff0
 cpu.state["PC"].value=0xdba;returned=false
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if stage==1 then
  m.devices[':sub'].spaces.program:write_u8(0x2000,0)
  for a=0x9000,0x97ff do if a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end end
 else
  if not returned then print("native stage initializer did not return",stage);m:exit();return end
  if mem:read_u8(0x9609)~=(stage-1)%256 then
   local f=assert(io.open("result.json","w"));f:write(string.format('{"passed":false,"expected":%d,"actual":%d,"pc":%d}',stage-1,mem:read_u8(0x9609),cpu.state["PC"].value));
   local log=assert(io.open("counter-writes.txt","w"));log:write(table.concat(changes,"\n"));log:close();f:close();m:exit();return
  end
  assert(mem:read_u8(0x960b)==(stage-1)%24)
  -- Independent oracle: count completed regular increments from rank 0.
  local expected=math.min(17,stage-1-stage//4)
  assert(mem:read_u8(0x960a)==expected,'rank on board '..stage)
  assert((mem:read_u8(0x961e)&128)==(stage>256 and 128 or 0),'rollover on board '..stage)
  if stage<=256 then values[stage]=expected end
  if stage>256 and stage%4~=0 then
   assert(mem:read_u8(0x9b2d)==mem:read_u8(0x412c),'last tuning row after rollover')
  end
 end
 if stage==280 then
  local f=assert(io.open("stage-reference.lua","w"));f:write("return {"..table.concat(values,",").."}\n");f:close()
  local j=assert(io.open("result.json","w"));j:write('{"passed":true,"stages":256,"extra_rollover_stages":24,"indices":['..table.concat(values,",")..']}');j:close();m:exit();return
 end
 stage=stage+1;call()
end)
