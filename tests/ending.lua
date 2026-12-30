-- Test-only boarding shortcut. Play the full bonus wave and enter the
-- results through the real game. Seed a hit count only for the perfect case.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local sys=m.ioport.ports[":SYSTEM"].fields
local dev=dofile(os.getenv("GYRUSS_DEV_CONTROLS"))({keyboard=false})
local function r(a)return mem:read_u8(a)end
local function w(a,v)mem:write_u8(a,v)end
local function score(a)
 local t=r(a+4)*10000000+r(a+3)*1000000
 for i=0,2 do local v=r(a+i);t=t+((v>>4)*10+(v&15))*100^i end
 return math.floor(t)
end
local frames,last,age=0,-1,0
local taps={}
local target=tonumber(os.getenv("END_BOARD") or 96)
local lives=tonumber(os.getenv("END_LIVES") or 4)
local players=tonumber(os.getenv("END_PLAYERS") or 1)
local perfect=os.getenv("END_PERFECT")=="1"
local player=tonumber(os.getenv("END_PLAYER") or 0)
local active=0x9b30+5*player
local other=0x9b35-5*player
local requested,ended,ranked,done,cue=false,false,false,false,false
local errors,observed={},{}
local before,extra
local function check(v,msg)if not v then errors[#errors+1]=msg end end
-- Compare dedicated star positions and the complete Earth sprite block
-- across the payout and the long final-score hold.
local function sprite_bytes(first,last,step)
 local bytes={}
 for a=first,last,step do bytes[#bytes+1]=r(a)end
 return string.char(table.unpack(bytes))
end
local function check_trip(trip)
 local cells={0xfc,0xbf,0x88,0x6a,0x83,r(0x3362+trip),0xf5,0xc0}
 for i,glyph in ipairs(cells)do
  check(r(0x86bf-32*(i-1))==glyph,"TRIP "..trip.."/4 cell "..i)
 end
 check(r(0x81ff)==0x25,"trip slash bank")
end
local function finish(reason)
 check(ended==(target==96),"wrong ending route")
 check(done,reason)
 if ended then check(observed.ending>=720+extra and observed.ending<770+extra,"ending hold")end
 local f=assert(io.open("result.json","w"))
 f:write('{"passed":',tostring(#errors==0),',"frames":',frames,',"reason":"',reason,'","errors":[')
 for i,msg in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',msg))end
 f:write(']}')
 f:close()
 m:exit()
end
local function amount(de,v)
 local digits=string.format("%08d",v):gsub("^0+","")
 if v==0 then digits="00"end
 for i=0,7 do
  local digit=digits:sub(#digits-i,#digits-i)
  local glyph=i>=#digits and 0x83 or r(0x3362+tonumber(digit))
  check(r(de-32*(7-i))==glyph,"amount digit "..i)
 end
end
local out=assert(io.open("ending.log","w"))
local function log(s)out:write(frames," ",s,"\n");out:flush()end
local function tap(pc,fn)
 taps[#taps+1]=mem:install_read_tap(pc,pc,"end"..pc,function()
  if cpu.state.PC.value==pc or cpu.state.PC.value==pc+1 then fn()end
 end)
end
-- For a P2 victory let P1 lose a single life first. Only P2 jumps.
tap(0x910,function()
 if player==1 and not requested then w(0x9600,1)end
end)
tap(0x4ea,function()if requested then check(false,"reset")end end)
tap(0xc2a,function()if requested and perfect then w(0x917e,0x40)end end)
tap(0x3b71,function()before=score(active);extra=math.max(0,r(0x9600)-1);log("after bonus "..before.." remaining "..r(0x9600))end)
taps[#taps+1]=mem:install_write_tap(0xc100,0xc100,"end-song",function(_,v)
 if requested and v>=0x24 and v<0x2b then if v==37 then cue=true end;log("song "..v)end
end)
local function pulse(f,n)
 if frames==f then sys[n]:set_value(1)elseif frames==f+6 then sys[n]:set_value(0)end
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 pulse(600,"Coin 1")
 if players==2 then pulse(635,"Coin 1")end
 pulse(680,players==2 and "2 Players Start" or "1 Player Start")
 local state=r(0x942c)
 dev.poll()
 if r(0x9669)~=0 and r(0x942b)==3 then
  if state~=last then
   age=0;last=state
   log(string.format("state %d player %d board %d lives %d score %d tag %d",state,r(0x9662),r(0x9609)+1,r(0x9600),score(active),r(0x9b3a)))
  end
  age=age+1
  if state==7 and not requested and r(0x9662)==player and age==10 then
   check_trip(1)
   m.video:snapshot()
   w(0x9600,lives)
   assert(dev.request(target));requested=true
  elseif requested then
   if state==17 and age==12 then
    check_trip(target//24) -- Earth still belongs to the current trip.
    if target==96 then
     dev.frame({},{F1=true})
     check(not dev.pending(),"F1 should leave the final Earth bonus running")
    end
   end
   if state==18 then observed.results=(observed.results or 0)+1 end
   if state==19 then
    ended=true
    observed.ending=age
    if age>=32 then
     local stars=sprite_bytes(0x9938,0x9957,4)
     local earth=sprite_bytes(0x9818,0x985f,1)
     if observed.stars then
      check(stars~=observed.stars,"frozen stars at ending frame "..age)
      check(earth==observed.earth,"Earth changed at ending frame "..age)
     end
     observed.stars,observed.earth=stars,earth
    end
    if age==2 then
     check(observed.results==255,"bonus hold")
     check(before==(perfect and 40000 or 0),"bonus score")
    end
    if age==50+extra then
     check(extra==lives-1+(perfect and 1 or 0),"reserve count at results exit")
     check(cue,"missing fanfare")
     check(r(0x86e9)==0x03 and r(0x86bb)~=0x25,"message or premature score")
     check(score(0x9300)==25000*extra,"bonus")
     amount(0x8598,25000*extra)
     check(r(0x8777)==0xee and r(0x8757)==0xf2 and r(0x8778)==0xf3 and r(0x8758)==0xf4,"bonus ship")
     local n=tostring(extra)
     for i=1,#n do check(r(0x8738-32*(i-1))==r(0x3362+tonumber(n:sub(i,i))),"reserve digit")end
     for i,v in ipairs({0x0d,0x83,0x8f,0x76,0x6e,0x6e,0x6e,0x83,0xf6})do
      check(r(0x86b8-32*(i-1))==v,"formula "..i)
     end
     check(r(0x81b8)==0x25,"equals bank")
    elseif age==175+extra then
     check(score(active)==before+25000*extra,"final")
     check(score(other)==0,"other score")
     amount(0x867c,before+25000*extra)
     check(r(0x86bb)==0x25,"final label")
    end
   elseif state==10 and age==12 then
    ranked=true
    check(r(0x9b3a)==97 and r(0x85b1)==0x34 and r(0x8591)==0xe8 and r(0x8571)==0xe8,"ALL missing")
    check(r(0x86dd)==0x63 and r(0x82af)==6,"footer and headings")
    check(r(0x9620+32*player)==0 and r(0x9600)==0,"active finisher")
   elseif state==11 and age==40 and before==0 and extra==0 then
    check(r(0x9b3a)==0 and r(0x8771)==r(0x3363) and r(0x86af)==0x37,"nonqualifier leaderboard")
    ranked=true
   end
   if state==10 then
    -- Either fresh Start confirms a letter. Exercising all three also
    -- keeps the final two-player scenario inside the emulator limit.
    pulse(frames-age+18,"1 Player Start")
    pulse(frames-age+32,"2 Players Start")
    pulse(frames-age+46,"1 Player Start")
   elseif state==11 and age==1 then
    sys["1 Player Start"]:set_value(0)
   end
   if (state==17 or state==18 or state==10) and age==12 or state==11 and age==40 or state==19 and (age==50+extra or age==175+extra) then
    log("snapshot "..state.." bonus "..score(0x9300).." score "..score(active));m.video:snapshot()
   end
   if state==7 and (r(0x9662)~=player or r(0x9609)==target) then
    done=(players==2 and ranked and r(0x9662)==1 and r(0x9609)==0)
        or (target<96 and r(0x9609)==target)
    check_trip(target<96 and target//24+1 or 1) -- New trip or the other player.
    finish("next")
   end
  end
 elseif requested then done=(players==1 or player==1) and ranked;finish("exit")end
 if frames>8100 then finish("timeout")end
end)
