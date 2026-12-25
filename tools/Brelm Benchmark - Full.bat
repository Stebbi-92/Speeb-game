@echo off
rem Every bench the overhaul's roadmap needs, one after another, and one report at the end: the towns with the
rem new buildings and the old, Saint Hesk's at noon, the night storm, the raid alone, with the old forms and in
rem co-op, the foe and gun stutters, and a ten-minute memory soak. About 75 minutes; leave the PC alone while it
rem runs, and close anything else that uses the graphics card first (a voice renderer, a browser with video).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode full %*
echo.
pause
