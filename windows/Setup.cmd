@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\setup.ps1" %*
set "RESULT=%ERRORLEVEL%"
if "%~1"=="" pause
exit /b %RESULT%
