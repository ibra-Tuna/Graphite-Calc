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
$profileRoot = Join-Path ([IO.Path]::GetTempPath()) ("graphite-clean-profile-" + [guid]::NewGuid().ToString('N'))
$oldLocalAppData = $env:LOCALAPPDATA
$rulesCreated = [Collections.Generic.List[string]]::new()
$installedExe = Join-Path $dest 'GraphiteCalc.exe'
function Add-OfflineProgramRule([string]$Program) {
    $ruleName = "GraphiteCalc-CI-Offline-" + [guid]::NewGuid().ToString('N')
    New-NetFirewallRule -Name $ruleName -DisplayName $ruleName -Direction Outbound -Action Block -Enabled True -Profile Any -Program $Program | Out-Null
    $rulesCreated.Add($ruleName)
    $active = Get-NetFirewallRule -PolicyStore ActiveStore -Name $ruleName -ErrorAction Stop
    $filter = $active | Get-NetFirewallApplicationFilter
    if ($active.Enabled -ne 'True' -or $active.Direction -ne 'Outbound' -or $active.Action -ne 'Block' -or $filter.Program -ine $Program) {
        throw 'Executable-specific offline firewall rule was not effective.'
    }
    Write-Host "PASS outbound firewall block: $Program ($ruleName)"
}
try {
    $runtime = Join-Path ([Environment]::SystemDirectory) 'vcruntime140.dll'
    if (!(Test-Path -LiteralPath $runtime -PathType Leaf)) { throw 'Microsoft Visual C++ x64 Redistributable prerequisite missing on test runner.' }
    Write-Host "Microsoft Visual C++ Runtime present: $((Get-Item -LiteralPath $runtime).VersionInfo.FileVersion)"
    # Do not alter global firewall settings. Fail closed if an active Windows firewall profile is disabled.
    $activeConnections = @(Get-NetConnectionProfile -ErrorAction Stop)
    if (!$activeConnections.Count) { throw 'Cannot establish active firewall profile; offline verification unavailable.' }
    $activeProfileNames = @($activeConnections | ForEach-Object { if ($_.NetworkCategory -eq 'DomainAuthenticated') {'Domain'} else {$_.NetworkCategory.ToString()} } | Sort-Object -Unique)
    foreach ($name in $activeProfileNames) {
        $fw = Get-NetFirewallProfile -PolicyStore ActiveStore -Name $name -ErrorAction Stop
        if ($fw.Enabled -ne 'True') { throw "Firewall profile $name disabled; offline verification cannot be asserted." }
    }
    Add-OfflineProgramRule $setup
    Add-OfflineProgramRule $installedExe
    New-Item -ItemType Directory -Path $profileRoot | Out-Null
    Invoke-Installer $setup @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/SP-',"/DIR=`"$dest`"","/LOG=`"$log`"","/TASKS=desktopicon")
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
    $env:LOCALAPPDATA = $profileRoot
    try {
        & (Join-Path $PSScriptRoot 'Test-NativeExecutable.ps1') -Executable $installedExe
        # The renderer smoke marker and a normal native launch are both required.
        & (Join-Path $PSScriptRoot 'Test-NativeExecutable.ps1') -Executable $installedExe -GuiSmoke
        & (Join-Path $PSScriptRoot 'Test-ReducedMotion.ps1') -Executable $installedExe
        & (Join-Path $PSScriptRoot 'Test-NativeWindow.ps1') -Executable $installedExe -Screenshot (Join-Path $RepoRoot 'dist\windows\native-window.png') -ProfileRoot $profileRoot
    } finally { $env:LOCALAPPDATA = $oldLocalAppData }
    $nativeState = Join-Path $profileRoot 'Graphite Calc\settings.v1'
    $stateHash = (Get-FileHash -LiteralPath $nativeState -Algorithm SHA256).Hash
    Copy-Item -LiteralPath $nativeState -Destination (Join-Path $RepoRoot 'dist\windows\native-state-test.v1') -Force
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
    if (!(Test-Path -LiteralPath $nativeState -PathType Leaf) -or (Get-FileHash -LiteralPath $nativeState -Algorithm SHA256).Hash -ine $stateHash) {
        throw 'Uninstall removed or altered the isolated native history profile.'
    }
    Remove-Item -LiteralPath $sentinel -Force
    Write-Host 'PASS installer: exact native payload, per-user Apps and Features, shortcuts, installed self-test, actual frame smoke, interactive keyboard/copy, isolated history, reduced-motion OS query and restore, installer/app outbound blocks, installed licenses, uninstall, unrelated-file and history preservation.'
} finally {
    $env:LOCALAPPDATA = $oldLocalAppData
    # Remove only the unique rules this invocation created; no global firewall changes.
    $cleanupFailures = @()
    foreach ($ruleName in $rulesCreated) {
        Remove-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue
        if (Get-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue) { $cleanupFailures += $ruleName }
    }
    # This fresh random profile is test-owned; the real user's LOCALAPPDATA was not used by the app.
    if (Test-Path -LiteralPath $profileRoot -PathType Container) { Remove-Item -LiteralPath $profileRoot -Recurse -Force }
    # No recursive deletion of install destination: preserve any unexpected user-created data.
    if ((Test-Path -LiteralPath $dest -PathType Container) -and !(Get-ChildItem -LiteralPath $dest -Force | Select-Object -First 1)) {
        Remove-Item -LiteralPath $dest -Force
    }
    if ($cleanupFailures.Count) { throw "Failed to remove CI-only firewall rule(s): $($cleanupFailures -join ', ')" }
}
