@echo off
rem Brelm voices: double-click to carry on from where it stopped. Progress is saved after every clip.
rem Uses BRELM_PY if set, else .venv beside this file, else python on the PATH.
rem If the renderer crashes it is started again (up to 50 times); Ctrl+C or closing the window stops it.
cd /d "%~dp0"
if defined BRELM_PY (set PY=%BRELM_PY%) else if exist .venv\Scripts\python.exe (set PY=.venv\Scripts\python.exe) else (set PY=python)
if not "%~1"=="" goto once
set /a TRIES=0
:again
"%PY%" render_voices.py go
set RC=%ERRORLEVEL%
if "%RC%"=="0" goto done
if "%RC%"=="130" goto done
if "%RC%"=="-1073741510" goto done
set /a TRIES+=1
if %TRIES% GEQ 50 goto done
echo.
echo The renderer stopped unexpectedly (code %RC%). Starting again in 10 seconds; close this window to stop.
timeout /t 10 >nul
goto again
:once
"%PY%" render_voices.py %*
:done
echo.
"%PY%" render_voices.py status
pause
