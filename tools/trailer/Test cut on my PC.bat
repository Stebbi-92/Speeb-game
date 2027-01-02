@echo off
rem Films a test cut of the Brelm trailer on this PC. Keep this file anywhere and double-click it: it fetches all it
rem needs (the game's trailer branch, Python, Godot and ffmpeg) into D:\BrelmTrailer, films every shot and splices
rem them with the song and whatever voices are recorded. Put the song in D:\BrelmTrailer as Beneath_the_Iron_Sky.mp3.
rem   FULL as its first word films the real thing in 1920x1080; AGAIN after it films every shot anew.
setlocal
set ROOT=D:\BrelmTrailer
if not exist D:\ set ROOT=%USERPROFILE%\BrelmTrailer
set BRANCH=claude/project-thread-0awi7n
set DIR=speeb-game-claude-project-thread-0awi7n
set SONG=%ROOT%\Beneath_the_Iron_Sky.mp3
if not exist "%ROOT%" mkdir "%ROOT%"
cd /d "%ROOT%" || goto bad

if not exist "%SONG%" if exist "%USERPROFILE%\Downloads\Beneath_the_Iron_Sky.mp3" copy "%USERPROFILE%\Downloads\Beneath_the_Iron_Sky.mp3" "%SONG%" >nul
if not exist "%SONG%" echo The song is not in %ROOT% or Downloads: the cut will be made without it.

if not exist python\python.exe (
  echo Getting Python...
  curl.exe -fL -o python.zip https://www.python.org/ftp/python/3.12.8/python-3.12.8-embed-amd64.zip || goto bad
  mkdir python 2>nul
  tar.exe -xf python.zip -C python || goto bad
  del python.zip
)
rem The game is large (1.4 GB). With git only what changed is fetched the next time; without it, all of it if anything did.
set GAME=%ROOT%\trailer-game
where git >nul 2>nul
if errorlevel 1 goto zip
if exist "%GAME%\.git" goto pull
echo Getting the game's trailer branch, 1.4 GB, the first time only...
git clone --depth 1 --branch %BRANCH% https://github.com/Stebbi-92/speeb-game.git "%GAME%" || goto bad
goto film
:pull
echo Looking for changes to the trailer...
git -C "%GAME%" fetch --depth 1 origin %BRANCH% || goto bad
git -C "%GAME%" reset --hard FETCH_HEAD || goto bad
goto film

:zip
set GAME=%ROOT%\zip\%DIR%
curl.exe -fsSL -H "Accept: application/vnd.github.sha" -o new.txt https://api.github.com/repos/Stebbi-92/speeb-game/commits/%BRANCH% || goto bad
if exist have.txt fc new.txt have.txt >nul && goto film
echo Getting the game's trailer branch, 1.4 GB...
curl.exe -fL -o game.zip https://github.com/Stebbi-92/speeb-game/archive/refs/heads/%BRANCH%.zip || goto bad
mkdir zip 2>nul
echo Unpacking it...
tar.exe -xf game.zip -C zip || goto bad
del game.zip
copy /y new.txt have.txt >nul

:film
set HOW=--res 1280x720 --out "%ROOT%\test"
if /i "%1"=="FULL" set HOW=--res 1920x1080 --out "%ROOT%\film"
if /i "%2"=="AGAIN" set HOW=%HOW% --again
if /i "%1"=="AGAIN" set HOW=%HOW% --again
python\python.exe "%GAME%\tools\trailer\film.py" --root "%ROOT%" %HOW%
echo.
echo If it says "written" above, the film is the .mp4 file named there.
pause
exit /b

:bad
echo.
echo Something could not be fetched or unpacked. Nothing else was changed; double-click again to retry.
pause
