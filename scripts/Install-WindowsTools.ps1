#Requires -Version 7.0
[CmdletBinding()]
param([string]$ToolsRoot = (Join-Path ([IO.Path]::GetTempPath()) ("graphite-build-tools-" + [guid]::NewGuid().ToString("N"))))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'This script requires a Windows x64 build host.' }
if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne [Runtime.InteropServices.Architecture]::X64) {
    throw 'Only Windows x64 is supported by this installer pipeline.'
}
if (Test-Path -LiteralPath $ToolsRoot) { throw "ToolsRoot already exists: $ToolsRoot (choose a new private directory)." }
New-Item -ItemType Directory -Path $ToolsRoot | Out-Null

function Get-VerifiedFile([string]$Url, [string]$Destination, [string]$Sha256) {
    Invoke-WebRequest -Uri $Url -OutFile $Destination -UseBasicParsing
    $actual = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
    if ($actual -ine $Sha256) { throw "SHA256 mismatch for $Destination. Expected $Sha256, got $actual." }
}
$bloodVersion = '0.0.30'
$bloodSha256 = 'cd2afe5aeeb4a63d72cf7800b27bb349a99b069ddbae7592852778dbf9fddbec'
$bloodRelease = "https://github.com/anomalyco/blood/releases/download/v$bloodVersion"
$bloodZip = Join-Path $ToolsRoot "blood-$bloodVersion-windows-x86_64.zip"
$checksums = Join-Path $ToolsRoot 'SHA256SUMS.txt'
$installScript = Join-Path $ToolsRoot 'install-blood.ps1'
Get-VerifiedFile "$bloodRelease/blood-$bloodVersion-windows-x86_64.zip" $bloodZip $bloodSha256
Get-VerifiedFile "$bloodRelease/SHA256SUMS.txt" $checksums '7746e7df2d132303e6f170b25d3f9be24db274abfa9dc05f87a4b2a19cd5f71f'
# Use the release's exact installer instead of downloading a mutable HEAD script or extracting the ZIP without proof mtimes.
Get-VerifiedFile 'https://raw.githubusercontent.com/anomalyco/blood/c28f09053cb2fdabfd3bd6ee6aa8222ad3614309/tools/install/install.ps1' $installScript '65312de2da87419dd4a60c38e50d41441c3e292e21a97235ced05e5b0eee9c50'
$bloodRoot = Join-Path $ToolsRoot 'blood'
& pwsh -NoProfile -File $installScript -Version $bloodVersion -ArchivePath $bloodZip -ChecksumsPath $checksums -ExpectedSha256 $bloodSha256 -InstallRoot $bloodRoot -NoPathUpdate
if ($LASTEXITCODE -ne 0) { throw "Blood installer failed: $LASTEXITCODE" }
$bloodBin = Join-Path $bloodRoot 'bin\blood.exe'
if (-not (Test-Path -LiteralPath $bloodBin -PathType Leaf)) { throw 'Pinned Blood binary not found.' }
$reported = (& $bloodBin --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $reported -notmatch '(?<![\d.])0\.0\.30(?![\d.])') {
    throw "Expected Blood $bloodVersion; tool reported $reported"
}
Write-Host $reported

# Inno Setup 6.7.4 stable release; checksum is recorded by the official immutable release API.
$innoSetup = Join-Path $ToolsRoot 'innosetup-6.7.4.exe'
Get-VerifiedFile 'https://github.com/jrsoftware/issrc/releases/download/is-6_7_4/innosetup-6.7.4.exe' $innoSetup 'a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c'
$innoRoot = Join-Path $ToolsRoot 'inno'
$innoArgs = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CURRENTUSER', "/DIR=`"$innoRoot`"")
$process = Start-Process -FilePath $innoSetup -ArgumentList $innoArgs -Wait -PassThru
if ($process.ExitCode -ne 0) { throw "Inno Setup installation failed: $($process.ExitCode)" }
$iscc = Join-Path $innoRoot 'ISCC.exe'
if (-not (Test-Path -LiteralPath $iscc -PathType Leaf)) { throw 'Pinned Inno compiler not found.' }
$isccHash = (Get-FileHash -LiteralPath $iscc -Algorithm SHA256).Hash
& (Join-Path $PSScriptRoot 'Assert-PinnedInnoSetup.ps1') -Iscc $iscc -SetupArchive $innoSetup -InstalledHash $isccHash

if ($env:GITHUB_ENV) {
    "BLOOD_BIN=$bloodBin" | Out-File -FilePath $env:GITHUB_ENV -Encoding utf8 -Append
    "INNO_ISCC=$iscc" | Out-File -FilePath $env:GITHUB_ENV -Encoding utf8 -Append
    "INNO_SETUP_ARCHIVE=$innoSetup" | Out-File -FilePath $env:GITHUB_ENV -Encoding utf8 -Append
    "INNO_ISCC_SHA256=$isccHash" | Out-File -FilePath $env:GITHUB_ENV -Encoding utf8 -Append
}
if ($env:GITHUB_PATH) { (Split-Path $bloodBin -Parent) | Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append }
Write-Host "Set BLOOD_BIN=$bloodBin"
Write-Host "Set INNO_ISCC=$iscc"

Write-Host "Set INNO_SETUP_ARCHIVE=$innoSetup"
Write-Host "Set INNO_ISCC_SHA256=$isccHash"
