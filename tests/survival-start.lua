-- Native input from preceding regular wave through the natural survival start.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local dev=dofile(assert(os.getenv('GYRUSS_DEV_CONTROLS')))({keyboard=false})
local f=0;local taps={};local errors={};local active_stage=nil;local requested=false
local seeded=nil;local first_attack=nil;local complete_art=false;local preceding=false
local function rb(a)return mem:read_u8(a)end
local function fail(s)errors[#errors+1]=s end
local function tap(a,fn)taps[#taps+1]=mem:install_read_tap(a,a,'survival-start-'..a,function()
 local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end
end)end
tap(0x08b3,function()active_stage=rb(0x9609);if requested and active_stage==5 then preceding=true end end)
tap(0x39f7,function()
 if rb(0x9669)==0 then return end
 if rb(0x9609)~=6 or rb(0x942c)~=7 or active_stage~=6 then fail('survival seeded before its active handler')end
 if not seeded then seeded=f end
end)
tap(0x513f,function()
 if not seeded or rb(0x9609)~=6 then return end
 if rb(0x960d)~=0 or rb(0x913e)~=0 then fail('seed frame also allocated a cohort/attacker')end
 for id=0,11 do
  local actor=0x90b0+id*16;local view=0x9860+id*4
  if rb(actor)~=255 or rb(view+1)==0 or rb(view+2)==0 then fail('incomplete first-frame center artwork')end
 end
 complete_art=true;m.video:snapshot()
end)
tap(0x32ee,function()
 if seeded and not first_attack and rb(0x9609)==6 and cpu.state.HL.value==0x9010 then first_attack=f end
end)
local function report()
 local latency=first_attack and seeded and first_attack-seeded or -1
 local passed=#errors==0 and preceding and complete_art and latency>=1 and latency<=4
 local out=assert(io.open('result.json','w'))
 out:write(string.format('{"passed":%s,"preceding_wave_observed":%s,"complete_initial_art":%s,"seed_frame":%d,"first_attack_frame":%d,"attack_latency_frames":%d,"errors":[',tostring(passed),tostring(preceding),tostring(complete_art),seeded or -1,first_attack or -1,latency))
 for i,s in ipairs(errors)do if i>1 then out:write(',')end;out:write(string.format('%q',s))end
 out:write(']}');out:close();m:exit()
end
m.ioport.ports[':DSW2'].fields['Lives'].user_value=0
m.ioport.ports[':DSW2'].fields['Difficulty'].user_value=0
emu.register_frame_done(function()
 assert(taps and dev.taps);f=f+1
 local sys=m.ioport.ports[':SYSTEM'].fields;local p=m.ioport.ports[':P1'].fields
 if f==600 then sys['Coin 1']:set_value(1)elseif f==606 then sys['Coin 1']:set_value(0)
 elseif f==640 then sys['1 Player Start']:set_value(1)elseif f==646 then sys['1 Player Start']:set_value(0)end
 p['P1 Left']:set_value(f%160<80 and 1 or 0);p['P1 Right']:set_value(f%160>=80 and 1 or 0)
 p['P1 Button 1']:set_value(f%6<3 and 1 or 0)
 if not requested and rb(0x9669)~=0 and rb(0x9000)==255 and rb(0x942c)==7 then requested=dev.request(6)end
 if #errors>0 or first_attack and f-first_attack>=60 or f>=24000 then report()end
end)
