-- Physical player-shot collision against the displayed parked coordinates.
-- RAM/PC fixtures isolate one target; collision/scoring execute packaged Z80.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program

-- Support current five-byte scores and preserved source-built six-digit controls.
local wide_score=mem:read_u16(0x06c1)==0x9b30
local function score_addr(p)return wide_score and(0x9b30+p*5)or(0x9663+p*3)end

local frames,checks,hits,misses,commits=0,0,0,0,0;local errors={};local phase='boot'
local commit_mode=false;local taps={}
taps[1]=mem:install_read_tap(0x05f4,0x05f4,'collision-commit',function()
 if commit_mode and (cpu.state.PC.value==0x05f4 or cpu.state.PC.value==0x05f5)then
  cpu.state.PC.value=0x9fa0;cpu.state.SP.value=0x9ff2;commits=commits+1
 end
end)
local function check(ok,s)checks=checks+1;if not ok then errors[#errors+1]=phase..': '..s end end
local function invoke(a)
 mem:write_u8(0xc000,0);mem:write_u8(0xc180,0)
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.PC.value=a;coroutine.yield()
 assert(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,'collision fixture return')
end
local function clear()
 if wide_score then for a=0x9b30,0x9b39 do mem:write_u8(a,0)end end
 for a=0x9000,0x99ff do if a<0x9680 or a>=0x971a then mem:write_u8(a,0)end end
 for a=0x9b00,0x9b2f do mem:write_u8(a,0)end
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9669,1);mem:write_u8(0x9000,255);mem:write_u8(0x942b,3);mem:write_u8(0x942c,7)
end
local function score()
 local n=0;for k=0,2 do local v=mem:read_u8(score_addr(0)+k);n=n+((v>>4)*10+(v&15))*100^k end;return n
end
local co=coroutine.create(function()
 -- Native fixed radial dispatch must agree with the actual slot's C/D pair.
 -- Test single and double shots, all36 parked slots, both survival/native mode,
 -- rotated center positions (including angular wrap), hits and genuine misses.
 for mode=0,1 do for id=0,35 do for _,double in ipairs({false,true})do
  for _,rotation in ipairs({0,53,241})do for _,offset in ipairs({0,18})do
   phase=string.format('mode%d/id%d/%s/rotation%d/offset%d',mode,id,double and 'double' or 'single',rotation,offset)
   clear();mem:write_u8(0x961f,mode);mem:write_u8(0x9601,36);mem:write_u8(0x91fe,6)
   local actor=0x90b0+id*16;local output=0x9860+id*4
   mem:write_u8(actor,255);mem:write_u8(actor+9,id);cpu.state.IX.value=actor;invoke(0x50ed)
   -- Use the same shared-angle/output construction as seed and23B0.
   local angle=(mem:read_u8(actor+12)+rotation)%256;local radial=mem:read_u8(actor+13)
   mem:write_u8(output+3,angle);mem:write_u8(output,radial)
   mem:write_u8(0x9300,double and 254 or 255);mem:write_u8(0x9900,radial)
   mem:write_u8(0x9904,radial);mem:write_u8(0x9903,(angle+offset)%256)
   mem:write_u8(0x9907,(angle+offset+6)%256);invoke(0x590e)
   local hit=mem:read_u8(actor)==0xf0
   if offset==0 then
    check(hit,'shot at displayed enemy missed');if hit then hits=hits+1 end
    check(mem:read_u8(0x9300)~=255 and mem:read_u8(0x9300)~=254 and mem:read_u8(0x9900)==0,'hit consumes projectile')
    check(mem:read_u8(0x9432)==2,'exactly one native parked-enemy score packet')
    commit_mode=true
    while mem:read_u8(0x9433)~=mem:read_u8(0x9432)do invoke(0x05f7)end
    commit_mode=false;check(score()==50,'actual native50-point BCD award')
    invoke(0x590e);check(mem:read_u8(0x9432)==mem:read_u8(0x9433),'dead enemy awarded twice')
   else
    check(not hit and mem:read_u8(actor)==255,'angular miss hit enemy')
    check(mem:read_u8(0x9300)==(double and 254 or 255)and mem:read_u8(0x9432)==0,'miss consumed shot/awarded score')
    misses=misses+1
   end
   check(mem:read_u8(0x91fe)==6,'parked hit changed formation-clear counter')
  end end
 end end end
 phase='done'
end)
local function report()
 local f=assert(io.open('result.json','w'));f:write(string.format('{"passed":%s,"checks":%d,"hits":%d,"misses":%d,"commits":%d,"errors":[',tostring(#errors==0),checks,hits,misses,commits))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end;f:write(']}');f:close();m:exit()
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1;if frames<700 then return end
 local ok,why=coroutine.resume(co);if not ok then errors[#errors+1]=tostring(why);report();return end
 if coroutine.status(co)=='dead'then report()end
end)
