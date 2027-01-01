#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$AppVersion = '0.1.0',
    [string]$RepoRoot = (Split-Path $PSScriptRoot -Parent)
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'Test the installer on actual Windows, not via Wine or a Linux build.' }
$RepoRoot = (Resolve-Path -LiteralPath $RepoRoot).Path
$setup = Join-Path $RepoRoot "dist\windows\Graphite-Calc-$AppVersion-windows-x64-setup.exe"
$sourceExe = Join-Path $RepoRoot 'build\windows\GraphiteCalc.exe'
if (!(Test-Path -LiteralPath $setup -PathType Leaf)) { throw 'Installer is missing.' }
$checksumFile = Join-Path $RepoRoot 'dist\windows\SHA256SUMS.txt'
$setupDigest = (Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash.ToLowerInvariant()
$setupEntry = "$setupDigest  $(Split-Path $setup -Leaf)"
if ((Get-Content -LiteralPath $checksumFile) -cnotcontains $setupEntry) { throw 'Installer checksum differs from candidate manifest.' }
# This is a disposable CI runner test only. Never overwrite someone's real installation.
if ($env:CI -ne 'true') { throw 'Automated install/uninstall test requires a disposable Windows CI environment. Use manual checklist otherwise.' }
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{F4643DFA-5CF5-44A4-A3B3-C777D8F6F619}_is1'
if (Test-Path -LiteralPath $uninstallKey) { throw 'Existing Graphite Calc installation detected. Use a clean runner.' }
$dest = Join-Path ([IO.Path]::GetTempPath()) ("graphite-install-test-" + [guid]::NewGuid().ToString('N'))
$log = Join-Path $RepoRoot 'dist\windows\installer-test.log'
$programs = [Environment]::GetFolderPath('Programs')
$desktop = [Environment]::GetFolderPath('DesktopDirectory')
$shortcut = Join-Path $programs 'Graphite Calc\Graphite Calc.lnk'
$desktopShortcut = Join-Path $desktop 'Graphite Calc.lnk'
if ((Test-Path -LiteralPath $shortcut) -or (Test-Path -LiteralPath $desktopShortcut)) {
    throw 'Existing Graphite Calc shortcuts detected. Use clean runner.'
}
function Invoke-Installer([string]$Executable,[string[]]$Arguments) {
    $process = Start-Process -FilePath $Executable -ArgumentList $Arguments -PassThru
    if (-not $process.WaitForExit(180000)) {
        $process.Kill($true)
        $process.WaitForExit()
        throw "Installer process timed out: $Executable"
    }
    if ($process.ExitCode -ne 0) { throw "Installer returned exit code $($process.ExitCode)." }
}
try {
    Invoke-Installer $setup @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/SP-',"/DIR=`"$dest`"","/LOG=`"$log`"","/TASKS=desktopicon")
    $installedExe = Join-Path $dest 'GraphiteCalc.exe'
    if (!(Test-Path -LiteralPath $installedExe -PathType Leaf)) { throw 'Installed executable not found.' }
    if ((Get-FileHash -LiteralPath $installedExe -Algorithm SHA256).Hash -ine (Get-FileHash -LiteralPath $sourceExe -Algorithm SHA256).Hash) { throw 'Installer payload differs from verified executable.' }
    if (!(Test-Path -LiteralPath (Join-Path $dest 'Graphite-Calc.ico') -PathType Leaf)) { throw 'Installed icon missing.' }
    & (Join-Path $PSScriptRoot 'Copy-ReleaseNotices.ps1') -RepoRoot $RepoRoot -Destination $dest -VerifyOnly
    if (!(Test-Path -LiteralPath $uninstallKey)) { throw 'Per-user Apps and Features entry missing.' }
    $property = Get-ItemProperty -LiteralPath $uninstallKey
    if ($property.DisplayName -ne 'Graphite Calc' -or $property.DisplayVersion -ne $AppVersion) { throw 'Invalid uninstall metadata.' }
    if (!(Test-Path -LiteralPath $shortcut) -or !(Test-Path -LiteralPath $desktopShortcut)) { throw 'Expected Start menu or explicitly selected desktop shortcut is missing.' }
    # Validate shortcut points at this exact installed application.
    $shell = New-Object -ComObject WScript.Shell
    foreach ($entry in @($shortcut,$desktopShortcut)) {
        if ($shell.CreateShortcut($entry).TargetPath -ine $installedExe) { throw "Incorrect shortcut target: $entry" }
    }
    & (Join-Path $PSScriptRoot 'Test-NativeExecutable.ps1') -Executable $installedExe
    # The renderer smoke marker and a normal native launch are both required.
    & (Join-Path $PSScriptRoot 'Test-NativeExecutable.ps1') -Executable $installedExe -GuiSmoke
    # CI must exercise the actual native window/present loop; missing graphics support is a failed gate.
    & (Join-Path $PSScriptRoot 'Test-NativeWindow.ps1') -Executable $installedExe -Screenshot (Join-Path $RepoRoot 'dist\windows\native-window.png')
    # Uninstaller must preserve a non-install-owned file even when it is inside the install directory.
    $sentinel = Join-Path $dest 'user-created-file.txt'
    'preserve user data' | Set-Content -LiteralPath $sentinel
    $uninstall = Join-Path $dest 'unins000.exe'
    if (!(Test-Path -LiteralPath $uninstall -PathType Leaf)) { throw 'Installer did not provide uninstall executable.' }
    Invoke-Installer $uninstall @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART')
    # Inno's uninstaller can finish some cleanup after its process returns.
    for ($i=0; $i -lt 30 -and (Test-Path -LiteralPath $uninstallKey); $i++) { Start-Sleep -Seconds 1 }
    if ((Test-Path -LiteralPath $installedExe) -or (Test-Path -LiteralPath $uninstallKey) -or (Test-Path -LiteralPath $shortcut) -or (Test-Path -LiteralPath $desktopShortcut)) {
        throw 'Uninstall left installation-owned program/registry/shortcut files.'
    }
    if (!(Test-Path -LiteralPath $sentinel -PathType Leaf) -or (Get-Content -LiteralPath $sentinel -Raw).Trim() -ne 'preserve user data') {
        throw 'Uninstaller removed or changed a non-install-owned file.'
    }
    Remove-Item -LiteralPath $sentinel -Force
    Write-Host 'PASS installer: exact native payload, per-user Apps and Features, shortcuts, installed self-test, actual frame smoke, native GUI smoke, installed licenses, uninstall, unrelated-file preservation.'
} finally {
    # No recursive deletion of install destination: preserve any unexpected user-created data.
    if ((Test-Path -LiteralPath $dest -PathType Container) -and !(Get-ChildItem -LiteralPath $dest -Force | Select-Object -First 1)) {
        Remove-Item -LiteralPath $dest -Force
    }
}
