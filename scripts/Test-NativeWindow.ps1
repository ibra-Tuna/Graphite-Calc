#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Executable,
    [Parameter(Mandatory)][string]$Screenshot,
    [Parameter(Mandatory)][string]$ProfileRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $IsWindows -or $env:CI -ne 'true') { throw 'Automated viewport capture is restricted to the disposable Windows runner.' }
$Executable = (Resolve-Path -LiteralPath $Executable).Path
if (-not [Environment]::UserInteractive) { throw 'Native GUI smoke requires an interactive Windows desktop.' }
$ProfileRoot = (Resolve-Path -LiteralPath $ProfileRoot).Path
if ($env:LOCALAPPDATA -ine $ProfileRoot) { throw 'Native GUI test requires the isolated CI LOCALAPPDATA profile.' }
$stateFile = Join-Path $ProfileRoot 'Graphite Calc\settings.v1'
if (Test-Path -LiteralPath $stateFile) { throw 'Native UI acceptance requires a fresh test profile.' }

Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class GraphiteWindowSmoke {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)]
    public struct KEYBDINPUT { public ushort wVk,wScan; public uint dwFlags,time; public UIntPtr dwExtraInfo; }
    [StructLayout(LayoutKind.Sequential)]
    public struct MOUSEINPUT { public int dx,dy; public uint mouseData,dwFlags,time; public UIntPtr dwExtraInfo; }
    [StructLayout(LayoutKind.Explicit)]
    public struct INPUTUNION {
        [FieldOffset(0)] public KEYBDINPUT ki;
        [FieldOffset(0)] public MOUSEINPUT mi;
    }
    [StructLayout(LayoutKind.Sequential)]
    public struct INPUT { public uint type; public INPUTUNION u; }
    [DllImport("user32.dll",SetLastError=true)] public static extern uint SendInput(uint nInputs, INPUT[] inputs, int cbSize);
    public static bool SendCombo(IntPtr target, ushort[] keys) {
        if (target == IntPtr.Zero || GetForegroundWindow() != target || keys.Length == 0) return false;
        var inputs = new INPUT[keys.Length*2];
        for (int i=0; i<keys.Length; ++i) {
            inputs[i].type=1; inputs[i].u.ki.wVk=keys[i];
            int j=inputs.Length-1-i;
            inputs[j].type=1; inputs[j].u.ki.wVk=keys[i]; inputs[j].u.ki.dwFlags=2;
        }
        return SendInput((uint)inputs.Length,inputs,Marshal.SizeOf<INPUT>()) == inputs.Length;
    }
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint processId);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd,out RECT rect);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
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
    $ownerId = 0u
    [void][GraphiteWindowSmoke]::GetWindowThreadProcessId($handle,[ref]$ownerId)
    if ($ownerId -ne $p.Id) { throw 'Unexpected process owns the foreground window.' }
    # Fit the app to the available runner desktop when its default 1220x800 window would be clipped.
    # This exercises real native responsive resizing rather than accepting an incomplete capture.
    $outer = [GraphiteWindowSmoke+RECT]::new()
    $screenLeft = [GraphiteWindowSmoke]::GetSystemMetrics(76)
    $screenTop = [GraphiteWindowSmoke]::GetSystemMetrics(77)
    $screenWidth = [GraphiteWindowSmoke]::GetSystemMetrics(78)
    $screenHeight = [GraphiteWindowSmoke]::GetSystemMetrics(79)
    if (![GraphiteWindowSmoke]::GetWindowRect($handle,[ref]$outer)) { throw 'Cannot determine native window size.' }
    if ($outer.Left -lt $screenLeft -or $outer.Top -lt $screenTop -or $outer.Right -gt ($screenLeft+$screenWidth) -or $outer.Bottom -gt ($screenTop+$screenHeight)) {
        $fitWidth = [Math]::Min(($outer.Right-$outer.Left),($screenWidth-16))
        $fitHeight = [Math]::Min(($outer.Bottom-$outer.Top),($screenHeight-16))
        if ($fitWidth -lt 440 -or $fitHeight -lt 440) { throw 'Insufficient CI viewport to test native UI.' }
        if (![GraphiteWindowSmoke]::SetWindowPos($handle,[IntPtr]::Zero,($screenLeft+8),($screenTop+8),$fitWidth,$fitHeight,0x0040)) { throw 'Native window resize failed.' }
        Start-Sleep -Milliseconds 800
    }
    function Send-TestKeys([ushort[]]$Keys) {
        $p.Refresh()
        $actualOwner = 0u
        [void][GraphiteWindowSmoke]::GetWindowThreadProcessId($handle,[ref]$actualOwner)
        if ($p.HasExited -or $actualOwner -ne $p.Id -or [GraphiteWindowSmoke]::GetForegroundWindow() -ne $handle) { throw 'Native app lost foreground before input; no input sent.' }
        if (![GraphiteWindowSmoke]::SendCombo($handle,$Keys)) { throw 'Targeted Win32 keyboard input failed.' }
        Start-Sleep -Milliseconds 180
    }
    # The only clipboard read follows a synthetic sentinel written in the disposable runner.
    $clipboardSentinel = "graphite-ci-" + [guid]::NewGuid().ToString('N')
    Set-Clipboard -Value $clipboardSentinel
    Send-TestKeys @([ushort]0x1B)   # Esc / all clear
    Send-TestKeys @([ushort]0x32)   # 2
    Send-TestKeys @([ushort]0x10,[ushort]0xBB)   # Shift + OEM plus
    Send-TestKeys @([ushort]0x33)   # 3
    Send-TestKeys @([ushort]0x0D)   # Enter
    Send-TestKeys @([ushort]0x11,[ushort]0x43)   # Ctrl+C
    $copied = ''
    for ($attempt=0; $attempt -lt 20; $attempt++) {
        if ([GraphiteWindowSmoke]::GetForegroundWindow() -ne $handle) { throw 'Native app lost foreground before clipboard check.' }
        $copied = [string](Get-Clipboard -Raw)
        if ($copied.Trim() -eq '5') { break }
        Start-Sleep -Milliseconds 250
    }
    if ($copied.Trim() -ne '5') { throw "Native keyboard calculation/copy failed; expected test result 5." }
    Write-Host 'PASS normal native keyboard entry 2+3, Enter, Ctrl+C; clipboard equals 5.'
    if (!(Test-Path -LiteralPath $stateFile -PathType Leaf)) { throw 'Native calculation did not create isolated settings.v1.' }
    $state = Get-Content -LiteralPath $stateFile -Raw
    # Storage format is hex-encoded UTF8 fields: 322b33 == 2+3 and 35 == 5.
    if ($state -notmatch '(?im)^entry\|[01]\|[01]\|[01]\|322b33\|35\s*$') {
        throw 'Native result was not recorded in the isolated persisted test profile.'
    }
    Write-Host 'PASS isolated settings.v1 contains the native 2+3=5 history record.'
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
    Write-Host 'PASS actual native entry point: foreground window, interactive calculation/copy, isolated history, nonblank client pixels, normal close.'
} finally {
    if (!$p.HasExited) { $p.Kill($true); $p.WaitForExit() }
}
