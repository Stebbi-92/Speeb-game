@echo off
rem Only the co-op great raid of the bench: this window hosts, a second copy on this PC joins as the guest.
rem About 8 minutes; leave the PC alone while it runs. Add -NoGuest to run the host alone.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode raid %*
echo.
pause
