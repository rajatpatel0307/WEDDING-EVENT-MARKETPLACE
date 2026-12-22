param(
    [string]$SourcePath = (Join-Path $PSScriptRoot '../assets/branding/app-icon.png')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$appRoot = Split-Path -Parent $PSScriptRoot
$source = [System.Drawing.Bitmap]::new((Resolve-Path -LiteralPath $SourcePath).Path)

function Write-Icon([string]$Path, [int]$Size, [double]$ArtworkScale = 1) {
    $bitmap = [System.Drawing.Bitmap]::new($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $attributes = [System.Drawing.Imaging.ImageAttributes]::new()
    try {
        $graphics.Clear([System.Drawing.ColorTranslator]::FromHtml('#FCACBE'))
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $attributes.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
        $edge = [int][Math]::Round($Size * $ArtworkScale)
        $offset = [int][Math]::Floor(($Size - $edge) / 2)
        $target = [System.Drawing.Rectangle]::new($offset, $offset, $edge, $edge)
        $graphics.DrawImage($source, $target, 0, 0, $source.Width, $source.Height, [System.Drawing.GraphicsUnit]::Pixel, $attributes)
        [System.IO.Directory]::CreateDirectory((Split-Path -Parent $Path)) | Out-Null
        $bitmap.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $attributes.Dispose()
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}

try {
    if ($source.Width -ne $source.Height) { throw 'The app icon source must be square.' }
    $densities = @(
        @{ Name = 'mdpi'; Legacy = 48; Adaptive = 108 },
        @{ Name = 'hdpi'; Legacy = 72; Adaptive = 162 },
        @{ Name = 'xhdpi'; Legacy = 96; Adaptive = 216 },
        @{ Name = 'xxhdpi'; Legacy = 144; Adaptive = 324 },
        @{ Name = 'xxxhdpi'; Legacy = 192; Adaptive = 432 }
    )
    foreach ($density in $densities) {
        $resPath = Join-Path $appRoot "android/app/src/main/res/mipmap-$($density.Name)"
        Write-Icon (Join-Path $resPath 'ic_launcher.png') $density.Legacy
        # Keep the complete mandap inside the safe circle used by adaptive icon masks.
        Write-Icon (Join-Path $resPath 'ic_launcher_foreground.png') $density.Adaptive 0.58
    }

    $iosPath = Join-Path $appRoot 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    $catalog = Get-Content -LiteralPath (Join-Path $iosPath 'Contents.json') -Raw | ConvertFrom-Json
    foreach ($entry in ($catalog.images | Sort-Object filename -Unique)) {
        $points = [double]::Parse(($entry.size -split 'x')[0], [System.Globalization.CultureInfo]::InvariantCulture)
        $scale = [int]($entry.scale -replace 'x$', '')
        Write-Icon (Join-Path $iosPath $entry.filename) ([int]($points * $scale))
    }
    Write-Output 'Generated Android launcher icons (legacy and adaptive) and all iOS app icons.'
} finally {
    $source.Dispose()
}
