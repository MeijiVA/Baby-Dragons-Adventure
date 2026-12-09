@echo off
setlocal
set "GENERATOR=%~dp0WorldArtGenerator.cs"
set "PROJECT_ROOT=%~dp0.."
powershell.exe -NoProfile -Command "Add-Type -AssemblyName System.Drawing; Add-Type -Path '%GENERATOR%' -ReferencedAssemblies 'System.Drawing.dll'; [BabyDragonAreaArt.WorldArtGenerator]::Generate((Resolve-Path '%PROJECT_ROOT%').Path)"
exit /b %ERRORLEVEL%
