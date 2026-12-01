# Descarga yt-dlp, ffmpeg y deno en windows_bin/ (fuera de git).
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$bin = Join-Path $root 'windows_bin'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid())
New-Item -ItemType Directory -Force $bin, $tmp | Out-Null
Invoke-WebRequest 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe' -OutFile "$bin\yt-dlp.exe"
Invoke-WebRequest 'https://github.com/denoland/deno/releases/latest/download/deno-x86_64-pc-windows-msvc.zip' -OutFile "$tmp\deno.zip"
Invoke-WebRequest 'https://github.com/yt-dlp/FFmpeg-Builds/releases/latest/download/ffmpeg-master-latest-win64-gpl.zip' -OutFile "$tmp\ffmpeg.zip"
Expand-Archive "$tmp\deno.zip" "$tmp\deno"
Expand-Archive "$tmp\ffmpeg.zip" "$tmp\ffmpeg"
Copy-Item "$tmp\deno\deno.exe" $bin -Force
Get-ChildItem "$tmp\ffmpeg" -Recurse -Include ffmpeg.exe, ffprobe.exe | Copy-Item -Destination $bin -Force
Remove-Item $tmp -Recurse -Force
Get-ChildItem $bin | Select-Object Name, Length
