-- Isolated mapped-RAM calls of the native start/resume music entries.
local m=manager.machine
local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local cfg=dofile(assert(os.getenv("GYRUSS_MUSIC_CONFIG")))
local index,current,returned=0,nil,false
local errors,observations,commands={},{},{}
local taps={}
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()
 local p=cpu.state["PC"].value;if p==a or p==a+1 then fn()end
end)end
tap(0x9e00,"music-fixture-return",function()returned=true end)
tap(0x5c5b,"music-fixture-command",function()commands[#commands+1]=(cpu.state["AF"].value>>8)&255 end)
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current then
  if not returned or #commands~=1 or commands[1]~=current.expected then
   errors[#errors+1]=string.format("stage%d/%s/player%d: expected%d got%s returned%s",current.stage,current.kind,current.player,current.expected,table.concat(commands,","),tostring(returned))
  end
  observations[#observations+1]={current.stage,current.kind,current.player,commands[1]or -1}
 end
 if #errors>0 or index==#cfg.cases then
  local f=assert(io.open("music-fixtures.json","w"))
  f:write('{"passed":'..tostring(#errors==0)..',"cases":'..index..',"errors":[')
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write('],"observations":[')
  for i,r in ipairs(observations)do if i>1 then f:write(',')end;f:write(string.format('[%d,%q,%d,%d]',table.unpack(r)))end
  f:write(']}');f:close();m:exit();return
 end
 index=index+1;current=cfg.cases[index];commands={};returned=false
 mem:write_u8(0xc180,0)
 for a=0x9000,0x97ff do mem:write_u8(a,0)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9609,current.stage);mem:write_u8(0x960b,current.stage%24);mem:write_u8(0x9662,current.player)
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00)
 mem:write_u16(0x9ef0,0x9e00);cpu.state["SP"].value=0x9ef0
 cpu.state["PC"].value=current.kind=="start"and 0x089a or 0x08ad
end)
