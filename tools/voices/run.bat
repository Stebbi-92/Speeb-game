@echo off
rem Brelm voices: double-click to carry on from where it stopped. Progress is saved after every clip.
rem Uses BRELM_PY if set, else .venv beside this file, else python on the PATH.
rem Built to run for days: after a crash it starts again in 10 seconds (5 minutes if crashes come thick),
rem and at once when it hands over to a fresh process or ends a hung run. Ctrl+C or closing the window stops it.
rem The control page (gui.bat) does the same and shows it all live; use one or the other, not both.
cd /d "%~dp0"
if defined BRELM_PY (set PY=%BRELM_PY%) else if exist .venv\Scripts\python.exe (set PY=.venv\Scripts\python.exe) else (set PY=python)
if not "%~1"=="" goto once
rem The model's own progress bars would bury the renderer's messages
set TQDM_DISABLE=1
set /a TRIES=0
set /a QUICK=0
:again
"%PY%" render_voices.py go
set RC=%ERRORLEVEL%
if "%RC%"=="0" goto done
if "%RC%"=="130" goto done
if "%RC%"=="-1073741510" goto done
set /a TRIES+=1
if "%RC%"=="75" goto again
if "%RC%"=="76" goto again
set /a QUICK+=1
echo.
if %QUICK% GEQ 5 (
  echo The renderer has stopped unexpectedly %QUICK% times ^(code %RC%^). Waiting 5 minutes, then starting again.
  set /a QUICK=0
  timeout /t 300 >nul
) else (
  echo The renderer stopped unexpectedly ^(code %RC%^). Starting again in 10 seconds; close this window to stop.
  timeout /t 10 >nul
)
goto again
:once
"%PY%" render_voices.py %*
:done
echo.
"%PY%" render_voices.py status
pause
