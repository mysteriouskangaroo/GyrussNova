-- Exact source-built Konami parent package. No rule-address guesses or RAM injection.
local machine = manager.machine
local main = machine.devices[":maincpu"]
local sub = machine.devices[":sub"]
local mem = main.spaces["program"]
local submem = sub.spaces["program"]
local coin = machine.ioport.ports[":SYSTEM"].fields["Coin 1"]
local start = machine.ioport.ports[":SYSTEM"].fields["1 Player Start"]
local fire = machine.ioport.ports[":P1"].fields["P1 Button 1"]
local frames, samples, loaded, checks = 0, {}, {}, {}
local sprite_writes=0
local sprite_tap=submem:install_write_tap(0x4040,0x40ff,"gyruss-smoke-sprite-activity",function(address,data,mask)
    if frames>180 then sprite_writes=sprite_writes+1 end
end)
local mainpcs, subpcs = {}, {}
local function digest(space, first, count)
    local result=0
    for i=first,first+count-1 do result=(result*33+space:read_u8(i))%2147483647 end
    return result
end
local function count(items)
    local n=0
    for _ in pairs(items) do n=n+1 end
    return n
end
local chips={
    {"gyrussk.1",":maincpu",0,8192},{"gyrussk.2",":maincpu",8192,8192},
    {"gyrussk.3",":maincpu",16384,8192},{"gyrussk.9",":sub",57344,8192},
    {"gyrussk.4",":tiles",0,8192},{"gyrussk.6",":sprites",0,8192},
    {"gyrussk.5",":sprites",8192,8192},{"gyrussk.8",":sprites",16384,8192},
    {"gyrussk.7",":sprites",24576,8192},{"gyrussk.pr3",":proms",0,32},
    {"gyrussk.pr1",":proms",32,256},{"gyrussk.pr2",":proms",288,256}}
emu.register_frame_done(function()
    frames=frames+1
    if frames>180 then
        mainpcs[main.state["PC"].value]=true
        subpcs[sub.state["PC"].value]=true
    end
    if frames==600 then
        for _,chip in ipairs(chips) do
            local region=machine.memory.regions[chip[2]]
            local result=0
            for i=chip[3],chip[3]+chip[4]-1 do result=(result*33+region:read_u8(i))%2147483647 end
            loaded[chip[1]]=result
        end
        samples.attract_main_pc=main.state["PC"].value
        samples.attract_sub_pc=sub.state["PC"].value
        samples.attract_ram=digest(mem,0x9000,0x1000)
        samples.attract_video=digest(mem,0x8000,0x800)
        samples.attract_shared=digest(mem,0xa000,0x800)
        machine.video:snapshot()
    end
    if frames==640 then coin:set_value(1) end
    if frames==642 then checks.coin_port_asserted=(mem:read_u8(0xc080)&1)==0 end
    if frames==646 then coin:set_value(0) end
    if frames==680 then start:set_value(1) end
    if frames==682 then checks.start_port_asserted=(mem:read_u8(0xc080)&8)==0 end
    if frames==686 then start:set_value(0) end
    if frames==760 then fire:set_value(1) end
    if frames==762 then checks.fire_port_asserted=(mem:read_u8(0xc0a0)&16)==0 end
    if frames==790 then fire:set_value(0) end
    if frames==1100 then
        samples.final_main_pc=main.state["PC"].value
        samples.final_sub_pc=sub.state["PC"].value
        samples.final_ram=digest(mem,0x9000,0x1000)
        samples.final_video=digest(mem,0x8000,0x800)
        samples.final_shared=digest(mem,0xa000,0x800)
        samples.main_unique_pcs=count(mainpcs)
        samples.sub_unique_pcs=count(subpcs)
        checks.main_cpu_running=samples.main_unique_pcs>2
        samples.sprite_ram_writes=sprite_writes
        sprite_tap:remove() -- Keep the tap handle captured/alive until sampling.
        checks.sprite_cpu_running=sprite_writes>100
        checks.main_pc_in_rom=samples.final_main_pc<0x6000
        checks.sub_pc_in_rom=samples.final_sub_pc>=0xe000
        checks.ram_changed=samples.attract_ram~=samples.final_ram
        checks.video_changed=samples.attract_video~=samples.final_video
        checks.shared_changed=samples.attract_shared~=samples.final_shared
        checks.inputs_released=(mem:read_u8(0xc080)&9)==9 and (mem:read_u8(0xc0a0)&16)==16
        checks.shared_ram_alias=mem:read_u8(0xa700)==submem:read_u8(0x6700)
        machine.video:snapshot()
        local passed=true
        for _,value in pairs(checks) do if not value then passed=false end end
        local file=assert(io.open("smoke-result.json","w"))
        file:write('{"passed":'..tostring(passed)..',"frames":'..frames)
        for _,group in ipairs({{"checks",checks},{"samples",samples},{"loaded_chips",loaded}}) do
            file:write(',"'..group[1]..'":{')
            local separator=""
            for key,value in pairs(group[2]) do file:write(separator..'"'..key..'":'..tostring(value)); separator="," end
            file:write('}')
        end
        file:write('}\n');file:close()
        machine:exit()
    end
end,"frame")
