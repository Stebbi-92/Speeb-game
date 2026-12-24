@echo off
rem Brelm voices: the control page. Double-click, and it opens in your browser. Keep this window open.
cd /d "%~dp0"
if defined BRELM_PY (set PY=%BRELM_PY%) else if exist .venv\Scripts\python.exe (set PY=.venv\Scripts\python.exe) else (set PY=python)
"%PY%" gui.py %*
pause
