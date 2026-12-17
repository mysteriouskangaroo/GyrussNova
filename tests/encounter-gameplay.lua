-- Explicit test-only READ substitution for table DATA. Packaged instructions,
-- object pools, clocks, collision and game state are unchanged.
local m=manager.machine;local cpu=m.devices[':maincpu'];local mem=cpu.spaces.program
local cfg=dofile(assert(os.getenv('GYRUSS_ENCOUNTER_LIVE_CONFIG')))
local taps={};local frames=0;local ast,beam=0,0;local errors={};local widths={}
local ast_ticks,beam_ticks=0,0;local last_ast,last_beam=nil,nil
local function fail(s)if #errors<16 then errors[#errors+1]=s end end
local function tap(a,name,fn)
 taps[#taps+1]=mem:install_read_tap(a,a,name,function()
  local pc=cpu.state.PC.value;if pc==a or pc==a+1 then fn()end
 end)
end
taps[#taps+1]=mem:install_read_tap(0x9f1a,0x9f9d,'live-encounter-test-data',function(a,d)return cfg.table[a-0x9f1a+1]end)
tap(0x1686,'live-hazard-native-clock',function()
 ast_ticks=ast_ticks+1;if mem:read_u8(0x9400)&1~=0 then beam_ticks=beam_ticks+1 end
end)
tap(0x0e43,'live-hazard-turn-reset',function()last_ast=nil;last_beam=nil end)
tap(0x5cfe,'live-asteroid-appearance',function()
 if mem:read_u16(cpu.state.SP.value)~=0x454f then return end
 ast=ast+1;local delay=mem:read_u8(0x906e);local board=mem:read_u8(0x9609)
 if delay<cfg.ast[1]or delay>cfg.ast[2]then fail('asteroid selected timer outside requested range')end
 if last_ast and last_ast.board==board and ast_ticks-last_ast.tick<last_ast.delay then fail('asteroid reappeared before selected interval')end
 last_ast={board=board,tick=ast_ticks,delay=delay}
end)
tap(0x48b6,'live-beam-placement-complete',function()
 beam=beam+1;local delay=mem:read_u8(0x92ce);local board=mem:read_u8(0x9609);local half=mem:read_u8(0x9e34)
 widths[half]=(widths[half]or 0)+1
 local center=mem:read_u8(0x932e)
 if half<16 or half>35 then fail('beam width outside configured range')end
 if mem:read_u8(mem:read_u16(0x9613)+3)~=(center+half)%256 or mem:read_u8(mem:read_u16(0x9617)+3)~=(center-half)%256 then fail('beam endpoint layout disagrees with width')end
 if delay<cfg.beam[1]or delay>cfg.beam[2]then fail('beam selected timer outside requested range')end
 if last_beam and last_beam.board==board and beam_ticks-last_beam.tick<last_beam.delay then fail('beam reappeared before selected interval')end
 last_beam={board=board,tick=beam_ticks,delay=delay}
end)
emu.register_frame_done(function()assert(taps);frames=frames+1 end)
emu.register_stop(function()
 local values={};for width,n in pairs(widths)do values[#values+1]=string.format('"%d":%d',width,n)end
 local f=assert(io.open('encounter-live.json','w'));f:write(string.format('{"passed":%s,"frames":%d,"asteroid_appearances":%d,"beam_appearances":%d,"width_samples":{%s},"errors":[',tostring(#errors==0 and ast>0 and beam>0),frames,ast,beam,table.concat(values,',')))
 for i,e in ipairs(errors)do if i>1 then f:write(',')end;f:write(string.format('%q',e))end
 f:write(']}');f:close()
end)
dofile(assert(os.getenv('GYRUSS_ENCOUNTER_LIVE_BASE')))
