@echo off
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0ia.ps1" %*
exit /b %errorlevel%
