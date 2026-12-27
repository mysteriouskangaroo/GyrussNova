-- Play all four entry groups on each board with ordinary movement and fire.
-- Jump only through the developer stage picker. Observe the NMI without
-- modifying any clocks, actors, weapons, hazards or difficulty tables.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local dev=dofile(assert(os.getenv("GYRUSS_DEV_CONTROLS")))({keyboard=false})
local loop=tonumber(os.getenv("NOVA_LOOP"))
local first=1+(loop-1)*24
local last=first+23
local profile=tonumber(os.getenv("NOVA_PROFILE"))
local limit=1000000/60.606
local taps,rows={},{}
local frame,wanted,started=0,first,0
local sample,problem=nil,""
local function read(a) return mem:read_u8(a) end
local function fail(s) if problem=="" then problem=s end end
local function tap(a,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,"loop-timing-"..a,function()
  local pc=cpu.state.PC.value
  if pc==a or pc==a+1 then fn() end
 end)
end
for b=first,last do
 rows[b]={groups=0,n=0,active=0,beam=0,peak=0,combat=0,late=0,slow=0,last=0}
end
local function active(state) return state==7 or state==17 end
-- Attribute the slowest update on each board without touching game RAM.
-- Use consecutive main-loop call sites so the times include callees.
local phases={{0x8b9,"collision"},{0x8bc,"timers"},{0x8c5,"allocation"},
              {0x8c8,"bullets"},{0x8cb,"actors"},{0x8ce,"asteroid"},
              {0x8d1,"beam"},{0x8d4,"other"},{0x8da,"tail"}}
local function split(name)
 if not sample or sample.state~=7 then return end
 local now=emu.time()
 sample[sample.phase]=(now-sample.since)*1000000
 sample.phase=name
 sample.since=now
end
for _,p in ipairs(phases) do
 tap(p[1],function() split(p[2]) end)
end
tap(0x2c55,function() if sample then sample.launched=sample.launched+1 end end)
tap(0x103,function()
 if sample then fail("nested interrupt") end
 local b=read(0x9609)+1
 if b~=wanted or b>last or read(0x9669)==0 or read(0x942b)~=3 then return end
 local state=read(0x942c)
 sample={start=emu.time(),since=emu.time(),phase="early",launched=0,state=state,row=rows[b],beam=read(0x92be)~=0}
 if active(state) and read(0x9b2d)~=profile then fail("wrong cached loop profile") end
end)
tap(0x1a8,function()
 if not sample then return end
 local dt=(emu.time()-sample.start)*1000000
 local r=sample.row
 r.n=r.n+1
 if dt>=limit then r.late=r.late+1 end
 if dt>r.peak then
  split("end")
  r.peak=dt
  r.slow=sample.state
  r.detail=string.format('"frame":%d,"enemy_shots_created":%d',frame,sample.launched)
  if sample.state==7 then
   r.detail=r.detail..string.format(',"early_us":%.3f',sample.early or 0)
   for _,p in ipairs(phases) do
    r.detail=r.detail..string.format(',"%s_us":%.3f',p[2],sample[p[2]] or 0)
   end
  end
 end
 if active(sample.state) then
  r.active=r.active+1
  r.combat=math.max(r.combat,dt)
  if sample.beam then r.beam=r.beam+1 end
 end
 sample=nil
end)
tap(0x3581,function()
 if not sample or read(0x9478)~=0 then return end
 if cpu.state.IX.value~=(read(0x961f)==1 and 0x9030 or 0x9010) then return end
 local batch=read(0x960d)-1
 if batch<0 or batch>=4 then fail("invalid formation batch") return end
 sample.row.groups=sample.row.groups | (1<<batch)
 sample.row.last=frame
end)
local function report()
 local f=assert(io.open("timing.json","w"))
 f:write(string.format('{"frames":%d,"error":"%s","wanted":%d,"boards":[',frame,problem,wanted))
 for b=first,last do
  local r=rows[b]
  if b>first then f:write(",") end
  f:write(string.format('{"board":%d,"groups":%d,"samples":%d,"combat_samples":%d,"beam_samples":%d,"peak_us":%.3f,"combat_peak_us":%.3f,"late":%d,"peak_state":%d,"peak_detail":{%s}}',b,r.groups,r.n,r.active,r.beam,r.peak,r.combat,r.late,r.slow,r.detail or ""))
 end
 f:write("]}")
 f:close()
end
m.ioport.ports[":DSW2"].fields["Lives"].user_value=0
emu.register_frame_done(function()
 assert(taps and dev.taps)
 frame=frame+1
 local sys=m.ioport.ports[":SYSTEM"].fields
 local p=m.ioport.ports[":P1"].fields
 if frame==600 then sys["Coin 1"]:set_value(1) elseif frame==606 then sys["Coin 1"]:set_value(0)
 elseif frame==640 then sys["1 Player Start"]:set_value(1) elseif frame==646 then sys["1 Player Start"]:set_value(0) end
 p["P1 Left"]:set_value(frame%160<80 and 1 or 0)
 p["P1 Right"]:set_value(frame%160>=80 and 1 or 0)
 p["P1 Button 1"]:set_value(frame%6<3 and 1 or 0)
 local r=rows[wanted]
 if r and r.groups==15 and frame-r.last>=120 then
  wanted=wanted+1
  started=frame
 end
 if wanted<=last and read(0x9609)+1~=wanted and not dev.pending() and read(0x9669)~=0 and read(0x942b)==3 and active(read(0x942c)) and read(0x9000)==255 then
  dev.request(wanted)
 end
 if frame-started>6500 or frame>65000 then fail("board timeout") end
 if wanted>last or problem~="" then report();m:exit()
 elseif frame%600==0 then report() end
end)
