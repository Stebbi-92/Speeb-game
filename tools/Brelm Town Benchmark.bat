@echo off
rem The town buildings bench: the towns walk (Cinderwick's and Saint Hesk's houses, inside and out, up the
rem stairs, then Hesk's terraces) twice, with the new town buildings and then the old, so the report compares them.
rem Double-click it in the game folder's tools folder. About 12 minutes; leave the PC alone while it runs, and stop the
rem voice renderer first (it shares the graphics card).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode townab %*
echo.
pause
