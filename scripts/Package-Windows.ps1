#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$InnoIscc = $env:INNO_ISCC,
    [string]$AppVersion = '0.1.0',
    [string]$RepoRoot = (Split-Path $PSScriptRoot -Parent)
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'Run this installer packaging script on Windows.' }
if ($AppVersion -notmatch '^\d+\.\d+\.\d+$') { throw 'AppVersion must be major.minor.patch.' }
if (-not $InnoIscc) { $InnoIscc = (Get-Command ISCC.exe -ErrorAction Stop).Source }
$InnoIscc = (Resolve-Path -LiteralPath $InnoIscc).Path
if ((Get-Item -LiteralPath $InnoIscc).VersionInfo.FileVersion -notmatch '^6\.7\.4(?:\.|$)') {
    throw 'Pinned Inno Setup 6.7.4 is required.'
}
$RepoRoot = (Resolve-Path -LiteralPath $RepoRoot).Path
$native = Join-Path $RepoRoot 'native'
$exe = Join-Path $RepoRoot 'build\windows\GraphiteCalc.exe'
$icon = Join-Path $native 'assets\Graphite-Calc.ico'
if ((Get-FileHash -LiteralPath $icon -Algorithm SHA256).Hash -ine '5bfa12a8ee84d42265c9742f30def37714999b12dfa75a1b89b6c076d2be4461') {
    throw 'Incorrect Layer G icon.'
}
# Packaging refuses an unverified executable even when called directly.
& (Join-Path $PSScriptRoot 'Test-NativeExecutable.ps1') -Executable $exe
$info = (Get-Item -LiteralPath $exe).VersionInfo
if ($info.ProductName -ne 'Graphite Calc' -or $info.ProductVersion -notmatch ('^' + [regex]::Escape($AppVersion) + '(?:\.0)?$')) {
    throw 'Executable metadata does not match release.'
}

$staging = Join-Path ([IO.Path]::GetTempPath()) ("graphite-stage-" + [guid]::NewGuid().ToString('N'))
$payload = Join-Path $staging 'payload'
$wizard = Join-Path $staging 'wizard'
New-Item -ItemType Directory -Path $payload,$wizard | Out-Null
try {
    Copy-Item -LiteralPath $exe -Destination (Join-Path $payload 'GraphiteCalc.exe')
    Copy-Item -LiteralPath $icon -Destination (Join-Path $payload 'Graphite-Calc.ico')
    # Optional runtime files are an explicit, reviewed allow-list, relative to native/.
    # No compiler cache, source tree, user data, or build log is copied wholesale.
    $manifest = Join-Path $native 'package-files.txt'
    if (Test-Path -LiteralPath $manifest -PathType Leaf) {
        foreach ($line in (Get-Content -LiteralPath $manifest)) {
            $relative = $line.Trim()
            if (!$relative -or $relative.StartsWith('#')) { continue }
            if ($relative -notmatch '^[a-zA-Z0-9/_ .()-]+$' -or [IO.Path]::IsPathRooted($relative) -or $relative.Split('/') -contains '..') { throw "Invalid package path: $relative" }
            $source = Join-Path $native $relative
            $item = Get-Item -LiteralPath $source
            if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Runtime file must be a regular file: $relative" }
            $dest = Join-Path $payload $relative
            if (Test-Path -LiteralPath $dest) { throw "Duplicate payload path: $relative" }
            New-Item -ItemType Directory -Force -Path (Split-Path $dest -Parent) | Out-Null
            Copy-Item -LiteralPath $source -Destination $dest
        }
    }
    foreach ($notice in @('THIRD_PARTY_NOTICES.md','NOTICE.md')) {
        $source = Join-Path $RepoRoot $notice
        if (Test-Path -LiteralPath $source -PathType Leaf) { Copy-Item -LiteralPath $source -Destination $payload }
    }

    # Generate high-resolution custom wizard art locally from the exact approved icon.
    Add-Type -AssemblyName System.Drawing
    $tile = [Drawing.Icon]::new($icon, 256, 256).ToBitmap()
    try {
        $small = [Drawing.Bitmap]::new(116,116)
        $hero = [Drawing.Bitmap]::new(328,628)
        try {
            $bg = [Drawing.Color]::FromArgb(16,17,18)
            $g = [Drawing.Graphics]::FromImage($small)
            try { $g.Clear($bg); $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($tile, 8,8,100,100) } finally { $g.Dispose() }
            $small.Save((Join-Path $wizard 'small.png'), [Drawing.Imaging.ImageFormat]::Png)
            $g = [Drawing.Graphics]::FromImage($hero)
            try {
                $g.Clear($bg)
                $g.InterpolationMode = 'HighQualityBicubic'
                $g.TextRenderingHint = 'AntiAlias'
                $g.DrawImage($tile,64,104,200,200)
                $titleFont = [Drawing.Font]::new('Segoe UI',30,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
                $textFont = [Drawing.Font]::new('Segoe UI',21,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
                $format = [Drawing.StringFormat]::new(); $format.Alignment = [Drawing.StringAlignment]::Center
                try {
                    $g.DrawString('GRAPHITE CALC',$titleFont,[Drawing.Brushes]::White,[Drawing.RectangleF]::new(12,326,304,48),$format)
                    $g.DrawString('PRECISION. OFFLINE.',$textFont,[Drawing.Brushes]::Silver,[Drawing.RectangleF]::new(12,391,304,40),$format)
                    $g.DrawString('WINDOWS x64',$textFont,[Drawing.Brushes]::Silver,[Drawing.RectangleF]::new(12,550,304,32),$format)
                } finally { $titleFont.Dispose(); $textFont.Dispose(); $format.Dispose() }
            } finally { $g.Dispose() }
            $hero.Save((Join-Path $wizard 'welcome.png'), [Drawing.Imaging.ImageFormat]::Png)
        } finally { $small.Dispose(); $hero.Dispose() }
    } finally { $tile.Dispose() }

    $dist = Join-Path $RepoRoot 'dist\windows'
    New-Item -ItemType Directory -Force -Path $dist | Out-Null
    $setup = Join-Path $dist "Graphite-Calc-$AppVersion-windows-x64-setup.exe"
    if (Test-Path -LiteralPath $setup) { Remove-Item -LiteralPath $setup -Force }
    $iss = Join-Path $RepoRoot 'installer\GraphiteCalc.iss'
    & $InnoIscc "/DAppVersion=$AppVersion" "/DPayloadDir=$payload" "/DOutputDir=$dist" "/DWizardDir=$wizard" $iss
    if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $setup -PathType Leaf)) { throw 'Inno Setup compilation failed.' }
    # Copy verified portable EXE only when it has no explicitly declared separate runtime files.
    $portable = Join-Path $dist "Graphite-Calc-$AppVersion-windows-x64.exe"
    if (Test-Path -LiteralPath $portable) { Remove-Item -LiteralPath $portable -Force }
    if (!(Test-Path -LiteralPath $manifest -PathType Leaf) -or !(Get-Content -LiteralPath $manifest | Where-Object { $_.Trim() -and -not $_.Trim().StartsWith('#') })) {
        Copy-Item -LiteralPath $exe -Destination $portable
    }
    $files = @($setup)
    if (Test-Path -LiteralPath $portable -PathType Leaf) { $files += $portable }
    $checksums = $files | ForEach-Object { '{0}  {1}' -f ((Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash.ToLowerInvariant()), (Split-Path $_ -Leaf) }
    $checksums | Set-Content -LiteralPath (Join-Path $dist 'SHA256SUMS.txt') -Encoding ascii
    Write-Host "Built unsigned installer: $setup"
} finally {
    # Unique directory created by this invocation only; never remove install destination or user data.
    Remove-Item -LiteralPath $staging -Recurse -Force
}
