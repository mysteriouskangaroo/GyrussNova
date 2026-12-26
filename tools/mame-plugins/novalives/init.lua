-- The parent driver exposes SW2:4 and one grouped SW3:2..8 "Unused" field.
-- Store both using MAME's normal DIP configuration. Nova reads only SW3:2.
local exports = {name='novalives',version='1.0.0',description='Gyruss Nova extra lives'}
local labels={'No extra lives','Every 25K','Every 50K','Every 75K'}

local function fields()
    local ports=manager.machine.ioport.ports
    return ports[':DSW2'].fields['Bonus Life'],ports[':DSW3'].fields['Unused']
end

local function selection()
    local bonus,unused=fields()
    return ((unused.user_value & 2) >> 1) | (bonus.user_value==0 and 2 or 0)
end

function exports.menu_populate()
    return {
        {'Extra lives',labels[selection()+1],'lr'},
        {'---','',''},
        {'Reset to apply (ends game)','',''}
    }
end

function exports.menu_callback(index,event)
    if index==1 and (event=='left' or event=='right' or event=='select') then
        local mode=(selection()+(event=='left' and -1 or 1))%4
        local bonus,unused=fields()
        bonus.user_value=(mode & 2)==0 and 8 or 0
        unused.user_value=(mode & 1)==0 and 0 or 254
        return true
    elseif index==3 and event=='select' then
        manager.machine:soft_reset()
        return true
    end
    return false
end

function exports.startplugin()
    emu.register_menu(exports.menu_callback,exports.menu_populate,'Gyruss Nova')
end

return exports
