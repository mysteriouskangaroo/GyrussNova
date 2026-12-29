-- Call the assembled text routines for every destination. Inspect the
-- complete tile row and adjacent cells independently of the text records.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local frame,cases,errors=0,0,{}
local glyph={L=0x8b,B=0xb5,D=0x01,["!"]=0x67,[" "]=0x83,["1"]=0x17,["2"]=0x8f,["3"]=0x73,
 W=0x2a,A=0xee,R=0x6d,P=0xfa,S=0x37,T=0x39,O=0xb1,H=0x7f,E=0x0f,
 C=0xdc,F=0x93,N=0x47,U=0xf5,G=0x9d,Y=0xa7,I=0x48,M=0x3a}
local function invoke(pc,id)
 mem:write_u8(0xc000,0)
 mem:write_u8(0xc180,0)
 mem:write_u8(0x9fa0,0xc3)
 mem:write_u16(0x9fa1,0x9fa0)
 mem:write_u16(0x9ff0,0x9fa0)
 cpu.state.AF.value=id<<8
 cpu.state.SP.value=0x9ff0
 cpu.state.PC.value=pc
 coroutine.yield()
 assert(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2,"caption routine did not return")
end
local function check(start,span,text,color)
 for i=-1,span do
  local addr=start-i*32
  local ch=i>=0 and i<#text and text:sub(i+1,i+1) or " "
  local expected=(i<0 or i==span)and 0x55 or assert(glyph[ch])
  if mem:read_u8(addr)~=expected or (ch~=" " and mem:read_u8(addr-0x400)~=color)then
   errors[#errors+1]=string.format("case %d %s tile %04X",cases,text,addr)
  end
 end
end
local co=coroutine.create(function()
 for i=-1,14 do mem:write_u8(0x86d0-i*32,(i==-1 or i==14) and 0x55 or 0x83)end
 invoke(0x07e4,0x14)
 check(0x86d0,14,"CHARANGE STAGE",1)
 invoke(0x381c,0x14)
 check(0x86d0,14,"",0)
 -- This isolated decoder fixture skips the banner. Supply its two records
 -- from the compiled chip. bonus-wins.lua observes the real IRQ transfer.
 local sub=m.devices[":sub"].spaces.program
 for i=0,55 do mem:write_u8(0xa1c8+i,sub:read_u8(0xe900+i))end
 for i=-1,24 do mem:write_u8(0x876e-i*32,(i==-1 or i==24) and 0x55 or 0x83)end
 invoke(0x07e4,0x19)
 for i=0,23 do
  assert(mem:read_u8(0x876e-i*32)==sub:read_u8(0xe903+i),"perfect heading")
 end
 invoke(0x381c,0x19)
 check(0x876e,24,"",0)
 invoke(0x07e4,0x18)
 invoke(0x07e4,0x1e)
 check(0x876e,24,"     FAILURE BONUS",1)
 invoke(0x381c,0x19)
 check(0x876e,24,"",0)
 for i,name in ipairs({"MEPTUNE","URANUS","SATURN","YUPITER","MARS","EARF"})do
  for n=0,3 do
   cases=cases+1
   local start,span=0x8734,22
   if n==0 then start,span=0x870a,17 end
   for k=-1,span do
    mem:write_u8(start-k*32,(k<0 or k==span)and 0x55 or 0x83)
    mem:write_u8(start-k*32-0x400,0x55)
   end
   if n==0 then
    invoke(0x07e4,0x20+i-1)
    check(start,span,"GO TO THE "..name,({5,6,1,15,13,6})[i])
    invoke(0x381c,0x20)
   else
    invoke(0x07e4,0x2f-n)
    invoke(0x07e4,0x26+i-1)
    check(start,span,(n==1 and " 1 WARP" or n.." WARPS").." TO THE "..name,1)
    invoke(0x381c,0x2c)
    invoke(0x381c,0x26)
   end
   check(start,span,"",0)
  end
 end
end)
emu.register_frame_done(function()
 frame=frame+1
 if frame<700 then return end
 local ok,err=coroutine.resume(co)
 if not ok then errors[#errors+1]=tostring(err)end
 if not ok or coroutine.status(co)=="dead" then
  local f=assert(io.open("destinations.json","w"))
  f:write(string.format('{"cases":%d,"passed":%s,"errors":[',cases,tostring(#errors==0 and cases==24)))
  for k,e in ipairs(errors)do if k>1 then f:write(",")end;f:write(string.format("%q",e))end
  f:write("]}");f:close();m:exit()
 end
end)
