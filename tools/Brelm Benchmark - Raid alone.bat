@echo off
rem The great raid, against its speed gate (60 fps average, 45 at the 1%% low). No co-op guest on this PC.
rem About 7 minutes; leave the PC alone while it runs.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode raid-alone %*
echo.
pause
