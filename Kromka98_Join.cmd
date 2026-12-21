@echo off
setlocal
cd /d "%~dp0" || goto :bad
set "ZIP=Kromka98_Win64.zip"
set "SHA=07fa3ff5cda272fe7a1495568c33c932f39e2e3e6fdd47dd6d1646910a975fe8"
echo KROMKA 98   /   Windows x64
echo.
if exist "%ZIP%" goto :test
for %%a in (001 002 003) do if not exist "%ZIP%.%%a" goto :missing
echo Joining the three parts...
copy /b /-y "%ZIP%.001"+"%ZIP%.002"+"%ZIP%.003" "%ZIP%" >nul
if errorlevel 1 goto :bad
:test
echo Checking ZIP integrity...
for %%a in ("%ZIP%") do if not "%%~za"=="214834554" goto :wrong
if exist "%SystemRoot%\System32\certutil.exe" (
  "%SystemRoot%\System32\certutil.exe" -hashfile "%ZIP%" SHA256 | findstr /i /c:"%SHA%" >nul
  if errorlevel 1 goto :wrong
)
if exist "Kromka98" goto :ready
if not exist "%SystemRoot%\System32\tar.exe" goto :manual
mkdir "Kromka98" || goto :manual
echo Extracting the game...
"%SystemRoot%\System32\tar.exe" -xf "%ZIP%" -C "Kromka98"
if errorlevel 1 goto :manual
:ready
if not exist "Kromka98\Kromka98.exe" goto :manual
if not exist "Kromka98\Kromka98.pck" goto :manual
echo Done. Open the Kromka98 folder and run Kromka98.exe.
start "" explorer.exe "%CD%\Kromka98"
goto :end
:manual
echo ZIP ready. Extract the entire Kromka98_Win64.zip and open Kromka98.exe.
goto :end
:missing
echo Missing part. Put .001, .002 and .003 together with this file.
goto :fail
:wrong
echo The ZIP is incomplete or has the wrong checksum. Check your downloads.
echo If a different Kromka98_Win64.zip is already here, move it to a separate folder.
goto :fail
:bad
echo Cannot create the ZIP. Please extract the downloaded folder first.
:fail
pause
exit /b 1
:end
pause
exit /b 0
