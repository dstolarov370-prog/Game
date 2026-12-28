@echo off
setlocal
pushd "%~dp0" || exit /b 1
set "FILE=Linefall-Roads-1.1.0.3-Win64.zip"
if exist "Linefall" (
  echo The Linefall folder already exists. Use a new folder to avoid overwriting files.
  goto fail
)
if exist "%FILE%" goto verify
for %%I in (001 002 003 004 005 006 007 008 009 010) do (
  if not exist "%FILE%.%%I" (
    echo Missing part %%I. Extract all ten parts to the same folder first.
    goto fail
  )
)
echo Joining ten archive parts...
copy /b /y Linefall-Roads-1.1.0.3-Win64.zip.001+Linefall-Roads-1.1.0.3-Win64.zip.002+Linefall-Roads-1.1.0.3-Win64.zip.003+Linefall-Roads-1.1.0.3-Win64.zip.004+Linefall-Roads-1.1.0.3-Win64.zip.005+Linefall-Roads-1.1.0.3-Win64.zip.006+Linefall-Roads-1.1.0.3-Win64.zip.007+Linefall-Roads-1.1.0.3-Win64.zip.008+Linefall-Roads-1.1.0.3-Win64.zip.009+Linefall-Roads-1.1.0.3-Win64.zip.010 "%FILE%.partial" >nul
if errorlevel 1 goto cleanup
move /y "%FILE%.partial" "%FILE%" >nul
if errorlevel 1 goto fail
:verify
echo Checking SHA-256 and extracting Linefall...
powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; if ((Get-FileHash -LiteralPath $env:FILE -Algorithm SHA256).Hash -ne 'bb9bf6830da1d03f6421e74c65715bcb6c9c3bbf9ce8f0712993212f49aa002d') { throw 'The archive checksum does not match. Remove the combined ZIP and check all ten parts.' }; Expand-Archive -LiteralPath $env:FILE -DestinationPath .; if ((Get-FileHash -LiteralPath 'Linefall\Linefall.exe').Hash -ne '4e9a3fa04fb8de228273d971c5ea14d46f3a9574e86e48275862ebd75af1480d' -or (Get-FileHash -LiteralPath 'Linefall\LinefallPress.dll').Hash -ne 'd5295114e26da1bea965b48065273db16b328f15ae085cc7af71e110ac9bf5ca') { throw 'The game files are incomplete.' }"
if errorlevel 1 goto fail
echo Ready. Open Linefall.exe in the Linefall folder.
start "" explorer.exe "%CD%\Linefall"
popd
endlocal
exit /b 0
:cleanup
if exist "%FILE%.partial" del /q "%FILE%.partial"
:fail
echo Check START_RU.txt. You can also extract part .001 with 7-Zip.
pause
popd
endlocal
exit /b 1
