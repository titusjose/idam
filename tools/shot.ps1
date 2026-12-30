# Drives the real window and saves pictures of it: starts it, scans a drive, and does the steps given.
# Steps, separated by spaces: wait (until the scan is done), sleep:MS, click:X,Y (in points, from the
# window's inside), move:X,Y, down:X,Y (presses and holds), wheel:N, key:CODE, size:W,H, stop:MS, shot:NAME, draw:TIMES, screen:NAME, memory, title
# -Dpi N draws as on a screen with that many dots per inch: 96 is 100 %, 144 is 150 %
param([Parameter(Mandatory)][string]$Exe, [string]$Arguments = '', [string]$Steps = 'sleep:500 shot:window', [string]$OutDir = '', [int]$Dpi = 0)
if ($Dpi) { $Arguments = "$Arguments --dpi $Dpi" }
if (-not $OutDir) { $OutDir = Join-Path (& "$PSScriptRoot\where.ps1" tmp) 'idam-shots' }
Add-Type -AssemblyName System.Drawing; [void][IO.Directory]::CreateDirectory($OutDir)
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class W { [StructLayout(LayoutKind.Sequential)] public struct R { public int l, t, r, b; }
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 [DllImport("user32.dll")] static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, IntPtr l, uint f, uint ms, out IntPtr r);
 [DllImport("user32.dll")] static extern bool RedrawWindow(IntPtr h, IntPtr r, IntPtr g, uint f);
 public static double Slowest = 0, Paint = 0; public static System.Collections.Generic.List<double> Paints = new System.Collections.Generic.List<double>();
 public static void Send(IntPtr h, uint m, IntPtr w, IntPtr l) { IntPtr r; var t = System.Diagnostics.Stopwatch.StartNew(); SendMessageTimeout(h, m, w, l, 0, 10000, out r); Slowest = Math.Max(Slowest, t.Elapsed.TotalMilliseconds); }
 // in one go, so that the real mouse cannot come in between
 public static void Click(IntPtr h, IntPtr at) { PostMessage(h, 0x200, IntPtr.Zero, at); PostMessage(h, 0x201, (IntPtr)1, at); PostMessage(h, 0x202, IntPtr.Zero, at); System.Threading.Thread.Sleep(60); Send(h, 0, IntPtr.Zero, IntPtr.Zero); }
 public static void Settle(IntPtr h) { Send(h, 0, IntPtr.Zero, IntPtr.Zero); var t = System.Diagnostics.Stopwatch.StartNew(); RedrawWindow(h, IntPtr.Zero, IntPtr.Zero, 0x101); Paint = Math.Max(Paint, t.Elapsed.TotalMilliseconds); Paints.Add(t.Elapsed.TotalMilliseconds); }
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
 [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern int GetGuiResources(IntPtr process, int kind);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out R r, int n);
 [DllImport("user32.dll")] public static extern IntPtr SetProcessDpiAwarenessContext(IntPtr c); }
"@
[void][W]::SetProcessDpiAwarenessContext([IntPtr](-4))
$i = New-Object Diagnostics.ProcessStartInfo $Exe, $Arguments
$i.UseShellExecute = $false; $i.RedirectStandardOutput = $true; $i.RedirectStandardError = $true
$p = [Diagnostics.Process]::Start($i); $line = $p.StandardOutput.ReadLineAsync()
if (-not $line.Wait(10000)) { 'no paint after 10 s' }
Start-Sleep -Milliseconds 300; $p.Refresh(); if ($p.HasExited) { "ended early, code $($p.ExitCode)"; $p.StandardError.ReadToEnd(); exit 1 }
$h = $p.MainWindowHandle; $u = $(if ($Dpi) { $Dpi } else { [W]::GetDpiForWindow($h) }) / 96
function Send($m, $w, $x, $y) { [W]::Send($h, $m, [IntPtr]$w, [IntPtr](([int]([double]$y * $u) -shl 16) -bor [int]([double]$x * $u))) }
function Idle($most) { $t = [Diagnostics.Stopwatch]::StartNew(); $quiet = 0; while ($t.Elapsed.TotalSeconds -lt $most -and $quiet -lt 4) { $p.Refresh(); $a = $p.TotalProcessorTime; Start-Sleep -Milliseconds 250; $p.Refresh(); if (($p.TotalProcessorTime - $a).TotalMilliseconds -lt 1) { $quiet++ } else { $quiet = 0 } }; $t.Elapsed.TotalSeconds - 1 }
foreach ($s in $Steps -split ' ') {
  $c, $v = $s -split ':', 2; $n = @("$v" -split ',')
  switch ($c) {
    'wait' { "scan done after about $([math]::Round((Idle 90), 1)) s" }
    'sleep' { Start-Sleep -Milliseconds $v }
    'move' { Send 0x200 0 $n[0] $n[1] }
    'click' { [W]::Click($h, [IntPtr](([int]([double]$n[1] * $u) -shl 16) -bor [int]([double]$n[0] * $u))) }
    'down' { Send 0x200 0 $n[0] $n[1]; Send 0x201 1 $n[0] $n[1] }
    'wheel' { [W]::Send($h, 0x20A, [IntPtr]([int]$v * 120 * 65536), [IntPtr]0) }
    'key' { [W]::Send($h, 0x100, [IntPtr][int]$v, [IntPtr]0) }
    'size' { [void][W]::SetWindowPos($h, [IntPtr]0, 0, 0, [int]($n[0]), [int]($n[1]), 0x16); Start-Sleep -Milliseconds 200 }
    'memory' { $p.Refresh(); "memory: $([math]::Round($p.WorkingSet64 / 1MB, 1)) MB working set, $([math]::Round($p.PrivateMemorySize64 / 1MB, 1)) MB private, $([math]::Round($p.PeakWorkingSet64 / 1MB, 1)) MB highest working set, $($p.Threads.Count) threads, $($p.HandleCount) handles, $([W]::GetGuiResources($p.Handle, 0)) drawing and $([W]::GetGuiResources($p.Handle, 1)) window objects" }
    'screen' {   # from the screen itself, only when this window is in front
      if ([W]::GetForegroundWindow() -ne $h) { 'not in front: no picture taken' } else {
        $f = New-Object W+R; [void][W]::DwmGetWindowAttribute($h, 9, [ref]$f, 16); $b = New-Object Drawing.Bitmap ($f.r - $f.l), ($f.b - $f.t)
        [Drawing.Graphics]::FromImage($b).CopyFromScreen($f.l, $f.t, 0, 0, $b.Size); $b.Save("$OutDir\$v.png"); "saved $v from the screen" }
    }
    'title' { $p.Refresh(); "title: $($p.MainWindowTitle)" }
    'draw' { foreach ($k in 1..[int]$v) { [W]::Settle($h) } }
    'shot' {
      [W]::Settle($h); Start-Sleep -Milliseconds 80
      $r = New-Object W+R; [void][W]::GetWindowRect($h, [ref]$r); $f = New-Object W+R; [void][W]::DwmGetWindowAttribute($h, 9, [ref]$f, 16)
      $b = New-Object Drawing.Bitmap ($r.r - $r.l), ($r.b - $r.t); $g = [Drawing.Graphics]::FromImage($b); $dc = $g.GetHdc(); [void][W]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc)
      $cut = $b.Clone((New-Object Drawing.Rectangle ($f.l - $r.l), ($f.t - $r.t), ($f.r - $f.l), ($f.b - $f.t)), $b.PixelFormat); $cut.Save("$OutDir\$v.png"); "saved $v $($cut.Width) x $($cut.Height), scale $u" }
  }
}
"slowest answer $([math]::Round([W]::Slowest, 1)) ms, slowest drawing $([math]::Round([W]::Paint, 1)) ms$(if ([W]::Paints.Count) { $q = @([W]::Paints | Sort-Object); ", usual drawing $([math]::Round($q[$q.Count -shr 1], 1)) ms" })"
[void]$p.CloseMainWindow(); if (-not $p.WaitForExit(5000)) { 'did not close by itself; stopping it'; $p.Kill() } else { "closed, exit code $($p.ExitCode)" }
$e = $p.StandardError.ReadToEnd(); if ($e) { $e }
