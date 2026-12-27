-- Compare every packed heading and mirror through the actual Nova renderer.
-- Only the canonical source assembly is used for expected triples.
local m=manager.machine
local cpu=m.devices[":maincpu"]
local mem=cpu.spaces.program
local file=assert(io.open(os.getenv("NOVA_POSE_REFERENCE"),"rb"))
local ref=file:read("*a")
file:close()
local function word(addr)return string.unpack("<I2",ref,addr+1)end
local function put(a,v)mem:write_u8(a,v)end
local count,frames=0,0
local co=coroutine.create(function()
 for radius=0,15 do
  for row=0,8 do
   local alt=row==8
   local index=word((alt and 0x31e1 or 0x3b51)+radius*2)
   if not alt then index=index+word(0x3b71+row*2)end
   for bearing=0,15 do
    local a=index+3*(bearing%8)
    local left,right,color=ref:byte(a+1,a+3)
    if bearing>=8 then left,right,color=right,left,color~0xc0 end
    put(0xc180,0);put(0xc000,0)
    put(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0);mem:write_u16(0x9ff0,0x9fa0)
    put(0x9011,alt and 128 or row*32)
    put(0x9019,0);put(0x9662,0);put(0x9780,0) -- unarmored P1, no palette offset
    put(0x901f,mem:read_u8(0x9400))
    put(0x9810,radius*16);put(0x9813,bearing*16)
    cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
    cpu.state.SP.value=0x9ff0
    cpu.state.PC.value=alt and 0x2d5c or 0x2d81
    coroutine.yield()
    assert(cpu.state.PC.value==0x9fa0 and cpu.state.SP.value==0x9ff2)
    for offset,expected in pairs({[1]=left,[5]=right,[2]=color,[6]=color})do
     local actual=mem:read_u8(0x9810+offset)
     assert(actual==expected,string.format("radius %d row %d bearing %d offset %d expected %02x got %02x",radius,row,bearing,offset,expected,actual))
    end
    count=count+1
   end
  end
 end
end)
emu.register_frame_done(function()
 frames=frames+1
 if frames<700 then return end
 local ok,err=coroutine.resume(co)
 if ok and coroutine.status(co)~="dead" then return end
 local f=assert(io.open("result.json","w"))
 f:write(string.format('{"passed":%s,"poses":%d,"error":%q}',tostring(ok and count==2304),count,err or ""))
 f:close();m:exit()
end)
