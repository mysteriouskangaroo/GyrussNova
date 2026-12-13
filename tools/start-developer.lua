local settings=dofile("developer-settings.lua")
local install=dofile(settings.controls)
_G.gyruss_developer=install({start_stage=settings.stage})
manager.machine:popmessage("Gyruss Nova DEV: F1 next board | Shift+F1 select board")
