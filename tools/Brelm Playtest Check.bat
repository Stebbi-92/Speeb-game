@echo off
rem The playtest check: what has to be looked at or timed on a PC with a graphics card, in one go, about 10 minutes.
rem Pictures of one world (brain-shot falls, blood, tar and bile, the fallen star and a nest, Saint Hesks wall and
rem gates, the barred gates knock prompt), the shooting range, then the co-op great raid against its speed gate
rem (60 fps average, 45 at the 1%% low). It ends with one zip to drop into the project thread.
rem Leave the PC alone while it runs, and close anything else that uses the graphics card first.
rem Add -NoRaid for the pictures alone (about 3 minutes).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode check %*
echo.
pause
