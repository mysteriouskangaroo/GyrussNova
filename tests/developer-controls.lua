-- Real game boot + declared developer-control jumps. No direct test ROM/RAM patches.
local m=manager.machine
local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]

-- Support current five-byte scores and preserved source-built six-digit controls.
local wide_score=mem:read_u16(0x06c1)==0x9b30
local function score_addr(p)return wide_score and(0x9b30+p*5)or(0x9663+p*3)end

local reference=dofile(assert(os.getenv("GYRUSS_STAGE_REFERENCE")))
local taps={};local frames=0;local resets=0;local jumps={};local errors={}
local plan={25,26,27,49,73,96,95,96,3,4,24,1,28,4,52,76,1,2}
local index=1;local last=nil;local active_at=nil;local armed=false;local nmi=nil;local max_nmi=0;local nested=0
local last_lives,last_power,last_orbs,last_score=nil,nil,nil,nil
local function fail(s)errors[#errors+1]=s end
local function snapshot()
 local s={};for _,a in ipairs({0x9600,0x9662,0x900f,0x930e,score_addr(0),score_addr(0)+1,score_addr(0)+2,score_addr(1),score_addr(1)+1,score_addr(1)+2})do s[a]=mem:read_u8(a)end;return s
end
local install=dofile(assert(os.getenv("GYRUSS_DEV_CONTROLS")))
local held_keys={}
local dev
local function jumped(e)
 jumps[#jumps+1]=e
 -- The redirect has been accepted, but the native advance has not run yet.
 -- A second skip requested here must be dropped when board 96 becomes live.
 if e.stage==95 and e.target==96 then assert(dev.request())end
end
dev=install({keyboard=false,key_reader=function(k)return held_keys[k]or false end,on_jump=jumped})
for stage=1,256 do assert(dev.stage_difficulty(stage-1)==reference[stage],"selected-stage index mismatch "..stage)end
for _,invalid in ipairs({0,96.5,97,256})do
 assert(not dev.request(invalid) and not dev.pending(),"invalid developer jump accepted")
end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()local pc=cpu.state["PC"].value;if pc==a or pc==a+1 then fn()end end)end
tap(0x4ea,"developer-reset",function()if #jumps>0 then resets=resets+1 end end)
tap(0x103,"developer-nmi",function()if nmi then nested=nested+1 end;nmi=emu.time()end)
tap(0x1a8,"developer-nmi-return",function()if nmi then max_nmi=math.max(max_nmi,emu.time()-nmi);nmi=nil end end)
-- Let the direct loop-two bonus jump play out to all four releases.
-- A second source or a different rotation/direction still has the same shape.
local released,seen=0,{}
tap(0x976a,"developer-bonus-release",function()
 if mem:read_u8(0x9609)~=27 or mem:read_u8(0x942b)~=3 then return end
 local id=mem:read_u8(0x9b2f)
 if id<24 or id>47 then fail("non-bonus source after jump")end
 if (mem:read_u8(0x9ead)&128)~=0 then
  local shape=id&0xfd
  if seen[shape]then fail("repeated bonus shape "..shape)end
  seen[shape]=true
 end
 released=released+1
end)
local sys=m.ioport.ports[":SYSTEM"].fields
local p1=m.ioport.ports[":P1"].fields
m.ioport.ports[":DSW2"].fields["Lives"].user_value=0
local finish_at=nil
emu.register_frame_done(function()
 assert(taps);assert(dev.taps);frames=frames+1
 if frames==600 then sys["Coin 1"]:set_value(1)end
 if frames==606 then sys["Coin 1"]:set_value(0)end
 if frames==640 then sys["1 Player Start"]:set_value(1)end
 if frames==646 then sys["1 Player Start"]:set_value(0)end
 if not armed and frames==100 then
  dev.frame({},{F1=true}) -- F1 during attract must not queue a jump.
  if dev.pending()then fail("attract skip accepted")end
  dev.frame({LSHIFT=true},{F1=true});dev.frame({},{BACKSPACE=true});armed=true
 end
 local state=mem:read_u8(0x942c)
 local active=mem:read_u8(0x9669)~=0 and mem:read_u8(0x942b)==3 and mem:read_u8(0x9000)==255 and(state==7 or state==17)
 dev.poll()
 if active and not dev.pending()and not finish_at then
  if last then
   local n=last-1
   if mem:read_u8(0x9609)~=n or mem:read_u8(0x960b)~=n%24 then fail("wrong total/cycle for board"..last)end
   if mem:read_u8(0x960a)~=reference[last]then fail("wrong difficulty index board"..last..":"..mem:read_u8(0x960a).." expected"..reference[last])end
   if (mem:read_u8(0x91ae)~=0)~=(last%4==0)then fail("wrong regular/chance mode")end
   for a,v in pairs(last_score)do if mem:read_u8(a)~=v then fail(string.format("skip changed %04X",a))end end
   if last%4==0 then
    local row=0x9f1a+10*(n//24)
    if mem:read_u16(0x9e32)~=row or mem:read_u8(0x9e31)~=n or (mem:read_u8(0x9ead)&0x80)~=(mem:read_u8(row+2)&0x80)then fail("stale bonus policy at "..last)end
   end
   if last==96 then
    dev.frame({},{F1=true})
    if dev.pending() or dev.request() then fail("next-board skip accepted on final Earth")end
   end
   last=nil;active_at=frames -- Keep F1 held through five more active frames.
  end
  if not active_at then active_at=frames end
  if frames-active_at>=5 and (mem:read_u8(0x9609)~=27 or released==4)then
   held_keys={};dev.poll()
   if index>#plan then finish_at=frames+120
   else
    last=plan[index];last_score=snapshot()
    -- Exercise keyboard menu/selection for25; actual F1 edge for3->4 and1->2.
    if index==1 then
     dev.frame({LSHIFT=true},{F1=true});dev.frame({},{UP=true});dev.frame({},{ENTER=true})
    elseif last==96 and mem:read_u8(0x9609)==72 then
     -- Board 73 plus a full trip would be 97. Both controls must stop at 96.
     dev.frame({LSHIFT=true},{F1=true});dev.frame({},{UP=true})
     dev.frame({},{RIGHT=true});dev.frame({},{ENTER=true})
    elseif last==95 then
     dev.frame({RSHIFT=true},{F1=true});dev.frame({},{LEFT=true});dev.frame({},{ENTER=true})
    elseif (last==4 and mem:read_u8(0x9609)==2) or last==2 or last==96 then
     held_keys={F1=true};dev.poll() -- Actual production edge polling. Hold through the jump.
    else assert(dev.request(last))end
    active_at=nil;index=index+1
   end
  end
 end
 if finish_at or frames>12000 or #errors>0 then
  if finish_at and frames<finish_at and #errors==0 then return end
  local passed=#errors==0 and released==4 and #jumps==#plan and index>#plan and resets==0 and nested==0 and max_nmi<1/60.606
  local f=assert(io.open("result.json","w"));f:write(string.format('{"passed":%s,"frames":%d,"jumps":%d,"resets":%d,"nested_nmi":%d,"max_nmi_us":%.3f,"errors":[',tostring(passed),frames,#jumps,resets,nested,max_nmi*1000000));for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end;f:write(']}');f:close();m:exit()
 end
end)
