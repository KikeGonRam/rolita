# Dibuja el icono de Rolita y lo guarda para Android y Windows.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot

function New-IconPng([int]$size) {
    $bitmap = [Drawing.Bitmap]::new($size, $size)
    $g = [Drawing.Graphics]::FromImage($bitmap)
    $g.SmoothingMode = 'AntiAlias'
    $g.ScaleTransform($size / 100.0, $size / 100.0)

    # Fondo con esquinas redondeadas.
    $path = [Drawing.Drawing2D.GraphicsPath]::new()
    $d = 44
    $path.AddArc(4, 4, $d, $d, 180, 90)
    $path.AddArc(96 - $d, 4, $d, $d, 270, 90)
    $path.AddArc(96 - $d, 96 - $d, $d, $d, 0, 90)
    $path.AddArc(4, 96 - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $fill = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(255, 30, 95, 217))
    $g.FillPath($fill, $path)

    # Barras de sonido.
    $pen = [Drawing.Pen]::new([Drawing.Color]::White, 7)
    $pen.StartCap = 'Round'
    $pen.EndCap = 'Round'
    $x = 26
    foreach ($height in 16, 38, 54, 30, 20) {
        $g.DrawLine($pen, $x, 50 - $height / 2, $x, 50 + $height / 2)
        $x += 12
    }
    $g.Dispose()
    $stream = [IO.MemoryStream]::new()
    $bitmap.Save($stream, [Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()
    return , $stream.ToArray()
}

$android = @{ mdpi = 48; hdpi = 72; xhdpi = 96; xxhdpi = 144; xxxhdpi = 192 }
foreach ($density in $android.Keys) {
    [IO.File]::WriteAllBytes(
        "$root\android\app\src\main\res\mipmap-$density\ic_launcher.png",
        (New-IconPng $android[$density]))
}

# Un .ico es una cabecera seguida de las imágenes PNG.
$sizes = 16, 32, 48, 64, 128, 256
$images = foreach ($s in $sizes) { , (New-IconPng $s) }
$out = [IO.MemoryStream]::new()
$writer = [IO.BinaryWriter]::new($out)
$writer.Write([uint16]0); $writer.Write([uint16]1); $writer.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $side = [byte]($sizes[$i] % 256)
    $writer.Write($side); $writer.Write($side); $writer.Write([byte]0); $writer.Write([byte]0)
    $writer.Write([uint16]1); $writer.Write([uint16]32)
    $writer.Write([uint32]$images[$i].Length); $writer.Write([uint32]$offset)
    $offset += $images[$i].Length
}
foreach ($image in $images) { $writer.Write([byte[]]$image) }
$writer.Flush()
[IO.File]::WriteAllBytes("$root\windows\runner\resources\app_icon.ico", $out.ToArray())
New-Item -ItemType Directory -Force "$root\docs" | Out-Null
[IO.File]::WriteAllBytes("$root\docs\icono.png", (New-IconPng 256))
'Iconos creados.'
