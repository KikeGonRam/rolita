@echo off
rem Crea un acceso directo a Rolita en el escritorio.
set "ROLITA_DIR=%~dp0"
powershell -NoProfile -Command "$s = (New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop') + '\Rolita.lnk'); $s.TargetPath = $env:ROLITA_DIR + 'rolita.exe'; $s.WorkingDirectory = $env:ROLITA_DIR; $s.Save()"
if errorlevel 1 (echo No se pudo crear el acceso directo.) else (echo Listo: busca Rolita en tu escritorio.)
pause
