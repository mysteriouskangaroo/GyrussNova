-- Observer-only title/attract/coin/start comparison. No RAM injection.
local machine=manager.machine
local cpu=machine.devices[":maincpu"]
local mem=cpu.spaces["program"]
local variant=os.getenv("GYRUSS_COPYRIGHT_VARIATION")=="1"
local expected=variant and {0x63,0xdc,0xb2,0xb4,0x47,0xee,0x3a,0x48,0x8e,0x2c,0x1a,0xe9,0x73}
    or {0x63,0x83,0xd7,0xb1,0x47,0xee,0x3a,0x48,0x83,0x17,0x1a,0xe0,0x73}
local frames,title_writes,game_seen=0,0,false
local readers={}
local phase=assert(io.open("phases.bin","wb"))
local title_ok,attract_ok=true,false
local before,after=0,0
local coin=machine.ioport.ports[":SYSTEM"].fields["Coin 1"]
local start=machine.ioport.ports[":SYSTEM"].fields["1 Player Start"]
local read_tap=mem:install_read_tap(0x37a8,0x37b8,"copyright-read-audit",function(a,d,m)
 local pc=string.format("%04X",cpu.state["PC"].value)
 readers[pc]=(readers[pc]or 0)+1
end)
local write_tap=mem:install_write_tap(0x86db,0x86db,"copyright-render-audit",function(a,d,m)
 if d==0x63 then title_writes=title_writes+1 end
end)
emu.register_frame_done(function()
 frames=frames+1
 phase:write(string.char(mem:read_u8(0x942b),mem:read_u8(0x942c),mem:read_u8(0x9465),mem:read_u8(0x9406),mem:read_u8(0x9669),mem:read_u8(0x9000)))
 if frames==600 then
  for i,value in ipairs(expected)do if mem:read_u8(0x86db-(i-1)*32)~=value then title_ok=false end end
  attract_ok=(mem:read_u8(0x942b)&3)==1
  local f=assert(io.open("title-video.bin","wb"))
  for a=0x8000,0x87ff do f:write(string.char(mem:read_u8(a)))end
  f:close();machine.video:snapshot()
 end
 if frames==7200 then before=mem:read_u8(0x9406);coin:set_value(1)end
 if frames==7206 then coin:set_value(0)end
 if frames==7240 then after=mem:read_u8(0x9406)end
 if frames==7250 then start:set_value(1)end
 if frames==7256 then start:set_value(0)end
 if frames>=7350 and (mem:read_u8(0x942b)&3)==3 then game_seen=true end
 if frames==9000 then
  read_tap:remove();write_tap:remove();phase:close()
  machine.video:snapshot()
  local passed=title_ok and attract_ok and after>before and game_seen and title_writes>0
  local f=assert(io.open("result.json","w"))
  f:write('{"passed":'..tostring(passed)..',"title_ok":'..tostring(title_ok)..',"attract_ok":'..tostring(attract_ok)..',"game_started":'..tostring(game_seen)..',"credits_before":'..before..',"credits_after":'..after..',"title_draws":'..title_writes..',"frames":'..frames..',"copyright_readers":{')
  local sep=""
  for pc,count in pairs(readers)do f:write(sep..'"'..pc..'":'..count);sep=","end
  f:write('}}\n');f:close();machine:exit()
 end
end,"frame")
