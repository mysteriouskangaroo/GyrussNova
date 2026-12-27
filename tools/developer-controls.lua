-- MAME-only development aid. Never required by the physical ROM.
local function install(options)
 options=options or {}
 local m=manager.machine
 local cpu=m.devices[":maincpu"]
 local mem=cpu.spaces["program"]
 assert(mem:read_u16(0x083e)==0x08b3 and mem:read_u16(0x0852)==0x0c04 and mem:read_u8(0x0df2)==0x78,"Developer controls require the reviewed Gyruss stage layout")
 local three_waves=mem:read_u8(0x0df3)==0
 -- Nova ends on the fourth Earth bonus. The original still has a
 -- wrapping eight-bit board counter.
 local last_stage=three_waves and 4*24 or 256
 local function final_stage()return three_waves and mem:read_u8(0x9609)>=last_stage-1 end
 local input=m.input
 local pending,redirect,menu=nil,false,false
 local selected=1
 local down={}
 local taps={}
 local report=options.on_jump or function()end
 local function notify(s)m:popmessage(s)end
 local function live()return mem:read_u8(0x9669)~=0 and mem:read_u8(0x942b)==3 end
 local function request(stage)
  if stage==nil then
   if final_stage()then return false end
  elseif type(stage)~="number" or stage%1~=0 or stage<1 or stage>last_stage then
   return false
  end
  if pending then return false end
  pending={stage=stage}
  return true
 end
 -- Nova advances rank only on combat boards, including after Earth.
 -- Older builds and the original instead reset at each 24-stage wrap.
 local keep_rank=mem:read_u16(0x0dd7)==0x0036 and mem:read_u16(0x0dd9)==0x1718
 -- On those builds each wrap resets
 -- its base through the0DD5 subtract24 loop (E=5,8,11,0,then repeat).
 -- Reconstruct the source-built game's sequential stage index, without
 -- altering DIP difficulty, score, lives or the per-life orb/power-up state.
 local function stage_difficulty(n)
  local value=0
  for i=1,n do
   if not keep_rank and i%24==0 then
    local a=i
    local e=5
    while true do
     a=a-24;if a<0 then value=e;break end
     e=8;a=a-24;if a<0 then value=e;break end
     e=11;a=a-24;if a<0 then value=e;break end
     e=0
    end
   end
   if (i+(three_waves and 0 or 1))%4~=3 then value=math.min(value+1,17)end
  end
  return value
 end
 local selected_difficulty=nil
 taps[#taps+1]=mem:install_read_tap(0x0830,0x085f,"nova-developer-stage-dispatch",function(a,d,_)
  -- RST10 reads the selected word through0013/0015. Other readers of this
  -- span, including integrity routines, must always receive the native bytes.
  local pc=cpu.state["PC"].value
  local state=mem:read_u8(0x942c)
  if redirect and a==redirect+1 and (pc==0x15 or pc==0x16)then
   redirect=false;return 0x0d
  end
  if not pending or not live()or mem:read_u8(0x9000)~=255 or (state~=7 and state~=17)then return end
  if a~=0x0830+state*2 or (pc~=0x13 and pc~=0x14)then return end
  -- A deferred F1 can reach the last board during a transition. Let
  -- state 17 run normally so the bonus, payout and ending all play.
  if not pending.stage and final_stage()then pending=nil;return end
  local before={stage=mem:read_u8(0x9609)+1,lives=mem:read_u8(0x9600),player=mem:read_u8(0x9662),orbs=mem:read_u8(0x900f),power=mem:read_u8(0x930e)}
  local target=pending.stage
  if target then
   local n=target-1
   mem:write_u8(0x9609,(n-1)%256)
   mem:write_u8(0x960b,(n-1)%24)
   selected_difficulty=stage_difficulty(n)
  end
  -- End the pending orb request along with native0E43's object cleanup.
  -- The next regular initialization rebuilds the real wave population.
  mem:write_u8(0x924e,0)
  mem:write_u8(0x91ae,0)
  redirect=a;pending=nil
  before.target=target or (before.stage%256)+1
  report(before)
  notify(string.format("DEV: board %d (loop %d)",before.target,math.floor((before.target-1)/24)+1))
  return 0xba -- Redirect this single dispatch to native0DBA; no PC/SP patch.
 end)
 taps[#taps+1]=mem:install_read_tap(0x0df2,0x0df2,"nova-developer-stage-index",function()
  local pc=cpu.state["PC"].value
  if selected_difficulty~=nil and (pc==0xdf2 or pc==0xdf3)then
   local n=mem:read_u8(0x9609)
   -- An explicit selection always starts before counter rollover.
   if keep_rank then mem:write_u8(0x961e,mem:read_u8(0x961e)&0x7f)end
   -- A selected chance board bypasses4171; seed its cached tuning profile too.
   -- Normal hardware play loads this at each regular-stage parameter refresh.
   if mem:read_u16(0x41d1)==0x9b2d then
    mem:write_u8(0x9b2d,mem:read_u8(0x4122+math.floor(n/24)))
   end
   mem:write_u8(0x960a,((n+(three_waves and 0 or 1))%4==3)and selected_difficulty or (selected_difficulty-1)%256)
   selected_difficulty=nil
  end
 end)
 local seq={}
 for _,key in ipairs({"F1","LSHIFT","RSHIFT","LEFT","RIGHT","UP","DOWN","ENTER","BACKSPACE"})do seq[key]=input:seq_from_tokens("KEYCODE_"..key)end
 local function keys()
  local held,pressed={},{}
  for k,s in pairs(seq)do
   held[k]=options.key_reader and options.key_reader(k)or (not options.key_reader and input:seq_pressed(s));pressed[k]=held[k]and not down[k];down[k]=held[k]
  end
  return held,pressed
 end
 local function frame(held,pressed)
  if pressed.F1 then
   if held.LSHIFT or held.RSHIFT then
    -- The ending stores 96 as a completion marker, not a new board.
    menu=not menu;selected=math.min(last_stage,mem:read_u8(0x9609)+1)
   elseif not live()then notify("DEV: start a game first")
   elseif final_stage()then notify("DEV: final board")
   elseif request()then notify("DEV: next board queued")end
  end
  if not menu then return end
  if pressed.LEFT then selected=math.max(1,selected-1)end
  if pressed.RIGHT then selected=math.min(last_stage,selected+1)end
  if pressed.UP then selected=math.min(last_stage,selected+24)end
  if pressed.DOWN then selected=math.max(1,selected-24)end
  if pressed.BACKSPACE then menu=false;return end
  if pressed.ENTER then request(selected);menu=false;return end
  notify(string.format("DEV board %d | loop %d | %s\nLeft/Right: board  Up/Down: 24 boards\nEnter: jump  Backspace: cancel",selected,math.floor((selected-1)/24)+1,((selected+(three_waves and 0 or 1))%4==0)and "CHANCE"or "regular"))
 end
 local function poll()assert(taps);local h,p=keys();frame(h,p)end
 if options.keyboard~=false then emu.register_frame_done(poll)end
 if options.start_stage then
  assert(request(options.start_stage),"Developer start board must be in 1.."..last_stage)
 end
 return {request=request,frame=frame,poll=poll,stage_difficulty=stage_difficulty,pending=function()return pending~=nil or redirect~=false or selected_difficulty~=nil end,taps=taps}
end
return install
