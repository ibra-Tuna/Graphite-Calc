#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Executable, [switch]$GuiSmoke)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'The native executable must be tested on Windows.' }
$Executable = (Resolve-Path -LiteralPath $Executable).Path
$testArg = if ($GuiSmoke) { '--gui-smoke-test' } else { '--self-test' }
$marker = if ($GuiSmoke) { 'GRAPHITE_GUI_SMOKE_OK' } else { 'GRAPHITE_SELF_TEST_OK' }
$runId = [guid]::NewGuid().ToString('N')
$stdout = Join-Path ([IO.Path]::GetTempPath()) "graphite-$runId.stdout"
$stderr = Join-Path ([IO.Path]::GetTempPath()) "graphite-$runId.stderr"
try {
    $p = Start-Process -FilePath $Executable -ArgumentList $testArg -WorkingDirectory (Split-Path $Executable -Parent) -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    if (-not $p.WaitForExit(60000)) {
        $p.Kill($true)
        $p.WaitForExit()
        throw "Native executable $testArg exceeded 60 seconds."
    }
    $out = Get-Content -LiteralPath $stdout -Raw
    $err = Get-Content -LiteralPath $stderr -Raw
    Write-Host $out
    if ($err) { Write-Host $err }
    if ($p.ExitCode -ne 0 -or $out -notmatch ('(?m)^' + $marker + '\s*$')) {
        throw "Executable $testArg failed (exit $($p.ExitCode), missing success marker or assertion failure)."
    }
} finally {
    Remove-Item -LiteralPath $stdout,$stderr -Force -ErrorAction SilentlyContinue
}
