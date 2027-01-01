#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$BloodBin = $env:BLOOD_BIN,
    [string]$Target = 'graphite_calc.main',
    [string]$AppVersion = '0.1.0',
    [string]$RepoRoot = (Split-Path $PSScriptRoot -Parent)
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'Run on Windows x64 with the pinned Blood compiler, LLVM 16+, lld-link, MSVC C++ Build Tools and Windows SDK.' }
if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne [Runtime.InteropServices.Architecture]::X64) { throw 'Windows x64 required.' }
if ($AppVersion -notmatch '^\d+\.\d+\.\d+$') { throw 'AppVersion must be a numeric major.minor.patch version.' }
foreach ($part in $AppVersion.Split('.')) { if ([int]$part -gt 65535) { throw 'Version component exceeds 65535.' } }
if (-not $BloodBin) { $BloodBin = (Get-Command blood -ErrorAction Stop).Source }
$BloodBin = (Resolve-Path -LiteralPath $BloodBin).Path
$reported = (& $BloodBin --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $reported -notmatch '(?<![\d.])0\.0\.30(?![\d.])') { throw "Blood 0.0.30 is required; found $reported" }

# The Windows linker expects the x64 MSVC library/SDK environment, not a 32-bit developer prompt.
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (!(Test-Path -LiteralPath $vswhere -PathType Leaf)) { throw 'Visual Studio Build Tools with Desktop development with C++ are required.' }
$vs = (& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath | Select-Object -First 1)
if (-not $vs) { throw 'MSVC C++ x64 tools not installed.' }
$vsDevCmd = Join-Path $vs 'Common7\Tools\VsDevCmd.bat'
$envLines = & cmd.exe /d /c ('call "{0}" -no_logo -arch=x64 -host_arch=x64 && set' -f $vsDevCmd)
if ($LASTEXITCODE -ne 0) { throw 'Unable to initialize the x64 MSVC developer environment.' }
foreach ($line in $envLines) {
    if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process') }
}
$llvmBin = Join-Path $env:ProgramFiles 'LLVM\bin'
if (Test-Path -LiteralPath (Join-Path $llvmBin 'clang.exe')) { $env:PATH = "$llvmBin;$env:PATH" }
$clang = (Get-Command clang.exe -ErrorAction Stop).Source
$lld = (Get-Command lld-link.exe -ErrorAction Stop).Source
$clangVersion = (& $clang --version | Out-String)
if ($LASTEXITCODE -ne 0 -or $clangVersion -notmatch 'clang version (\d+)') { throw 'Cannot identify installed clang.' }
if ([int]$Matches[1] -lt 16) { throw 'Clang 16 or later required.' }
Write-Host $clangVersion
& $lld --version
if ($LASTEXITCODE -ne 0) { throw 'lld-link is unavailable.' }
$env:BLOOD_CC = $clang
$env:BLOOD_CPU = 'x86-64'
$env:BLOOD_TOOLCHAIN_AUTO = '0'

$RepoRoot = (Resolve-Path -LiteralPath $RepoRoot).Path
$native = Join-Path $RepoRoot 'native'
if (!(Test-Path -LiteralPath (Join-Path $native 'package.blood') -PathType Leaf)) { throw 'Native Blood package not present.' }
# Exact Layer G icon preserved in repository assets; package-relative path for Blood.
$iconHash = '5bfa12a8ee84d42265c9742f30def37714999b12dfa75a1b89b6c076d2be4461'
$approvedIcon = Join-Path $RepoRoot 'assets\Graphite-Calc.ico'
$icon = Join-Path $native 'assets\Graphite-Calc.ico'
if (Test-Path -LiteralPath $approvedIcon -PathType Leaf) {
    New-Item -ItemType Directory -Force -Path (Split-Path $icon -Parent) | Out-Null
    Copy-Item -LiteralPath $approvedIcon -Destination $icon -Force
} elseif (!(Test-Path -LiteralPath $icon -PathType Leaf)) {
    throw 'Missing approved Layer G icon.'
}
if ((Get-FileHash -LiteralPath $icon -Algorithm SHA256).Hash -ine $iconHash) { throw 'Layer G icon does not match approved asset.' }
$output = Join-Path $RepoRoot 'build\windows'
New-Item -ItemType Directory -Force -Path $output | Out-Null
$exe = Join-Path $output 'GraphiteCalc.exe'
if (Test-Path -LiteralPath $exe) { Remove-Item -LiteralPath $exe -Force }
Push-Location $native
try {
    $lock = Join-Path $native 'package.lock'
    if (!(Test-Path -LiteralPath $lock -PathType Leaf)) {
        throw 'Commit the reviewed package.lock generated with Blood 0.0.30 before CI.'
    }
    # The current third-party notice review covers only dependencies from this Blood release.
    # If a dependency is moved or added from an external source, update the review and notices first.
    $lockText = Get-Content -LiteralPath $lock -Raw
    $urls = [regex]::Matches($lockText, '(?m)^\s*url:\s*"([^"]+)"')
    $commits = [regex]::Matches($lockText, '(?m)^\s*commit:\s*"([^"]+)"')
    if (!$urls.Count -or $urls.Count -ne $commits.Count) { throw 'Unexpected dependency lock structure: review license obligations.' }
    foreach ($entry in $urls) {
        if ($entry.Groups[1].Value -cne 'https://github.com/anomalyco/blood.git') { throw 'External dependency requires a third-party notices review.' }
    }
    foreach ($entry in $commits) {
        if ($entry.Groups[1].Value -cne 'c28f09053cb2fdabfd3bd6ee6aa8222ad3614309') { throw 'Dependency commit changed; review notices and update the lock gate.' }
    }
    $lockHash = (Get-FileHash -LiteralPath $lock -Algorithm SHA256).Hash
    & $BloodBin pkg fetch
    if ($LASTEXITCODE -ne 0) { throw 'Pinned dependency fetch failed.' }
    if ((Get-FileHash -LiteralPath $lock -Algorithm SHA256).Hash -ne $lockHash) {
        throw 'Dependency fetch changed package.lock; review and commit it first.'
    }
    & $BloodBin --frozen check
    if ($LASTEXITCODE -ne 0) { throw 'Blood check failed.' }
    & $BloodBin --frozen test --engine native
    if ($LASTEXITCODE -ne 0) { throw 'Native Blood tests failed.' }
    & $BloodBin --frozen build $Target --target x86_64-pc-windows-msvc -o $exe
    if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Windows native Blood build failed.' }
} finally { Pop-Location }
$stream = [IO.File]::OpenRead($exe)
try {
    $pe = [IO.BinaryReader]::new($stream)
    if ($pe.ReadUInt16() -ne 0x5a4d) { throw 'Not an MZ executable.' }
    $stream.Position = 0x3c; $header = $pe.ReadUInt32()
    if ($header -gt ($stream.Length - 26)) { throw 'Invalid PE header offset.' }
    $stream.Position = $header
    if ($pe.ReadUInt32() -ne 0x4550 -or $pe.ReadUInt16() -ne 0x8664) { throw 'Expected x86-64 PE executable.' }
    $stream.Position = $header + 24
    if ($pe.ReadUInt16() -ne 0x20b) { throw 'Expected PE32+ executable.' }
    # IMAGE_OPTIONAL_HEADER64.Subsystem is at offset 68 in the optional header.
    if ($stream.Length -lt ($header + 24 + 70)) { throw 'Incomplete PE optional header.' }
    $stream.Position = $header + 24 + 68
    $subsystem = $pe.ReadUInt16()
    $subsystemName = switch ($subsystem) { 2 { 'Windows GUI' } 3 { 'Windows console' } default { 'Other' } }
    Write-Host "PE subsystem: $subsystem ($subsystemName)"
    if ($subsystem -ne 2) { throw 'Expected Windows GUI subsystem (no console window).' }
} finally { $stream.Dispose() }
$info = (Get-Item -LiteralPath $exe).VersionInfo
if ($info.ProductName -ne 'Graphite Calc') { throw 'Graphite Calc product metadata missing. Set package.blood windows.product.' }
if ($info.ProductVersion -notmatch ('^' + [regex]::Escape($AppVersion) + '(?:\.0)?$')) { throw "Executable version '$($info.ProductVersion)' does not match $AppVersion." }
# Record the actual imported DLLs before testing, including any Microsoft runtime dependency
# that could be hidden by the Visual Studio runner's installed redistributables.
$dumpbin = (Get-Command dumpbin.exe -ErrorAction Stop).Source
$dependencyLog = Join-Path $output 'native-dependencies.txt'
$deps = & $dumpbin /DEPENDENTS $exe 2>&1
$dumpExit = $LASTEXITCODE
$deps | Set-Content -LiteralPath $dependencyLog -Encoding utf8
$deps | ForEach-Object { Write-Host $_ }
if ($dumpExit -ne 0) { throw 'Native PE dependency audit failed.' }
$depText = $deps | Out-String
if ($depText -match '(?im)\b(?:vcruntime\d+d|msvcp\d+d|msvcr\d+d|ucrtbased|concrt\d+d|vcomp\d+d)\.dll\b') {
    throw 'Release build links a non-redistributable debug runtime DLL.'
}
if ($depText -match '(?im)\b(?:vcruntime|msvcp|msvcr|concrt|vcomp)\d+[\w]*\.dll\b') {
    Write-Warning 'Microsoft Visual C++ runtime imported. A separate compatible redistributable may be needed; manual clean-machine acceptance and redistribution entitlement review are mandatory before publishing.'
}
& (Join-Path $PSScriptRoot 'Test-NativeExecutable.ps1') -Executable $exe
Write-Host "Native build verified: $exe"
