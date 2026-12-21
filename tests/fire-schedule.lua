-- Run real formation and standalone fire entries against every phase.
-- The scene uses an open window and a centered target so a due shot
-- must actually allocate. No changes to ROM or clock speed.
local m=manager.machine
local cpu=m.devices[':maincpu']
local mem=cpu.spaces.program
local native=mem:read_u16(0x2360)==0x4905
local function wb(a,b) mem:write_u8(a,b) end
local frames,cases,shots,poses=0,0,0,0
local ticks,observing,start_time,section={},false,nil,nil
local elapsed={entry=0,standalone=0,intermediate=0}
local taps={}
local function tap(pc,name,fn)
 taps[#taps+1]=mem:install_read_tap(pc,pc,'schedule-'..name,function()
  local current=cpu.state.PC.value
  if observing and (current==pc or current==pc+1) then fn() end
 end)
end
tap(0x2bc6,'eligible',function() ticks.eligible=ticks.eligible+1 end)
tap(0x2d8a,'pose',function() ticks.pose=ticks.pose+1 end)
tap(0x26e2,'entry',function() start_time=emu.time() end)
tap(0x2bb3,'standalone',function()
 if section=='standalone' then start_time=emu.time() end
end)
tap(0x9fa0,'return',function()
 elapsed[section]=elapsed[section]+(emu.time()-start_time)*1000000
 observing=false
end)
local masks={0x11,0x13,0x33,0x37}
local function run(kind,profile,frame,phase)
 section=kind
 local intermediate=kind=='intermediate'
 local art_frame=native and frame or ((frame+3)&255)
 wb(0x9400,art_frame)
 wb(0x9e40,frame)
 wb(0x9e41,intermediate and 1 or 0)
 wb(0x9b2d,profile*16)
 wb(0x901f,phase)
 wb(0x90be,0)
 wb(0x9330,0)
 wb(0x9e50,0)
 wb(0x9810,160)
 wb(0x9813,32)
 cpu.state.IX.value=0x9010
 cpu.state.IY.value=0x9810
 mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0
 ticks={eligible=0,pose=0}
 start_time=nil
 observing=true
 cpu.state.PC.value=kind=='standalone' and 0x2bb3 or 0x26e2
 coroutine.yield()
 local delta=(frame~phase)&15
 local extra=(masks[profile+1] & (1<<((frame>>4)&7)))~=0
 local due=not intermediate and (delta==0 or (delta==4 and extra))
 local pose=kind~='standalone' and ((art_frame~phase)&7)==0
 local context=string.format('%s profile=%d frame=%d phase=%d',kind,profile,frame,phase)
 assert(not observing and cpu.state.SP.value==0x9ff2,'return '..context)
 assert(ticks.eligible==(due and 1 or 0),'opportunity '..context)
 assert(mem:read_u8(0x9330)==(due and 255 or 0),'launch '..context)
 assert(ticks.pose==(pose and 1 or 0),'art '..context)
 cases=cases+1
 shots=shots+ticks.eligible
 poses=poses+ticks.pose
end
local co=coroutine.create(function()
 wb(0xc180,0)
 m.devices[':sub'].spaces.program:write_u8(0x2000,0)
 wb(0x9fa0,0xc3)
 -- Return tap fires once. The idle loop has its own address.
 mem:write_u16(0x9fa1,0x9fa3)
 wb(0x9fa3,0xc3)
 mem:write_u16(0x9fa4,0x9fa3)
 for a=0x9000,0x9460 do wb(a,0) end
 for a=0x9e00,0x9eaf do wb(a,0) end
 wb(0x9000,255)
 wb(0x9001,32)
 wb(0x900d,32)
 wb(0x9010,255)
 wb(0x9011,64)
 wb(0x901a,1)
 wb(0x939e,1)
 wb(0x92ae,48)
 wb(0x908e,8)
 wb(0x9eaf,10)
 wb(0x9605,20)
 wb(0x960a,1)
 for profile=0,3 do
  for frame=0,127 do
   for phase=0,15 do
    run('entry',profile,frame,phase)
    run('standalone',profile,frame,phase)
   end
   if not native then run('intermediate',profile,frame,frame&15) end
  end
 end
end)
emu.register_frame_done(function()
 assert(taps)
 frames=frames+1
 if frames<700 then return end
 local ok,err=coroutine.resume(co)
 if not ok or coroutine.status(co)=='dead' then
  local f=assert(io.open('schedule.json','w'))
  f:write(string.format('{"passed":%s,"error":%q,"cases":%d,"shots":%d,"poses":%d,"entry_mean_us":%.5f,"standalone_mean_us":%.5f}',
      tostring(ok),tostring(err or ''),cases,shots,poses,elapsed.entry/8192,elapsed.standalone/8192))
  f:close()
  m:exit()
 end
end)
