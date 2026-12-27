-- One-player last life. Ordinary single-player respawns keep the live
-- ring, whereas the offer clears the live records before acceptance.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local sys=m.ioport.ports[":SYSTEM"].fields
local function r(a)return mem:read_u8(a)end
local function w(a,v)mem:write_u8(a,v)end
local function ring(offset)
 local mask=""
 for i=0,35 do mask=mask..(r(0x90b0+16*i+offset)==255 and "X" or ".") end
 return mask
end
local function armor()
 local t=""
 for i=0,71 do t=t..string.format("%02x",r(0x9780+i)) end
 return t
end
local frames,offer,resumes=0,0,0
local saved,opponent,hp,stage,batch
local errors,taps={},{}
local function check(ok,msg)if not ok then errors[#errors+1]=msg end end
local function watch(pc,fn)
 taps[#taps+1]=mem:install_read_tap(pc,pc,"solo-ring"..pc,function()
  if cpu.state.PC.value==pc or cpu.state.PC.value==pc+1 then fn()end
 end)
end
watch(0x09d2,function()
 if r(0x9669)==0 or saved then return end
 w(0x9600,1)
 saved=ring(0);opponent=ring(6);stage=r(0x9609);batch=r(0x960d)
 check(saved:find("X")~=nil,"no parked survivors in fixture")
 for i=0,35 do
  if saved:sub(i+1,i+1)=="X" then w(0x9780+2*i,({0x81,0x80,0x7f})[1+i%3]) end
 end
 hp=armor()
end)
local function finish()
 local f=assert(io.open("result.json","w"))
 f:write('{"passed":',tostring(resumes>0 and #errors==0),',"frames":',frames,',"before":"',saved or "",'","after":"',ring(0),'","errors":[')
 for i,msg in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',msg))end
 f:write(']}');f:close();m:exit()
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if frames==600 or frames==635 then sys["Coin 1"]:set_value(1) end
 if frames==606 or frames==641 then sys["Coin 1"]:set_value(0) end
 if frames==680 then sys["1 Player Start"]:set_value(1) end
 if frames==686 then sys["1 Player Start"]:set_value(0) end
 if saved and r(0x942b)==3 then
  local state=r(0x942c)
  if state==8 then
   offer=offer+1
   if offer==10 then
    check(r(0x9458)==0 and r(0x9662)==0,"expected single player")
    check(ring(5)==saved and not ring(0):find("X"),"offer save or cleanup")
   elseif offer==30 then sys["1 Player Start"]:set_value(1) end
  elseif offer>=30 then
   sys["1 Player Start"]:set_value(0)
   if state==7 then
    resumes=resumes+1
    check(ring(0)==saved,"parked identities lost")
    check(armor()==hp and ring(6)==opponent,"armor or other player changed")
    check(r(0x9609)==stage and r(0x960d)==batch,"stage or formation changed")
    check(r(0x9605)==select(2,saved:gsub("X","")),"wrong population")
    for i=0,35 do
     if saved:sub(i+1,i+1)=="X" then
      check(r(0x9860+4*i)~=0 and r(0x9861+4*i)~=0,"missing parked sprite "..i)
     end
    end
    m.video:snapshot();finish();return
   end
  end
 end
 if frames==3800 then finish() end
end)
