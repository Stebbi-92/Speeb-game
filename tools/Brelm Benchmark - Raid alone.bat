@echo off
rem The great raid with the host alone (no co-op guest on this PC): how much the guest costs, by comparison.
rem About 7 minutes; leave the PC alone while it runs.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode raid -NoGuest %*
echo.
pause
