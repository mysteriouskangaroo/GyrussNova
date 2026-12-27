-- Run the regular ship arrival on every planet via the existing stage picker.
-- No CPU, clock, player or collision overrides. Observe the entire NMI and
-- the 128-byte check separately so a missing or delayed check cannot pass.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local dev=dofile(assert(os.getenv("GYRUSS_DEV_CONTROLS")))({keyboard=false})
local targets={3,7,11,15,19,23}
local frame,index,requested=0,1,false
local taps,rows={},{}
local start,checking,completed,elapsed,reads,peak
local error_message=""
local function rb(a) return mem:read_u8(a) end
local function fail(s) if error_message=="" then error_message=s end end
local function tap(addr,fn)
 taps[#taps+1]=mem:install_read_tap(addr,addr,"arrival-"..addr,function()
  local pc=cpu.state.PC.value
  if pc==addr or pc==addr+1 then fn() end
 end)
end
tap(0x103,function()
 if not requested then return end
 if start then fail("nested NMI") end
 if rb(0x942b)==3 and rb(0x942c)==21 then start=emu.time() end
end)
tap(0xda8,function()
 if not start then return end
 if checking or completed then fail("repeated sum") end
 checking=emu.time()
 reads=0
end)
taps[#taps+1]=mem:install_read_tap(0x500,0x57f,"arrival-data",function(a)
 if not checking then return end
 if a~=0x500+reads then fail("incorrect data address") end
 reads=reads+1
end)
tap(0xdb9,function()
 if not start then return end
 if not checking or reads~=128 or rb(0x942c)~=4 then fail("incomplete arrival") return end
 elapsed=(emu.time()-checking)*1000000
 checking=nil
 completed=true
end)
tap(0x1a8,function()
 if not start then return end
 local us=(emu.time()-start)*1000000
 start=nil
 peak=math.max(peak,us)
 if checking then fail("check did not return") end
 if not completed then return end
 local stage=rb(0x9609)+1
 if stage~=targets[index] then fail("wrong stage") end
 rows[#rows+1]=string.format('{"stage":%d,"peak_us":%.3f,"arrival_us":%.3f,"check_us":%.3f,"reads":%d}',stage,peak,us,elapsed,reads)
 completed=nil
 requested=false
 index=index+1
end)
emu.register_frame_done(function()
 assert(dev.taps and taps)
 frame=frame+1
 local sys=m.ioport.ports[":SYSTEM"].fields
 if frame==600 then sys["Coin 1"]:set_value(1) elseif frame==606 then sys["Coin 1"]:set_value(0)
 elseif frame==640 then sys["1 Player Start"]:set_value(1) elseif frame==646 then sys["1 Player Start"]:set_value(0) end
 if frame>9000 then fail("arrival timeout") end
 if index>#targets or error_message~="" then
  local f=assert(io.open("arrivals.json","w"))
  f:write('{"error":"'..error_message..'","rows":['..table.concat(rows,",")..']}')
  f:close()
  m:exit()
 elseif not requested and rb(0x9669)~=0 and rb(0x942b)==3 and rb(0x942c)==7 and rb(0x9000)==255 and not dev.pending() then
  peak=0
  requested=dev.request(targets[index])
 end
end)
