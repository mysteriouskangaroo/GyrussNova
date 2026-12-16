-- Execute the actual25AC caption-color routine for every regular total-stage/mode.
local m=manager.machine;local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local cfg=dofile(assert(os.getenv("GYRUSS_CAPTION_CONFIG")))
local taps={};local index,current,returned=0,nil,false
local errors,failed,cases=0,{},{}
taps[1]=mem:install_read_tap(0x9e00,0x9e00,"caption-fixture-return",function()
 local pc=cpu.state["PC"].value;if pc==0x9e00 or pc==0x9e01 then returned=true end
end)
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current then
  local correct=returned;local actual={}
  for i=0,21 do local v=mem:read_u8(0x8334-i*32);actual[#actual+1]=v;if v~=current.expected then correct=false end end
  if not correct then errors=errors+1;if #failed<8 then failed[#failed+1]={current.total,current.mode,current.expected,actual[1]}end end
  cases[#cases+1]={current.total,current.mode,current.expected,actual[1]}
 end
 if index==#cfg.cases then
  local f=assert(io.open("caption-fixtures.json","w"));f:write('{"passed":'..tostring(errors==0)..',"cases":'..index..',"failed_cases":'..errors..',"examples":[')
  for i,r in ipairs(failed)do if i>1 then f:write(',')end;f:write('['..table.concat(r,',')..']')end
  f:write('],"observations":[');for i,r in ipairs(cases)do if i>1 then f:write(',')end;f:write('['..table.concat(r,',')..']')end
  f:write(']}');f:close();m:exit();return
 end
 index=index+1;current=cfg.cases[index];returned=false
 mem:write_u8(0xc180,0)
 for a=0x9000,0x97ff do mem:write_u8(a,0)end
 for a=0x8000,0x83ff do mem:write_u8(a,0x55)end
 mem:write_u8(0x9609,current.total);mem:write_u8(0x960b,current.total%24)
 mem:write_u8(0x9400,1+current.mode*8)
 mem:write_u8(0x9e00,0xc3);mem:write_u16(0x9e01,0x9e00);mem:write_u16(0x9ef0,0x9e00)
 cpu.state["SP"].value=0x9ef0;cpu.state["PC"].value=0x25ac
end)
