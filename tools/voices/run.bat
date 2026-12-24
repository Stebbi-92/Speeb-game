@echo off
rem Brelm voices: double-click to carry on from where it stopped. Progress is saved after every clip.
rem Uses BRELM_PY if set, else .venv beside this file, else python on the PATH.
cd /d "%~dp0"
if defined BRELM_PY (set PY=%BRELM_PY%) else if exist .venv\Scripts\python.exe (set PY=.venv\Scripts\python.exe) else (set PY=python)
"%PY%" render_voices.py %*
echo.
"%PY%" render_voices.py status
pause
