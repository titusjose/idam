# Presses "open folder" and "Open Settings" in the real window, checks what Windows opened,
# and closes only what this test opened. Needs drive D with at least 4 steps under Clear space.
param([string]$Exe = 'D:\Tools\blood-out\disk-space\disk-space.exe')
$shell = New-Object -ComObject Shell.Application
$old = @($shell.Windows() | ForEach-Object { $_.HWND }); $settings = @(Get-Process SystemSettings -ErrorAction SilentlyContinue).Id
& "$PSScriptRoot\shot.ps1" -Exe $Exe -Arguments 'D --dark' -Steps 'wait key:36 shot:open-hover click:605,278 sleep:2500 key:9 key:9 click:300,470 shot:open-step click:140,627 sleep:2500'
$new = @($shell.Windows() | Where-Object { $old -notcontains $_.HWND })
"new folder windows: $($new.Count)"; foreach ($w in $new) { "  shows $($w.Document.Folder.Self.Path)"; $w.Quit() }
$s = @(Get-Process SystemSettings -ErrorAction SilentlyContinue | Where-Object { $settings -notcontains $_.Id })
"Settings opened by this test: $($s.Count)$(if ($settings) { ' (it was already running, so left open)' })"; foreach ($p in $s) { Stop-Process -Id $p.Id }
