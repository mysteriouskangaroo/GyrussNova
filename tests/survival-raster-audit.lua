-- Observe the exact native queue tails before clipping; no video/CPU changes.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local subcpu=m.devices[':sub'];local sub=subcpu.spaces.program
local taps={};local rows={};local nonstarrows={};local frames=0;local builds=0;local tails=0;local visible=0;local nonstar=0;local star=0
local death=0;local gameplay=0;local death_active=false;local death_seeds=0
-- Native1AEC temporarily repurposes all14 projectile outputs9900..9934 as
-- harmless ship-death particles (67 initially, then1AE2's animation codes).
-- Track the actual initializer/clear, not just a convenient sprite code.
for _,a in ipairs({0x1aec,0x1b4d})do
 taps[#taps+1]=mem:install_read_tap(a,a,'survival-death-owner-'..a,function()
  local pc=cpu.state.PC.value;if pc==a or pc==a+1 then death_active=a==0x1aec;if death_active then death_seeds=death_seeds+1 end end
 end)
end
local function run(base,bank)
 if mem:read_u8(0x961f)~=1 or mem:read_u8(0x9669)==0 then return end
 builds=builds+1
 for bucket,cap in ipairs({23,41,41,23})do
  local q=base+(bucket-1)*64;local n=sub:read_u8(q)
  for j=cap+1,n do
   tails=tails+1;local index=sub:read_u8(q+j);local a=bank+index*4
   local x=sub:read_u8(a);local y=241-sub:read_u8(a+3)
   local on=x<=255 and x+7>=0 and y<=239 and y+15>=16
   local code=sub:read_u8(a+1);local attr=sub:read_u8(a+2)
   local decorative=(code==0x26 and(attr&0x20)==0)
   local particle_code=code==0x67
   for k=0,4 do if code==mem:read_u8(0x1ae2+k)then particle_code=true end end
   local death_particle=death_active and mem:read_u8(0x9000)==0xb4 and mem:read_u8(0xa7fd)~=0 and index>=0x40 and index<=0x4d and particle_code and(attr&0xf0)==0
   if on then visible=visible+1;if decorative then star=star+1 else nonstar=nonstar+1 end end
   if on and not decorative then if death_particle then death=death+1 else gameplay=gameplay+1 end end
   if on and not decorative and #nonstarrows<128 then nonstarrows[#nonstarrows+1]=string.format('[%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d]',frames,bucket,n,index,x,y,code,attr,mem:read_u8(0x942c),mem:read_u8(0x9000),mem:read_u8(0x9601),mem:read_u8(0x915e),mem:read_u8(0x9602))end
   if #rows<20 then rows[#rows+1]=string.format('[%d,%d,%d,%d,%d,%d,%d,%d,%d]',frames,bucket,n,index,x,y,sub:read_u8(a+1),on and 1 or 0,sub:read_u8(a+2))end
  end
 end
end
for _,v in ipairs({{0xf135,0x6400,0x6000},{0xf202,0x6500,0x6200}})do
 taps[#taps+1]=sub:install_read_tap(v[1],v[1],'survival-raster-'..v[1],function()local pc=subcpu.state.PC.value;if pc==v[1]or pc==v[1]+1 then run(v[2],v[3])end end)
end
emu.register_frame_done(function()
 assert(taps);frames=frames+1
 if frames%60==0 then local f=assert(io.open('raster-audit.json','w'));f:write(string.format('{"builds":%d,"tails":%d,"bounding_box_visible_tails":%d,"decorative_star_tails":%d,"nonstar_visible_tails":%d,"native_death_effect_tails":%d,"gameplay_visible_tails":%d,"native_death_seeds":%d,"samples":[',builds,tails,visible,star,nonstar,death,gameplay,death_seeds)..table.concat(rows,',')..'],"nonstar_samples":['..table.concat(nonstarrows,',')..']}');f:close()end
end)
dofile(assert(os.getenv('GYRUSS_SURVIVAL_GAMEPLAY')))
