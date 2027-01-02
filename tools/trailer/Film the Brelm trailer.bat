@echo off
rem Films the Brelm trailer in the game and splices it with its voices and music (film.py says how).
rem Double-click it. Leave the PC alone while it films. The film goes to D:\BrelmTrailer\film\Brelm-trailer.mp4
rem A quick rough cut first: run it from a command window with --draft
cd /d "%~dp0"
if defined BRELM_PY (set PY=%BRELM_PY%) else if exist "..\voices\.venv\Scripts\python.exe" (set PY=..\voices\.venv\Scripts\python.exe) else (set PY=python)
"%PY%" film.py %*
echo.
pause
