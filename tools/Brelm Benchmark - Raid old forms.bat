@echo off
rem The great raid with the Ash Stalker in its old panther body, to set beside "Brelm Benchmark - Raid alone.bat".
rem About 8 minutes; leave the PC alone while it runs.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode raid-oldforms %*
echo.
pause
