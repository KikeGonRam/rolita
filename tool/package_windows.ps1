# Compila Rolita para Windows y crea dist/Rolita-windows.zip, listo para copiar.
param([string]$Flutter = 'flutter')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$bin = Join-Path $root 'windows_bin'
if (-not (Test-Path "$bin\yt-dlp.exe")) { throw 'Primero ejecuta tool\fetch_binaries.ps1' }

Push-Location $root
try {
    & $Flutter build windows --release
    if ($LASTEXITCODE -ne 0) { throw 'La compilación falló' }
} finally { Pop-Location }

$release = Join-Path $root 'build\windows\x64\runner\Release'
$stage = Join-Path $root 'dist\Rolita'
if (Test-Path $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
New-Item -ItemType Directory -Force "$stage\bin" | Out-Null
Get-ChildItem $release -Exclude bin | Copy-Item -Destination $stage -Recurse
Copy-Item "$bin\*" "$stage\bin"
# Bibliotecas de Visual C++ para equipos que no las tengan.
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
    Copy-Item "$env:SystemRoot\System32\$dll" $stage
}
Copy-Item "$PSScriptRoot\windows\Crear acceso directo.cmd" $stage
$zip = Join-Path $root 'dist\Rolita-windows.zip'
Compress-Archive -Path $stage -DestinationPath $zip -Force
'{0}  ({1:N0} MB)' -f $zip, ((Get-Item $zip).Length / 1MB)
