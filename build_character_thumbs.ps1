$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$htmlPath = Join-Path $PSScriptRoot "The_Silent_Memories_Wiki_v3.html"
$html = Get-Content -LiteralPath $htmlPath -Raw
$names = [regex]::Matches($html, 'assets:\s*\["([^"]+)"\]') |
  ForEach-Object { $_.Groups[1].Value } |
  Sort-Object -Unique
$outputDir = Join-Path $PSScriptRoot "char-thumbs"
New-Item -Path $outputDir -ItemType Directory -Force | Out-Null
$generated = 0

foreach ($name in $names) {
  $sourcePath = Join-Path $PSScriptRoot $name
  if (-not (Test-Path -LiteralPath $sourcePath)) {
    Write-Warning "Missing source image: $name"
    continue
  }

  $outputPath = Join-Path $outputDir $name
  $source = $null
  $bitmap = $null
  $graphics = $null
  try {
    $source = [System.Drawing.Image]::FromFile($sourcePath)
    $scale = [Math]::Min(1.0, 600.0 / [Math]::Max($source.Width, $source.Height))
    $width = [Math]::Max(1, [int][Math]::Round($source.Width * $scale))
    $height = [Math]::Max(1, [int][Math]::Round($source.Height * $scale))

    if ($width -eq $source.Width -and $height -eq $source.Height) {
      $source.Dispose()
      $source = $null
      Copy-Item -LiteralPath $sourcePath -Destination $outputPath -Force
    } else {
      $bitmap = New-Object System.Drawing.Bitmap(
        $width, $height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
      )
      $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
      $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
      $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
      $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
      $graphics.DrawImage($source, 0, 0, $width, $height)
      if (Test-Path -LiteralPath $outputPath) {
        Remove-Item -LiteralPath $outputPath -Force
      }
      $bitmap.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    }
    $generated++
  } finally {
    if ($graphics) { $graphics.Dispose() }
    if ($bitmap) { $bitmap.Dispose() }
    if ($source) { $source.Dispose() }
  }
}

Write-Output "Generated $generated thumbnail files in char-thumbs."
