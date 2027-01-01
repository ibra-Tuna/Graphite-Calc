#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Executable,
    [Parameter(Mandatory)][string]$Screenshot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $IsWindows -or $env:CI -ne 'true') { throw 'Automated viewport capture is restricted to the disposable Windows runner.' }
$Executable = (Resolve-Path -LiteralPath $Executable).Path
if (-not [Environment]::UserInteractive) { throw 'Native GUI smoke requires an interactive Windows desktop.' }

Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class GraphiteWindowSmoke {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X, Y; }
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hwnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr hwnd, ref POINT point);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int index);
    [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hwnd, int attribute, out int value, int size);
}
'@
$p = Start-Process -FilePath $Executable -WorkingDirectory (Split-Path $Executable -Parent) -PassThru
try {
    $handle = [IntPtr]::Zero
    $timer = [Diagnostics.Stopwatch]::StartNew()
    while ($timer.Elapsed.TotalSeconds -lt 30) {
        $p.Refresh()
        if ($p.HasExited) { throw "Native GUI exited before opening a window: $($p.ExitCode)" }
        if ($p.MainWindowHandle -ne [IntPtr]::Zero -and $p.MainWindowTitle -like 'Graphite Calc*') {
            $handle = $p.MainWindowHandle
            break
        }
        Start-Sleep -Milliseconds 250
    }
    if ($handle -eq [IntPtr]::Zero) { throw 'Native Graphite Calc window did not appear.' }
    # Normal entry point: do not let a headless process or background window pass.
    [void][GraphiteWindowSmoke]::SetForegroundWindow($handle)
    Start-Sleep -Seconds 2
    if (![GraphiteWindowSmoke]::IsWindowVisible($handle) -or [GraphiteWindowSmoke]::GetForegroundWindow() -ne $handle) {
        throw 'Native Graphite Calc window is not visible in the foreground.'
    }
    $cloaked = 0
    if ([GraphiteWindowSmoke]::DwmGetWindowAttribute($handle, 14, [ref]$cloaked, 4) -ne 0 -or $cloaked -ne 0) {
        throw 'DWM reports an unavailable or cloaked Graphite Calc window.'
    }
    $rect = [GraphiteWindowSmoke+RECT]::new()
    $origin = [GraphiteWindowSmoke+POINT]::new()
    if (![GraphiteWindowSmoke]::GetClientRect($handle, [ref]$rect) -or ![GraphiteWindowSmoke]::ClientToScreen($handle,[ref]$origin)) {
        throw 'Could not locate the actual calculator client viewport.'
    }
    $width = $rect.Right - $rect.Left
    $height = $rect.Bottom - $rect.Top
    if ($width -lt 400 -or $height -lt 400) { throw "Unexpected native viewport: ${width}x${height}" }
    $left = [GraphiteWindowSmoke]::GetSystemMetrics(76)
    $top = [GraphiteWindowSmoke]::GetSystemMetrics(77)
    $right = $left + [GraphiteWindowSmoke]::GetSystemMetrics(78)
    $bottom = $top + [GraphiteWindowSmoke]::GetSystemMetrics(79)
    if ($origin.X -lt $left -or $origin.Y -lt $top -or ($origin.X+$width) -gt $right -or ($origin.Y+$height) -gt $bottom) {
        throw 'Native client viewport is clipped by the runner display; complete visual smoke evidence is unavailable.'
    }
    $bmp = [Drawing.Bitmap]::new($width,$height)
    try {
        $graphics = [Drawing.Graphics]::FromImage($bmp)
        try {
            $graphics.CopyFromScreen($origin.X,$origin.Y,0,0,[Drawing.Size]::new($width,$height),[Drawing.CopyPixelOperation]::SourceCopy)
        } finally { $graphics.Dispose() }
        if ([GraphiteWindowSmoke]::GetForegroundWindow() -ne $handle) { throw 'Foreground changed during capture; refusing unrelated pixels.' }
        # Carbon default has substantial dark surfaces, midtone keys/rules, and light text.
        # This is not a pixel golden: it rejects blank or unpresented surfaces and preserves actual screenshots for review.
        $dark = 0; $mid = 0; $bright = 0
        for ($y=0; $y -lt $height; $y+=4) {
            for ($x=0; $x -lt $width; $x+=4) {
                $c = $bmp.GetPixel($x,$y); $level = ($c.R + $c.G + $c.B) / 3
                if ($level -le 40) { $dark++ }
                elseif ($level -lt 150) { $mid++ }
                else { $bright++ }
            }
        }
        $total = $dark+$mid+$bright
        if ($dark -lt ($total*0.25) -or $mid -lt 10 -or $bright -lt 10) {
            throw "Native viewport appears blank or inconsistent with Carbon UI (dark=$dark mid=$mid bright=$bright)."
        }
        $Screenshot = [IO.Path]::GetFullPath($Screenshot)
        $bmp.Save($Screenshot,[Drawing.Imaging.ImageFormat]::Png)
        Write-Host "Visible native Graphite Calc client: ${width}x${height}; screenshot $Screenshot"
    } finally { $bmp.Dispose() }
    if (!$p.CloseMainWindow()) { throw 'Native app rejected normal window close.' }
    if (!$p.WaitForExit(15000)) { throw 'Native app failed to exit after normal window close.' }
    if ($p.ExitCode -ne 0) { throw "Native GUI exited with $($p.ExitCode)." }
    Write-Host 'PASS actual native entry point: foreground window, nonblank client pixels, normal close.'
} finally {
    if (!$p.HasExited) { $p.Kill($true); $p.WaitForExit() }
}
