# Generates src/res/100.ico (Mem Redux application icon).
# Rounded teal tile with a bold "M".
# Hybrid ICO layout: 16/32/48 stored as 32-bit BMP (DIB) entries for maximum
# compatibility (NSIS installers, resource compilers, pre-Vista tooling),
# 256 stored as a PNG payload (smaller file, used by Vista+ shell).
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$outPath = Join-Path $root 'src/res/100.ico'

$dibSizes = 16, 32, 48
$pngSizes = 256

function New-IconBitmap([int]$size) {
    $bmp = New-Object System.Drawing.Bitmap $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear([System.Drawing.Color]::Transparent)

    $radius = [single]($size * 0.22)
    $d = [single]($radius * 2)
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc(0.0, 0.0, $d, $d, 180.0, 90.0)
    $path.AddArc($size - $d, 0.0, $d, $d, 270.0, 90.0)
    $path.AddArc($size - $d, $size - $d, $d, $d, 0.0, 90.0)
    $path.AddArc(0.0, $size - $d, $d, $d, 90.0, 90.0)
    $path.CloseFigure()

    $rect = New-Object System.Drawing.RectangleF 0, 0, $size, $size
    $c1 = [System.Drawing.ColorTranslator]::FromHtml('#0D9488')
    $c2 = [System.Drawing.ColorTranslator]::FromHtml('#115E59')
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, $c1, $c2, 45.0
    $g.FillPath($brush, $path)

    $font = New-Object System.Drawing.Font 'Segoe UI', ([single]($size * 0.50)), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
    $g.DrawString('M', $font, [System.Drawing.Brushes]::White, $rect, $sf)
    $g.Dispose()

    return $bmp
}

# Builds a 32-bit DIB icon entry: BITMAPINFOHEADER + bottom-up BGRA pixels + AND mask.
function Get-DibEntry([System.Drawing.Bitmap]$bmp) {
    $w = $bmp.Width
    $h = $bmp.Height
    $rect = New-Object System.Drawing.Rectangle 0, 0, $w, $h
    $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $stride = $data.Stride
    $pixels = New-Object byte[] ($stride * $h)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $pixels, 0, $pixels.Length)
    $bmp.UnlockBits($data)

    $maskStride = [int]([math]::Ceiling($w / 32.0)) * 4
    $imageSize = ($w * 4 * $h) + ($maskStride * $h)

    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter $ms

    # BITMAPINFOHEADER
    $bw.Write([UInt32]40)         # biSize
    $bw.Write([Int32]$w)          # biWidth
    $bw.Write([Int32]($h * 2))    # biHeight (XOR + AND)
    $bw.Write([UInt16]1)          # biPlanes
    $bw.Write([UInt16]32)         # biBitCount
    $bw.Write([UInt32]0)          # biCompression (BI_RGB)
    $bw.Write([UInt32]$imageSize) # biSizeImage
    $bw.Write([Int32]0)           # biXPelsPerMeter
    $bw.Write([Int32]0)           # biYPelsPerMeter
    $bw.Write([UInt32]0)          # biClrUsed
    $bw.Write([UInt32]0)          # biClrImportant

    # XOR bitmap, bottom-up
    for ($y = $h - 1; $y -ge 0; $y--) {
        $bw.Write($pixels, $y * $stride, $w * 4)
    }

    # AND mask (all zero - the alpha channel governs), padded rows, bottom-up
    $zeroRow = New-Object byte[] $maskStride
    for ($y = 0; $y -lt $h; $y++) {
        $bw.Write($zeroRow)
    }

    $bw.Flush()
    $bytes = $ms.ToArray()
    $bw.Dispose()
    $ms.Dispose()
    return , $bytes
}

$entries = @()

foreach ($size in $dibSizes) {
    $bmp = New-IconBitmap $size
    $entries += , @{ size = $size; bytes = (Get-DibEntry $bmp) }
    $bmp.Dispose()
}

foreach ($size in $pngSizes) {
    $bmp = New-IconBitmap $size
    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    $entries += , @{ size = $size; bytes = $ms.ToArray() }
    $ms.Dispose()
}

# Assemble the ICONDIR
$stream = New-Object System.IO.MemoryStream
$writer = New-Object System.IO.BinaryWriter $stream
$writer.Write([UInt16]0)            # reserved
$writer.Write([UInt16]1)            # type: icon
$writer.Write([UInt16]$entries.Count)

$offset = 6 + (16 * $entries.Count)
foreach ($entry in $entries) {
    $dim = if ($entry.size -ge 256) { 0 } else { $entry.size }
    $writer.Write([Byte]$dim)
    $writer.Write([Byte]$dim)
    $writer.Write([Byte]0)          # palette colors
    $writer.Write([Byte]0)          # reserved
    $writer.Write([UInt16]1)        # color planes
    $writer.Write([UInt16]32)       # bits per pixel
    $writer.Write([UInt32]$entry.bytes.Length)
    $writer.Write([UInt32]$offset)
    $offset += $entry.bytes.Length
}
foreach ($entry in $entries) {
    $writer.Write($entry.bytes)
}
$writer.Flush()

[System.IO.File]::WriteAllBytes($outPath, $stream.ToArray())
$writer.Dispose()
$stream.Dispose()

Write-Host "wrote $outPath ($($entries.Count) entries: $(($entries | ForEach-Object { $_.size }) -join ',') px)"
