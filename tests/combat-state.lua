-- Additional matched inputs for the native build and its preserved baseline.
-- This fixture owns the PC and RAM only while interrupts are disabled.
local function compare(invoke,wb,mem,cpu)
 local lines={}
 local function emit(name,first,last,part)
  local bytes={}
  for i=first,last do bytes[#bytes+1]=string.format('%02x',mem:read_u8(i)) end
  lines[#lines+1]=name..' '..table.concat(bytes)..' '..(part or '')
 end
 local native=mem:read_u16(0x2360)==0x4905
 local function clear()
  for a=0x9000,0x995f do if a<0x9680 or a>=0x9780 then wb(a,0)end end
  for a=0x9e00,0x9eaf do wb(a,0)end
  wb(0x9000,255);wb(0x9669,1)
 end
 clear()
 for _,base in ipairs({0x9c00,0x9c40,0x9c80,0x9cc0,0x9d00,0x9d80}) do
  for h=0,255 do
   wb(0x9011,h);wb(0x9012,(h*13)%256);wb(0x9013,255-h)
   wb(0x9810,(h*83)%256);wb(0x9813,(h*19)%256)
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810;cpu.state.HL.value=base
   invoke(mem:read_u8(0x2339)==0x3a and 0xa6c8 or 0x4f37)
   local s=cpu.state
   emit('vector',0x9012,0x9013,string.format('%02x%02x %04x %04x %04x %04x',
    mem:read_u8(0x9810),mem:read_u8(0x9813),s.AF.value&0xffd7,s.BC.value,s.DE.value,s.HL.value))
  end
 end
 for p=0,1 do for mixed=0,1 do
  clear();wb(0x9662,p);wb(0x9605,36)
  for i=0,35 do
   local a=0x90b0+16*i;wb(a,mixed*({0,255,3,254})[1+i%4]);wb(a+5,17);wb(a+6,34)
  end
  invoke(native and mixed==0 and 0x09e3 or 0x09d2)
  emit('save',0x90b0,0x92ef,tostring(mem:read_u8(0x9605)))
  for a=0x94b0,0x94c0 do wb(a,a%256)end
  for a=0x9860,0x98a7 do wb(a,93) end
  invoke(0x3af2);emit('travel',0x9860,0x98a7);emit('rng',0x94b0,0x94c0)
 end end
 for frame=0,31 do
  clear();wb(0x9400,frame);wb(0x9b2d,16)
  for i=0,9 do
   local a=0x9330+16*i;local v=0x9e50+4*i
   wb(a,i==frame%10 and 0 or 255);wb(a+5,10);wb(a+7,254)
   wb(v,(frame*7+i*64)%256);wb(v+3,(i*73+frame)%256)
  end
  invoke(0x2190);emit('shots',0x9330,0x93cf);emit('art',0x9e50,0x9e77)
  for _,n in ipairs({0,9,12}) do
   clear();wb(0x9400,frame);wb(0x9b2d,16)
   for i=0,n-1 do
    local a=i<10 and 0x9010+16*i or 0x9e00+16*(i-10)
    local v=i<10 and 0x9810+8*i or 0x9e80+8*(i-10)
    wb(a,255);wb(a+1,(i*23+frame)%256);wb(a+2,121);wb(a+3,179)
    wb(a+4,({0,3,7,11,15,19})[1+i%6]);wb(a+7,200);wb(a+9,i)
    wb(a+10,1);wb(a+15,i);wb(v,145);wb(v+3,67)
   end
   invoke(0x2339)
   assert(mem:read_u8(0x922e)==n and mem:read_u8(0x9400)==frame)
   emit('actors',0x9010,0x90af);emit('views',0x9810,0x985f)
   emit('extra',0x9e00,0x9e1f);emit('private',0x9e80,0x9e8f)
  end
 end
 -- The special art path also enters the ordinary orientation lookup.
 for _,pc in ipairs({0x2d1a,0x2d5c,0x2d81})do
  clear()
  for n=0,255 do
   wb(0x9400,n);wb(0x901f,n+(n%3==0 and 1 or 0))
   wb(0x9011,n);wb(0x9019,(n*17)%256)
   for k=0,7 do wb(0x9810+k,(n*43+k*19)%256)end
   cpu.state.IX.value=0x9010;cpu.state.IY.value=0x9810
   invoke(pc);emit('appearance',0x9810,0x9817)
  end
 end
 for pressure=0,40 do
  clear();wb(0x922e,pressure)
  local shots=pressure%11
  for i=0,shots-1 do wb(0x9330+16*i,255)end
  invoke(0x9eb0)
  assert(mem:read_u8(0x9eac)==math.max(0,4-(pressure+shots)//4),'star quota')
  emit('stars',0x9eac,0x9eac)
 end
 local file=assert(io.open('comparisons.txt','w'))
 file:write(table.concat(lines,'\n'));file:close()
end
return compare
