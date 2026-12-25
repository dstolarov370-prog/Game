@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || goto :fail
set "VERSION=0.3.1"
set "NEW_SHA=b353375ac0e76aa48ffb3fbb3e05d3f56c183e2466f1d6e2c377f899778f80f2"
set "PATCH_SHA=c59f6f82ddd1fbe04c08cd670d6d1978726d90b91f3f3e61e45b326a658a855c"
set "DEST=Kromka98_%VERSION%"
set "BASE=Kromka98"
set "BASE_SHA=1b57322ceacc991021a27ae3b96602139f242545768f263763752e8f37083e40"
set "BASE_BYTES=235770412"
set "ZIP=Kromka98_Win64.zip"
set "UPDATE=Kromka98_Update.k98"
echo KROMKA 98   /   Windows x64   /   %VERSION%
echo.
if exist "%DEST%" goto :check
if not exist "%UPDATE%" goto :missing
call :verify "%UPDATE%" %PATCH_SHA% || goto :wrong
if exist "%BASE%\Kromka98.pck" goto :build
if exist "Kromka98.pck" goto :local
if exist "%ZIP%" goto :extract
for %%a in (001 002 003) do if not exist "%ZIP%.%%a" goto :missing
echo Joining original game data...
copy /b /-y "%ZIP%.001"+"%ZIP%.002"+"%ZIP%.003" "%ZIP%" >nul
if errorlevel 1 goto :fail
:extract
call :verify "%ZIP%" 07fa3ff5cda272fe7a1495568c33c932f39e2e3e6fdd47dd6d1646910a975fe8 || goto :wrong
if exist "%BASE%" goto :manual
if not exist "%SystemRoot%\System32\tar.exe" goto :manual
mkdir "%BASE%" || goto :fail
"%SystemRoot%\System32\tar.exe" -xf "%ZIP%" -C "%BASE%"
if errorlevel 1 goto :manual
goto :build
:local
set "BASE=."
:build
echo Checking the original files...
call :verify "%BASE%\Kromka98.exe" d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562 || goto :wrong
if not exist "%BASE%\Kromka98.pck" goto :missing
for %%g in ("%BASE%\Kromka98.pck") do if %%~zg GTR %BASE_BYTES% goto :upgrade
call :verify "%BASE%\Kromka98.pck" %BASE_SHA% || goto :wrong
echo Building %DEST%...
mkdir "%DEST%" || goto :fail
copy /b /-y "%UPDATE%"+"%BASE%\Kromka98.pck" "%DEST%\Kromka98.pck" >nul
if errorlevel 1 goto :fail
goto :finish
:upgrade
echo Checking the original data in your installed game...
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "$ErrorActionPreference = 'Stop'; $old = [IO.File]::OpenRead((Join-Path $env:BASE 'Kromka98.pck')); try { $offset = $old.Length - [long]$env:BASE_BYTES; $old.Position = $offset; if ((Get-FileHash -Algorithm SHA256 -InputStream $old).Hash -ne $env:BASE_SHA) { throw 'Game file damaged or unsupported' }; $old.Position = $offset; $null = New-Item -ItemType Directory -Path $env:DEST; $target = Join-Path $env:DEST 'Kromka98.pck'; [IO.File]::Copy($env:UPDATE,$target); $new = [IO.File]::Open($target,[IO.FileMode]::Append); try { $old.CopyTo($new) } finally { $new.Dispose() } } finally { $old.Dispose() }"
if errorlevel 1 goto :fail
:finish
copy /b /-y "%BASE%\Kromka98.exe" "%DEST%\Kromka98.exe" >nul
if errorlevel 1 goto :fail
if exist Kromka98_Licenses.zip copy /b Kromka98_Licenses.zip "%DEST%\" >nul
if exist START_RU.txt copy /b START_RU.txt "%DEST%\" >nul
:check
call :verify "%DEST%\Kromka98.pck" %NEW_SHA% || goto :wrong
call :verify "%DEST%\Kromka98.exe" d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562 || goto :wrong
echo Ready. Run %DEST%\Kromka98.exe
if /i "%~1"=="/quiet" exit /b 0
start "" explorer.exe "%CD%\%DEST%"
pause
exit /b 0
:verify
if not exist "%~1" exit /b 1
"%SystemRoot%\System32\certutil.exe" -hashfile "%~1" SHA256 | "%SystemRoot%\System32\findstr.exe" /i /c:"%~2" >nul
exit /b %errorlevel%
:manual
echo Extract %ZIP% into an empty Kromka98 folder, then run this file again.
goto :fail
:missing
echo Keep the .k98 update and all three original ZIP parts together with this file.
goto :fail
:wrong
echo SHA256 verification failed. Check the game files, the update and certutil.
echo If %DEST% is incomplete, move it away and try again.
:fail
echo Setup stopped. Extract the download to a writable folder with 2 GB free.
if /i not "%~1"=="/quiet" pause
exit /b 1
