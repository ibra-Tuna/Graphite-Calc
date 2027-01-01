#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Iscc,
    [string]$SetupArchive = $env:INNO_SETUP_ARCHIVE,
    [string]$InstalledHash = $env:INNO_ISCC_SHA256
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Inno compiler verification requires Windows.' }
$Iscc = (Resolve-Path -LiteralPath $Iscc).Path
if (!$SetupArchive) {
    # Default layout produced by Install-WindowsTools.ps1: tools/inno/ISCC.exe and tools/innosetup-6.7.4.exe.
    $SetupArchive = Join-Path (Split-Path (Split-Path $Iscc -Parent) -Parent) 'innosetup-6.7.4.exe'
}
$SetupArchive = (Resolve-Path -LiteralPath $SetupArchive).Path
$archiveHash = (Get-FileHash -LiteralPath $SetupArchive -Algorithm SHA256).Hash
if ($archiveHash -ine 'a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c') {
    throw "Inno installer source hash mismatch: $SetupArchive ($archiveHash)"
}
$compilerHash = (Get-FileHash -LiteralPath $Iscc -Algorithm SHA256).Hash
if ($InstalledHash -and $compilerHash -ine $InstalledHash) {
    throw "Installed compiler changed since verified setup: expected $InstalledHash; got $compilerHash"
}
$version = (Get-Item -LiteralPath $Iscc).VersionInfo
Write-Host "ISCC path: $Iscc"
Write-Host "ISCC SHA256: $compilerHash"
Write-Host "ISCC metadata: FileVersion='$($version.FileVersion)' ProductVersion='$($version.ProductVersion)' ProductName='$($version.ProductName)' Description='$($version.FileDescription)'"
# Official upstream ISCC.versionandicon.res at is-6_7_4 contains 0.0.0.0 placeholders.
# ProductVersion/FileVersion cannot alone prove the version. ISCC /? only prints major version.
# Compile a minimal no-output script, requiring the actual loaded compiler engine's exact version.
$probe = Join-Path ([IO.Path]::GetTempPath()) ("graphite-inno-probe-" + [guid]::NewGuid().ToString('N') + '.iss')
try {
    @'
[Setup]
AppName=Graphite compiler version probe
AppVersion=0.0.0
DefaultDirName={localappdata}\GraphiteCompilerProbe
PrivilegesRequired=lowest
Uninstallable=no
Output=no
'@ | Set-Content -LiteralPath $probe -Encoding ascii
    $lines = & $Iscc '/O-' $probe 2>&1
    $result = $LASTEXITCODE
    $banner = $lines | Out-String
    Write-Host $banner
    if ($result -ne 0) { throw "Pinned Inno engine probe returned exit code $result" }
    # Require 6.7.4 exactly, allowing standard platform notation, not another patch/minor.
    if ($banner -notmatch '(?im)^\s*Compiler engine version:\s+Inno Setup(?:\s+6)?\s+6\.7\.4(?:\s+\([^\r\n)]+\))?\s*$') {
        throw "Expected actual Inno Setup 6.7.4 engine banner; probe did not report it. See metadata and probe output above."
    }
    Write-Host 'PASS pinned release installer SHA-256 and actual compiler engine version 6.7.4.'
} finally {
    Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
}
