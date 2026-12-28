@echo off
rem The townsfolk bench: the towns walk (Cinderwick's and Saint Hesk's streets and houses) twice, with the
rem townsfolk's sculpted bodies (the pilot) and then with their figures, so the report compares them.
rem Double-click it in the game folder's tools folder. About 12 minutes; leave the PC alone while it runs, and stop the
rem voice renderer first (it shares the graphics card).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bench.ps1" -Mode folkab %*
echo.
pause
