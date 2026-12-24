@echo off
rem The overhaul's frame-time and memory bench: Saint Hesk's at noon, the town buildings inside and out, a night storm, a co-op raid.
rem Double-click it in the game folder's tools folder. About 30 minutes; leave the PC alone while it runs.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode suite %*
echo.
pause
