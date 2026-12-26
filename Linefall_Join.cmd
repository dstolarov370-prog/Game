@echo off
setlocal
pushd "%~dp0" || exit /b 1
set "FILE=Linefall-Tikhie-Dorogi-Win64.zip"
if exist "Linefall" (
  echo The Linefall folder already exists. Use a new folder to avoid overwriting files.
  goto fail
)
if exist "%FILE%" goto verify
for %%I in (001 002 003 004 005 006) do (
  if not exist "%FILE%.%%I" (
    echo Missing part %%I. Extract all six parts to the same folder first.
    goto fail
  )
)
echo Joining six archive parts...
copy /b /y Linefall-Tikhie-Dorogi-Win64.zip.001+Linefall-Tikhie-Dorogi-Win64.zip.002+Linefall-Tikhie-Dorogi-Win64.zip.003+Linefall-Tikhie-Dorogi-Win64.zip.004+Linefall-Tikhie-Dorogi-Win64.zip.005+Linefall-Tikhie-Dorogi-Win64.zip.006 "%FILE%.partial" >nul
if errorlevel 1 goto cleanup
move /y "%FILE%.partial" "%FILE%" >nul
if errorlevel 1 goto fail
:verify
echo Checking SHA-256 and extracting Linefall...
powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; if ((Get-FileHash -LiteralPath $env:FILE -Algorithm SHA256).Hash -ne '4bd9851b8da0f645572f546208c197279bc1fed4be8b1a245acb29681d1be2ef') { throw 'The archive checksum does not match. Check all six files.' }; Expand-Archive -LiteralPath $env:FILE -DestinationPath .; if ((Get-FileHash -LiteralPath 'Linefall\Linefall.exe').Hash -ne 'f9e5d545863f6802b7d5e70a4a1dff04adc33bc9df8fe44fee177121b30e1e69' -or (Get-FileHash -LiteralPath 'Linefall\LinefallPress.dll').Hash -ne 'd5295114e26da1bea965b48065273db16b328f15ae085cc7af71e110ac9bf5ca') { throw 'The game files are incomplete.' }"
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
