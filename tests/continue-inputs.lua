-- Isolated cabinet and credit combinations. Run the assembled state handlers
-- with the same mapped-RAM return trap used by the lives tests.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local function r(a)return mem:read_u8(a)end
local function w(a,v)mem:write_u8(a,v)end
local frames,checks,cases=0,0,0
local function check(v,msg)
 checks=checks+1
 assert(v,"case "..cases.." "..msg)
end
local function call(a)
 w(0xc180,0)
 w(0x9fa0,0xc3)
 mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0
 cpu.state.PC.value=a
 coroutine.yield()
 check(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,"return")
end
local function setup(player,cocktail,credits,held)
 cases=cases+1
 for a=0x9600,0x965f do w(a,0)end
 for a=0x9b30,0x9b39 do w(a,0)end
 for a=0x9500,0x953f do w(a,255)end
 w(0x9432,0);w(0x9543,0)
 w(0x942b,3);w(0x942c,8);w(0x9669,255)
 w(0x9662,player);w(0x9407,cocktail)
 w(0x9440,0);w(0x9441,5);w(0x9406,credits)
 w(0x942e,held);w(0x942f,0);w(0x9430,0)
 w(0x9620+32*(1-player),4)
 cpu.state.BC.value=0 -- SAVE_TURN completed its LDIR.
 call(0x20e0)
end
local co=coroutine.create(function()
 -- These two handlers also used to load constants from the game-over
 -- message instructions. Check the complete decimal hit count and cue.
 w(0x91ae,51);w(0x917e,0)
 for hits=1,40 do
  call(0x2b59)
  check(r(0x917e)==(hits//10)*16+hits%10,"chance hit "..hits)
 end
 w(0x91ae,0);w(0x917e,0)
 w(0x9669,255);w(0x9446,0);w(0x9543,0)
 call(0x5cf8)
 check(r(0x9543)==1 and r(0x9544)==9,"proximity sound")
 for _,cab in ipairs({{0,0},{1,0},{1,1}})do
  local player,cocktail=table.unpack(cab)
  local button=8<<player
  local own,other=0x942f+cocktail,0x9430-cocktail
  -- Fire never buys a continue. Hold it across initials entry, then
  -- exercise both sides and simultaneous Fire + Start in state 10.
  setup(player,cocktail,1,0)
  w(own,16)
  call(0x4255)
  check(r(0x942c)==8 and r(0x9406)==1,"Fire bought continue")
  w(0x942c,10)
  w(0x9410,1)
  mem:write_u16(0x9411,0x9b45)
  mem:write_u16(0x9413,0x8511)
  for a=0x9415,0x9419 do w(a,0)end
  w(0x941a,3)
  local function tick(stick,start,left,msg)
   w(own,stick);w(0x942e,start)
   call(0x0a1a)
   check(r(0x941a)==left and r(0x9406)==1,msg)
  end
  tick(16,0,3,"held Fire on entry")
  tick(16,0,3,"held Fire repeats")
  w(other,16)
  tick(0,0,3,"inactive Fire")
  w(other,0)
  tick(16,0,2,"confirm with active Fire")
  tick(16,0,2,"repeat after confirmation")
  tick(0,0,2,"release")
  tick(16,8,1,"chord")
  tick(16,0,1,"held Fire after chord")
  tick(0,0,1,"release chord")
  tick(16,0,0,"finish with Fire")
  check(r(0x942c)==11 and r(0x9b45)==0x34 and r(0x9b46)==0x34 and r(0x9b47)==0x34,"saved initials")
  -- Resume every combat board, with a different cached planet in the
  -- selected save and a sentinel phase for the other player.
  for stage=0,71 do
   if stage%4~=3 then
    setup(player,cocktail,0,0)
    local save=0x9620+32*player
    local opponent=0x9640-32*player
    w(save+9,stage);w(save+10,17);w(save+11,(stage+4)%24)
    w(opponent+11,21)
    w(0x9440,1);w(0x942e,button)
    call(0x4255)
    check(r(0x942c)==2 and r(0x9662)==player,"free continue")
    check(r(save+9)==stage and r(save+10)==17 and r(save+11)==stage%24,"planet on stage "..(stage+1))
    check(r(opponent+11)==21,"opponent planet changed")
   end
  end
  for _,credits in ipairs({0,1,0x10,0x99})do
   setup(player,cocktail,credits,button)
   call(0x4255)
   check(r(0x942c)==8 and r(0x9406)==credits,"held Start")
   w(0x942e,24-button);call(0x4255)
   check(r(0x942c)==8 and r(0x9406)==credits,"other Start")
   w(own,4);w(0x942e,button);call(0x4255)
   check(r(0x942c)==2 and r(0x9662)==1-player,"nonqualifier handoff")
   check(r(0x9406)==credits,"cancel charge")
   setup(player,cocktail,credits,0)
   w(other,4);w(0x942e,button);call(0x4255)
   if credits==0 then
    check(r(0x942c)==8 and r(0x9406)==0,"zero credits")
   else
    check(r(0x942c)==2 and r(0x9662)==player,"accept handoff")
    check(r(0x9406)==(credits==0x10 and 9 or credits-1),"BCD debit")
    check(r(0x9620+32*player)==5 and r(0x9620+32*(1-player))==4,"DIP lives")
   end
  end
 end
 local f=assert(io.open("result.json","w"))
 f:write(string.format('{"passed":true,"cases":%d,"checks":%d}',cases,checks))
 f:close();m:exit()
end)
emu.register_frame_done(function()
 frames=frames+1
 if frames<700 then return end
 local ok,msg=coroutine.resume(co)
 if not ok then
  local f=assert(io.open("result.json","w"))
  f:write('{"passed":false,"error":',string.format("%q",msg),'}')
  f:close();m:exit()
 end
end)
