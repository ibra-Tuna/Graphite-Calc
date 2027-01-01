#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Executable)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $IsWindows -or $env:CI -ne 'true') { throw 'Reduced-motion OS setting test is restricted to the disposable Windows CI runner.' }
$Executable = (Resolve-Path -LiteralPath $Executable).Path
Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
public static class GraphiteMotionSmoke {
    [DllImport("user32.dll",EntryPoint="SystemParametersInfoW",SetLastError=true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    static extern bool GetSPI(uint action,uint uiParam,ref int value,uint flags);
    [DllImport("user32.dll",EntryPoint="SystemParametersInfoW",SetLastError=true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    static extern bool SetSPI(uint action,uint uiParam,IntPtr value,uint flags);
    public static bool Get() {
        int value=0;
        if(!GetSPI(0x1042,0,ref value,0)) throw new Win32Exception(Marshal.GetLastWin32Error());
        return value!=0;
    }
    public static void Set(bool enabled) {
        // Flags 0: in-memory session setting only, no SPIF_UPDATEINIFILE or broadcast.
        if(!SetSPI(0x1043,0,enabled ? new IntPtr(1) : IntPtr.Zero,0))
            throw new Win32Exception(Marshal.GetLastWin32Error());
    }
}
'@
function Assert-MotionMarker([string]$Expected) {
    $runId = [guid]::NewGuid().ToString('N')
    $stdout = Join-Path ([IO.Path]::GetTempPath()) "graphite-motion-$runId.stdout"
    $stderr = Join-Path ([IO.Path]::GetTempPath()) "graphite-motion-$runId.stderr"
    try {
        $p = Start-Process -FilePath $Executable -ArgumentList '--motion-status' -WorkingDirectory (Split-Path $Executable -Parent) -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        if (!$p.WaitForExit(15000)) { $p.Kill($true); $p.WaitForExit(); throw 'Native motion-status timed out.' }
        $out = Get-Content -LiteralPath $stdout -Raw
        $err = Get-Content -LiteralPath $stderr -Raw
        if ($err) { Write-Host $err }
        if ($p.ExitCode -ne 0 -or $out -notmatch ('(?m)^GRAPHITE_MOTION=' + [regex]::Escape($Expected) + '\s*$')) {
            throw "Native --motion-status expected $Expected; got exit=$($p.ExitCode), output='$out'"
        }
        Write-Host "PASS native --motion-status GRAPHITE_MOTION=$Expected."
    } finally {
        Remove-Item -LiteralPath $stdout,$stderr -Force -ErrorAction SilentlyContinue
    }
}
$original = [GraphiteMotionSmoke]::Get()
Write-Host "Runner original client-area animation enabled: $original"
try {
    Assert-MotionMarker $(if ($original) {'full'} else {'instant'})
    if (!$original) {
        [GraphiteMotionSmoke]::Set($true)
        if (![GraphiteMotionSmoke]::Get()) { throw 'Cannot enable temporary runner animations for motion-status test.' }
        Assert-MotionMarker 'full'
    }
    [GraphiteMotionSmoke]::Set($false)
    if ([GraphiteMotionSmoke]::Get()) { throw 'Unable to disable client-area animations in test session.' }
    Assert-MotionMarker 'instant'
} finally {
    [GraphiteMotionSmoke]::Set($original)
    if ([GraphiteMotionSmoke]::Get() -ne $original) { throw 'Failed to restore runner client-area animation setting.' }
    Write-Host 'PASS original runner reduced-motion setting restored.'
}
Assert-MotionMarker $(if ($original) {'full'} else {'instant'})
