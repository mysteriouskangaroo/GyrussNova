@echo off
powershell.exe -NoProfile -File "%~dp0Start-Mame.ps1" %*
exit /b %errorlevel%
