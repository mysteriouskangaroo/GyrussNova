-- Use the project menu's actual callbacks and MAME DIP storage. Verify the
-- source-built reset decoder, then check the rule printed after a real coin.
if _G.nova_dip_observer then return end
_G.nova_dip_observer=true
local m=manager.machine
local mem=m.devices[':maincpu'].spaces.program
local plugin=assert(package.loaded.novalives)
local mode=tonumber(os.getenv('NOVA_LIFE_MODE'))
local configure=os.getenv('NOVA_LIFE_CONFIGURE')=='1'
local labels={'No extra lives','Every 25K','Every 50K','Every 75K'}
local frames=0
local function selection()return plugin.menu_populate()[1][2]end
local function check(condition,msg)
 if not condition then
  print('DIP FAILED',msg)
  m:exit()
 end
end
local function read(a)return mem:read_u8(a)end
emu.register_frame_done(function()
 frames=frames+1
 if frames==65 and configure then
  check(selection()==labels[2] and read(0x9443)==1,'default 25K')
  plugin.menu_callback(1,'left')
  check(selection()==labels[1],'left')
  for i=1,mode do plugin.menu_callback(1,'right')end
  check(selection()==labels[mode+1],'select')
  plugin.menu_callback(3,'select')
 end
 if frames==550 then
  check(selection()==labels[mode+1],'persistence')
  check(read(0x9443)==mode,'reset decoder')
  check(read(0x9441)==3 and read(0x9442)==1 and read(0x9444)==4 and read(0x9446)==1,string.format('adjacent switches %d %d %d %d',read(0x9441),read(0x9442),read(0x9444),read(0x9446)))
  check(read(0xc100)&1==0,'demo music')
 end
 local coin=m.ioport.ports[':SYSTEM'].fields['Coin 1']
 if frames==650 then coin:set_value(1)elseif frames==656 then coin:set_value(0)end
 if frames==780 then
  local record=({0x1e32,0x47fe,0x0810,0x25db})[mode+1]
  for j=0,19 do
   check(read(0x8716-j*32)==read(record+3+j),'rule tile '..j)
  end
  m.video:snapshot()
  print('DIP OK',mode,selection())
  m:exit()
 end
end)
