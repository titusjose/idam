# The pictures for the README and the pages, of a made-up drive only: a real one would show its owner's folder names.
# A picture that is not as it should be (no usable desktop, no icon font) is not saved over the old one: the script
# says so, also as a warning on GitHub, and ends with the number of them.
param([string]$Exe = (& "$PSScriptRoot\where.ps1" app), [string]$OutDir = "$PSScriptRoot\..\docs\img")
$OutDir = [IO.Path]::GetFullPath($OutDir); [void][IO.Directory]::CreateDirectory($OutDir); Add-Type -AssemblyName System.Drawing; $bad = 0; $known = @{}
$new = Join-Path (& "$PSScriptRoot\where.ps1" tmp) "idam-new-$PID"
function Bad($t) { if ($env:GITHUB_ACTIONS) { "::warning::$t" } else { "WRONG  $t" }; $script:bad++ }
$fonts = (New-Object Drawing.Text.InstalledFontCollection).Families.Name
$missing = @('Segoe Fluent Icons', 'Segoe UI Variable Text' | Where-Object { $fonts -notcontains $_ })
if ($missing) { Bad "this Windows has no $($missing -join ' and no '), so all old pictures stay"; exit $bad }
$r = & "$PSScriptRoot\make-practice.ps1" -Name practice
try {
  foreach ($m in 'light', 'dark') {
    & "$PSScriptRoot\shot.ps1" -Exe $Exe -OutDir $new -Dpi 120 -Arguments "--practice $r --$m --no-open" -Steps ("key:116 sleep:2500 key:9 shot:$m-folders key:9 shot:$m-files key:9 shot:$m-clear click:300,316 shot:$m-step click:300,316 " +
      "click:850,316 sleep:1200 shot:$m-confirm key:27 key:9 shot:$m-missing key:112 shot:$m-about key:27") | Where-Object { $_ -notlike 'saved*' }
  }
  # last, because these change the made-up drive: a cache each, Tab to Delete, Enter
  foreach ($one in @('light', 588), @('dark', 452)) {
    & "$PSScriptRoot\shot.ps1" -Exe $Exe -OutDir $new -Dpi 120 -Arguments "--practice $r --$($one[0]) --no-open" -Steps "key:116 sleep:2500 key:9 key:9 key:9 draw:1 click:850,$($one[1]) sleep:1200 key:9 key:13 sleep:2500 shot:$($one[0])-done" | Where-Object { $_ -notlike 'saved*' }
  }
  # the ring needs sizes as on a real drive: space is set aside for these files, but nothing is written to it
  $old = (Get-Date).AddDays(-30)
  foreach ($f in @('Users\me\AppData\Local\Temp\big\1.tmp', 1400), @('Users\me\AppData\Local\npm-cache\_cacache\big', 600), @('Users\me\Downloads\setup.iso', 900), @('wsl\ubuntu\ext4.vhdx', 700), @('Users\me\Videos\holiday.mp4', 1100), @('Users\me\Documents\scans.zip', 400), @('Projects\film\raw.mov', 500), @('Program Files\Editor\editor.dll', 800), @('Windows\System32\big.dll', 900)) {
    [void][IO.Directory]::CreateDirectory((Split-Path "$r\$($f[0])")); $s = [IO.File]::Open("$r\$($f[0])", 'Create'); $s.SetLength($f[1] * 1MB); $s.Close(); [IO.File]::SetLastWriteTime("$r\$($f[0])", $old)
  }
  foreach ($m in 'light', 'dark') {
    & "$PSScriptRoot\shot.ps1" -Exe $Exe -OutDir $new -Dpi 120 -Arguments "--practice $r --$m --free 4 --no-open" -Steps "key:116 sleep:2500 move:600,20 shot:$m-overview click:500,320 move:600,20 shot:$m-part" | Where-Object { $_ -notlike 'saved*' }
  }
  foreach ($name in @('light', 'dark' | ForEach-Object { $m = $_; 'overview', 'part', 'folders', 'files', 'clear', 'step', 'confirm', 'missing', 'about', 'done' | ForEach-Object { "$m-$_" } })) {
    $f = "$new\$name.png"; if (-not (Test-Path $f)) { Bad "no picture $name, the old one stays"; continue }
    $b = New-Object Drawing.Bitmap $f; $seen = @{}; for ($y = 60; $y -lt $b.Height - 5; $y += 7) { for ($x = 5; $x -lt $b.Width - 5; $x += 7) { $seen[$b.GetPixel($x, $y).ToArgb()] = 1 } }
    $same = $known[(Get-FileHash $f).Hash]; $known[(Get-FileHash $f).Hash] = $name
    if ($same) { $b.Dispose(); Bad "picture $name is the same as $same, the old one stays"; continue }
    $size = "$($b.Width) x $($b.Height)"; $ok = [math]::Abs($b.Width - 1235) -le 20 -and [math]::Abs($b.Height - 892) -le 20 -and $seen.Count -ge 25; $b.Dispose()
    if ($ok) { Copy-Item $f $OutDir -Force; "ok     $name" } else { Bad "picture $name is $size with $($seen.Count) colours, the old one stays" }
  }
} finally {
  foreach ($j in "$r\Users\me\go\pkg\mod\m@v1\way-out", "$r\Users\me\AppData\Local\Temp\link", "$r\Users\me\.gradle") { if (Test-Path $j) { [IO.Directory]::Delete($j, $false) } }
  cmd /c rmdir /s /q "\\?\$(Split-Path $r)"; if (Test-Path $new) { Remove-Item -Recurse $new }
}
exit $bad
