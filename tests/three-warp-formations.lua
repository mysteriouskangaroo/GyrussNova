-- Source-built Z80 fixtures, declared mapped-RAM calls and bounded16-tick batches.
local m=manager.machine
local cpu=m.devices[":maincpu"];local mem=cpu.spaces["program"]
local config=dofile(assert(os.getenv("GYRUSS_FORMATION_CONFIG")))
local nova=config.nova
local cases=config.cases
local current,index,returned=nil,0,false
local errors,init_checks,traces,vectors={},0,{},{}
local ticks=0;local taps={}
local captions={};local current_captions={}
local function fail(s)if #errors<8 then errors[#errors+1]=string.format("case%d/%s:%s",index,current.kind,s)end end
local function tap(a,name,fn)taps[#taps+1]=mem:install_read_tap(a,a,name,function()local p=cpu.state["PC"].value;if p==a or p==a+1 then fn()end end)end
tap(0x9fa0,"formation-fixture-return",function()returned=true end)
tap(0x26cf,"formation-route-tick",function()ticks=ticks+1 end)
tap(0x26e2,"formation-dense-position",function()
 if not config.dense or not current or current.kind~="route"or current.phase~="route"then return end
 current.dense_samples[#current.dense_samples+1]={ticks,mem:read_u8(0x9810)*256+mem:read_u8(0x9013),mem:read_u8(0x9813)*256+mem:read_u8(0x9012),mem:read_u8(0x9011),mem:read_u8(0x9016),mem:read_u8(0x9017),mem:read_u8(0x901a)}
end)
tap(0x38,"warp-caption-commands",function()if current and current.kind=="caption"then current_captions[#current_captions+1]=cpu.state["DE"].value end end)
local function call(a)
 mem:write_u16(0x9ff0,0x9fa0);cpu.state["SP"].value=0x9ff0;cpu.state["PC"].value=a;returned=false
end
local function setup(c)
 current=c;ticks=0;current_captions={}
 mem:write_u8(0xc180,0)
 -- 9680..977F contains the installed vector selector and shot code.
 for a=0x9000,0x97ff do
  if not nova or a<0x9680 or a>=0x9780 then mem:write_u8(a,0)end
 end
 for a=0x9800,0x9937 do mem:write_u8(a,0)end
 for a=0x9b00,0x9b2f do mem:write_u8(a,0)end
 mem:write_u8(0x9b00,c.rotation or 0);mem:write_u8(0x9b01,c.reverse or 0)
 for a=0x9500,0x953f do mem:write_u8(a,255)end
 mem:write_u8(0x9669,1);mem:write_u8(0x9000,255)
 mem:write_u8(0x9407,c.side or 0);mem:write_u8(0x960b,c.stage or 0)
 mem:write_u8(0x91ae,c.bonus and 51 or 0);mem:write_u8(0x9601,36);mem:write_u8(0x9605,36)
 if config.dense and c.bonus then mem:write_u8(0x9400,c.record[3]%2)end
 mem:write_u8(0x9fa0,0xc3);mem:write_u16(0x9fa1,0x9fa0)
 --16 actual26CF calls, stopping immediately when the route terminator changes+0A.
 local code={0x06,16,0xc5,0xcd,0xcf,0x26,0xc1,0xdd,0x7e,10,0xfe,1,0x20,2,0x10,0xf2,0xc3,0xa0,0x9f}
 if config.dense then
  -- One virtual video frame per real native update, including alternating
  -- chance1x/2x movement. MAME batching is only a fixture acceleration.
  code={0x06,16,0xc5,0x21,0,0x94,0x34,0xcd,0xcf,0x26,0xc1,0xdd,0x7e,10,0xfe,1,0x20,2,0x10,0xee,0xc3,0xa0,0x9f}
 end
 -- Direct initializer calls use the independent spacing selector in C.
 -- The three-byte record temporarily occupies the start of the driver.
 for i,v in ipairs(code)do mem:write_u8(0x9fa4+i-1,v)end
 for i,v in ipairs({0xe5,0xd5,0xcd,0xf4,0x02,0xd1,0xe1,0x0e,0x80,0xc3,0x81,0x35})do mem:write_u8(0x9fbc+i-1,v)end
 cpu.state["IX"].value=0x9010;cpu.state["IY"].value=0x9810
 if c.kind=="caption"then call(0x38c9)
 elseif c.kind=="init"then
  mem:write_u8(0x960d,c.batch);mem:write_u8(0x9602,c.batch*10);call(0x3530)
 elseif c.kind=="vector"then
  mem:write_u8(0x9011,c.heading);mem:write_u8(0x9012,0x79);mem:write_u8(0x9013,0xb3)
  mem:write_u8(0x9810,0x91);mem:write_u8(0x9813,0x6b)
  cpu.state["HL"].value=c.table;call(0x4f37)
 else
  -- These calls bypass the preview queue. Seed its catalog group so the
  -- initializer captures the source planet's vector instead of always using 0.
  if nova then mem:write_u8(0x9b2f,(c.stage&0xfc)+(c.bonus and 24 or 0))end
  if c.record then
   c.driver=code
   for i,v in ipairs(c.record)do mem:write_u8(0x9fa4+i-1,v)end
   c.p=0x9fa4
  end
  cpu.state["HL"].value=c.p;cpu.state["DE"].value=8;c.phase="init";c.samples={};c.dense_samples={};call(nova and 0x9fbc or 0x3581)
 end
end
local function angle(a,phase,side)
 if nova and phase==1 then a=128-a elseif nova and phase==2 then a=-a end
 if nova and current.reverse and current.reverse~=0 then a=-a end
 if nova then a=a+(current.rotation or 0)end
 return(a+side*128)%256
end
local function route(r,phase)
 if nova and(phase==1 or phase==2)then r=r~128 end
 if nova and current.reverse and current.reverse~=0 then r=r~128 end
 return r
end
local function check(c)
 if not returned then fail("CPU fixture did not return");return end
 if c.kind=="caption"then
  if #current_captions~=2 or current_captions[1]~=c.warp or current_captions[2]~=c.planet then fail("warp/destination caption")end
  captions[#captions+1]=current_captions
 elseif c.kind=="init"then
  if nova then c.rotation=mem:read_u8(0x9b00);c.reverse=mem:read_u8(0x9b01)end
  init_checks=init_checks+#c.records
  for i,r in ipairs(c.records)do
   local a=0x9010+(i-1)*16;local s=0x9810+(i-1)*8
   if mem:read_u8(s+3)~=angle(r[1],c.phase,c.side)then fail("initial angle")end
   if mem:read_u8(a+5)~=route(r[2],c.phase)then fail("route direction")end
   local wait=math.min(255,(r[3]*c.spacing)//100)
   if mem:read_u8(a+8)~=wait then fail("launch spacing changed")end
   if mem:read_u8(a)~=255 or mem:read_u8(s)~=255 or mem:read_u8(a+10)~=0 then fail("actor setup")end
  end
  if mem:read_u8(0x913e)~=#c.records then fail("actor count")end
 elseif c.kind=="vector"then
  vectors[#vectors+1]={mem:read_u8(0x9813),mem:read_u8(0x9012),mem:read_u8(0x9810),mem:read_u8(0x9013),cpu.state["AF"].value&0xffd7,cpu.state["BC"].value,cpu.state["DE"].value,cpu.state["HL"].value}
 else
  if c.phase=="init"then
   if c.record then
    for i=1,3 do mem:write_u8(0x9fa3+i,c.driver[i])end
    c.driver=nil
   end
   mem:write_u8(0x901a,1);c.phase="route";call(0x26ef);return false
  end
  c.samples[#c.samples+1]={ticks,mem:read_u8(0x9810)*256+mem:read_u8(0x9013),mem:read_u8(0x9813)*256+mem:read_u8(0x9012),mem:read_u8(0x9011),mem:read_u8(0x9016),mem:read_u8(0x9017),mem:read_u8(0x901a)}
  if mem:read_u8(0x901a)~=1 then
   traces[#traces+1]={key=c.key,phase=c.reflection,samples=config.dense and c.dense_samples or c.samples};return
  end
  if ticks>2000 then fail("route did not finish");return end
  call(0x9fa4);return false
 end
end
local fixture_bootframes=0
emu.register_frame_done(function()
 fixture_bootframes=fixture_bootframes+1;if fixture_bootframes<700 then return end
 assert(taps)
 if current and check(current)==false then return end
 if #errors>0 or index==#cases then
  local f=assert(io.open("result.json","w"));f:write(string.format('{"passed":%s,"cases":%d,"actor_initializations":%d,"errors":[',tostring(#errors==0),index,init_checks))
  for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
  f:write('],"captions":[')
  for i,v in ipairs(captions)do if i>1 then f:write(',')end;f:write('['..table.concat(v,',')..']')end
  f:write('],"vectors":[')
  for i,v in ipairs(vectors)do if i>1 then f:write(',')end;f:write('['..table.concat(v,',')..']')end
  f:write('],"traces":[')
  for i,t in ipairs(traces)do
   if i>1 then f:write(',')end;f:write(string.format('{"key":%q,"phase":%d,"samples":[',t.key,t.phase))
   for j,v in ipairs(t.samples)do if j>1 then f:write(',')end;f:write('['..table.concat(v,',')..']')end;f:write(']}')
  end
  f:write(']}');f:close();m:exit();return
 end
 index=index+1;setup(cases[index])
end)
