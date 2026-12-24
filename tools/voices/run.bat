@echo off
rem Brelm voices: double-click to carry on from where it stopped. Progress is saved after every clip.
cd /d "%~dp0"
if exist .venv\Scripts\python.exe (set PY=.venv\Scripts\python.exe) else (set PY=python)
%PY% render_voices.py %*
echo.
%PY% render_voices.py status
pause
