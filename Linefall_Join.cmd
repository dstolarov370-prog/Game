@echo off
setlocal
pushd "%~dp0" || exit /b 1
set "FILE=Linefall-Preview-Win64.zip"
if exist "Linefall" (
  echo The Linefall folder already exists. Use a new folder to avoid overwriting files.
  goto fail
)
if exist "%FILE%" goto verify
for %%I in (001 002 003 004 005 006 007) do (
  if not exist "%FILE%.%%I" (
    echo Missing part %%I. Extract all seven parts to the same folder first.
    goto fail
  )
)
echo Joining seven archive parts...
copy /b Linefall-Preview-Win64.zip.001+Linefall-Preview-Win64.zip.002+Linefall-Preview-Win64.zip.003+Linefall-Preview-Win64.zip.004+Linefall-Preview-Win64.zip.005+Linefall-Preview-Win64.zip.006+Linefall-Preview-Win64.zip.007 "%FILE%" >nul
if errorlevel 1 goto fail
:verify
echo Checking SHA-256 and extracting Linefall...
powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; if ((Get-FileHash -LiteralPath $env:FILE -Algorithm SHA256).Hash -ne '488f44785cea9adf199197f1d6da7df82ad32f4d1bac0a35542f008f4c5b9804') { throw 'The archive checksum does not match. Check all seven files.' }; Expand-Archive -LiteralPath $env:FILE -DestinationPath .; if ((Get-FileHash -LiteralPath 'Linefall\Linefall.exe').Hash -ne 'd8f14d1f3fe14b0555801eb66d9c9d10a711af49601d321fb6d372469f09fff2' -or (Get-FileHash -LiteralPath 'Linefall\LinefallPress.dll').Hash -ne 'd5295114e26da1bea965b48065273db16b328f15ae085cc7af71e110ac9bf5ca') { throw 'The game files are incomplete.' }"
if errorlevel 1 goto fail
echo Ready. Open Linefall.exe in the Linefall folder.
start "" explorer.exe "%CD%\Linefall"
popd
endlocal
exit /b 0
:fail
echo Check START_RU.txt. You can also extract part .001 with 7-Zip.
pause
popd
endlocal
exit /b 1
