# Presses "open folder" and "Open Settings" in the real window, in a made-up drive, checks what Windows
# opened, and closes only what this test opened. "Open System Protection" and "Open Performance Options"
# are not pressed: those windows run as administrator, so a test could not close them again.
param([string]$Exe = 'D:\Tools\blood-out\disk-space\disk-space.exe')
$shell = New-Object -ComObject Shell.Application
$old = @($shell.Windows() | ForEach-Object { $_.HWND }); $settings = @(Get-Process SystemSettings -ErrorAction SilentlyContinue).Id
$r = & "$PSScriptRoot\make-practice.ps1"; $base = Split-Path $r
try {
  & "$PSScriptRoot\shot.ps1" -Exe $Exe -Arguments "--practice $r --dark" -Steps 'key:116 sleep:1200 key:36 key:40 shot:open-row click:605,322 sleep:2500 key:9 key:9 click:300,316 shot:open-step click:301,570 sleep:2500'
} finally {
  foreach ($j in "$r\Users\me\go\pkg\mod\m@v1\way-out", "$r\Users\me\AppData\Local\Temp\link", "$r\Users\me\.gradle") { if (Test-Path $j) { [IO.Directory]::Delete($j, $false) } }
}
$new = @($shell.Windows() | Where-Object { $old -notcontains $_.HWND })
"new folder windows: $($new.Count)"; foreach ($w in $new) { "  shows $($w.Document.Folder.Self.Path)"; $w.Quit() }
$s = @(Get-Process SystemSettings -ErrorAction SilentlyContinue | Where-Object { $settings -notcontains $_.Id })
"Settings opened by this test: $($s.Count)$(if ($settings) { ' (it was already running, so left open)' })"; foreach ($p in $s) { Stop-Process -Id $p.Id }
Start-Sleep -Milliseconds 500; cmd /c rmdir /s /q "\\?\$base"; "cleaned up: $(-not (Test-Path $base))"
