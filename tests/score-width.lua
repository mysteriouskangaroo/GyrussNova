-- Declared isolated RAM/PC fixtures, executing the exact packaged Z80 image.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_SCORE_CONFIG')))
-- Built-in rows have no trip history. A played row stores one plus
-- completed stages, including first-wave losses and fourth-trip finishes.
local stages={97,96,25,2,1}
local index,current,returned=0,nil,false;local errors={};local checks=0;local frames=0
local taps={mem:install_read_tap(0x9fa0,0x9fa0,'score-width-return',function()
 local p=cpu.state.PC.value;if p==0x9fa0 or p==0x9fa1 then returned=true end
end)}
local function rb(a)return mem:read_u8(a)end
local function wb(a,v)mem:write_u8(a,v)end
local function put(a,n)
 for i=0,2 do local v=n%100;wb(a+i,(v//10)*16+v%10);n=n//100 end
 wb(a+3,n%10);wb(a+4,n//10)
end
local function get(a)
 local n=0;for i=2,0,-1 do local v=rb(a+i);n=n*100+(v>>4)*10+(v&15)end
 return n+rb(a+3)*1000000+rb(a+4)*10000000
end
local function check(v,s)checks=checks+1;if not v and #errors<16 then errors[#errors+1]='case'..index..': '..s end end
local function glyphs(n)
 local text=string.format('%08d',n%100000000)
 if n>=100000000 then text=string.char(65+n//10000000-10)..text:sub(2)end
 local out={};local begun=false
 for i=1,8 do
  local c=text:byte(i);local code
  if c>=65 then code=rb(0x4ddc+c-65);begun=true
  else local digit=c-48;if digit~=0 or i>=7 then begun=true end;code=begun and rb(0x3362+digit)or 0x83 end
  out[i]=code
 end
 return out
end
local function display(address,n,color)
 for i,g in ipairs(glyphs(n))do check(rb(address-(i-1)*32)==g,'display digit'..i);check(rb(address-(i-1)*32-1024)==color,'display color')end
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1;if frames<700 then return end
 if current then
  check(returned,'routine did not return')
  local c=current
  if c.kind=='award'then
   check(get(0x9b30+c.player*5)==c.expected,'actual five-byte award')
   check(get(0x9b30+(1-c.player)*5)==c.other,'other player changed')
   check(get(0x940b)==math.max(c.high,c.expected),'high-score comparison/copy')
   display(c.player==0 and 0x87a1 or 0x8521,c.expected,0x10)
  elseif c.kind=='draw'then display(c.address,c.score,c.color)
  elseif c.kind=='new'then
   check(get(0x9b30)==0 and get(0x9b35)==0,'new-game reset')
   check(get(0x940b)==c.high,'new game reset high score')
   for i,v in ipairs(c.leaders)do check(get(0x9b40+8*(i-1))==v,'new game reset leaderboard')end
   for i,v in ipairs(stages)do check(rb(0x9b39+i)==v,'new game reset stages')end
   check(cpu.state.HL.value==0,'native new-game HL return')
  elseif c.kind=='insert'then
   check((cpu.state.AF.value&1)==(c.qualifies and 0 or 1),'qualification carry')
   for i,v in ipairs(c.expected)do
    check(get(0x9b40+8*(i-1))==v.score,'leader score/rank '..i)
    local tag=stages[i]
    if c.qualifies and i>c.rank then tag=i==c.rank+1 and 73 or stages[i-1]end
    check(rb(0x9b39+i)==tag,'stage shifted separately from score '..i)
    for k=0,2 do check(rb(0x9b45+8*(i-1)+k)==v.initials[k+1],'leader initials '..i)end
   end
   if c.qualifies then
    check(mem:read_u16(0x9411)==0x9b45+c.rank*8,'initials RAM cursor')
    check(mem:read_u16(0x9413)==0x8511+c.rank*2,'initials video cursor')
   end
  elseif c.kind=='rows'then
   local headings='SCORE  STAGE NAME'
   for j=1,#headings do
    local address=0x86af-32*(j-1)
    local codes={S=0x37,C=0xdc,O=0xb1,R=0x6d,E=0x0f,T=0x39,A=0xee,G=0x9d,N=0x47,M=0x3a,[' ']=0x83}
    check(rb(address)==codes[headings:sub(j,j)],'heading font '..j)
    check(rb(address-1024)==6,'heading color '..j)
   end
   for i,n in ipairs(c.leaders)do
    display(0x8711+2*(i-1),n,c.colors[i])
    local at=0x85b1+2*(i-1)
    local stage=stages[i]-1
    local expected=stage==96 and {0x34,0xe8,0xe8}
        or {0x55,stage>=10 and rb(0x3362+stage//10) or 0x55,rb(0x3362+stage%10)}
    -- A single digit starts at x17 and the final cell remains untouched.
    if stage<10 then expected[2],expected[3]=expected[3],0x55 end
    for k,g in ipairs(expected)do check(rb(at-32*(k-1))==g,'stage glyph '..i..'/'..k)end
    for k=0,2 do check(rb(0x8511+2*(i-1)-32*k)==0x83,'row initials destination')end
   end
  elseif c.kind=='life'then
   check(rb(0x9600)==(c.award and 4 or 3),'extra-life threshold')
   check(rb(0x9604)==c.expected,'extra-life milestone')
   check(get(0x9b30+c.player*5)==c.score,'extra life changed score')
  end
 end
 if index==#cfg.cases or #errors>0 then
  local f=assert(io.open('score-width.json','w'));f:write('{"passed":'..tostring(#errors==0)..',"cases":'..index..',"checks":'..checks..',"errors":[')
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write(']}');f:close();m:exit();return
 end
 index=index+1;current=cfg.cases[index];returned=false;local c=current
 wb(0xc180,0)
 for a=0x9000,0x97ff do if a<0x9680 or a>=0x9780 then wb(a,0)end end
 for a=0x9b30,0x9b67 do wb(a,0)end
 for a=0x8000,0x87ff do wb(a,0x55)end
 wb(0x9669,1);wb(0x9662,c.player or 0)
 for a=0x9500,0x953f do wb(a,255)end
 for i,v in ipairs(stages)do wb(0x9b39+i,v)end
 wb(0x9609,72)
 local entry,af
 if c.kind=='award'then
  put(0x9b30+c.player*5,c.score);put(0x9b30+(1-c.player)*5,c.other);put(0x940b,c.high)
  entry=0x685;af=c.command*256
 elseif c.kind=='draw'then put(c.ram,c.score);entry=c.entry
 elseif c.kind=='new'then
  put(0x9b30,123456789);put(0x9b35,359999999);put(0x940b,c.high)
  for i,v in ipairs(c.leaders)do put(0x9b40+8*(i-1),v)end
  entry=0x14c4
 elseif c.kind=='life'then
  put(0x9b30+c.player*5,c.score);wb(0x9443,c.dip);wb(0x9604,c.flag);wb(0x9600,3)
  entry=0x1617
 elseif c.kind=='insert'or c.kind=='rows'then
  for i,v in ipairs(c.leaders)do
   put(0x9b40+8*(i-1),v)
   for k=0,2 do wb(0x9b45+8*(i-1)+k,c.kind=='rows'and 0x83 or 0x40+i)end
  end
  put(0x9b30+(c.player or 0)*5,c.score or 0)
  entry=c.kind=='insert'and 0x15a0 or 0x143e
 end
 wb(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.SP.value=0x9ff0;cpu.state.AF.value=af or 0;cpu.state.PC.value=entry
end)
