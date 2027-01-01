@echo off
rem Will Brelm fit a 4 GB graphics card: the towns walk and the great raid, with the video memory the game holds
rem (its pictures and its shapes apart) against 3.5 GB, and the frame times against 60 fps average and 45 at the 1% low.
rem About 20 minutes; leave the PC alone while it runs. The report opens in out\report-<time>.md.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode card %*
echo.
pause
