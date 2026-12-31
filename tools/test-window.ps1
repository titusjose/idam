# The real window, in made-up drives only: stops a clearing midway, and draws every view at several display scales.
param([string]$Exe = (& "$PSScriptRoot\where.ps1" app), [string]$OutDir = (Join-Path (& "$PSScriptRoot\where.ps1" tmp) 'idam-shots'), [int]$Files = 30000)
$ErrorActionPreference = 'Stop'; $script:bad = 0
function Check($what, $ok) { if ($ok) { "ok    $what" } else { "WRONG $what"; $script:bad++ } }
function Remove-Practice($r) { foreach ($j in "$r\Users\me\go\pkg\mod\m@v1\way-out", "$r\Users\me\AppData\Local\Temp\link", "$r\Users\me\.gradle") { if (Test-Path $j) { [IO.Directory]::Delete($j, $false) } }; cmd /c rmdir /s /q "\\?\$(Split-Path $r)" }
# 1. a small drive with one large cache; Clear, agree, and Esc while it works
$base = Join-Path (& "$PSScriptRoot\where.ps1" tmp) ('practice-' + [guid]::NewGuid().ToString('N').Substring(0, 8)); $r = "$base\drive"; $cache = "$r\Users\me\AppData\Local\npm-cache"
try {
  [void][IO.Directory]::CreateDirectory("$cache\_cacache"); [IO.File]::WriteAllText("$r\.practice", ''); [IO.File]::WriteAllText("$cache\mine.txt", 'mine'); [void][IO.Directory]::CreateDirectory("$r\Users\me\Documents"); [IO.File]::WriteAllText("$r\Users\me\Documents\letter.txt", 'mine')
  $b = New-Object byte[] 2048; for ($i = 0; $i -lt $Files; $i++) { if ($i % 1000 -eq 0) { $d = "$cache\_cacache\$($i / 1000)"; [void][IO.Directory]::CreateDirectory($d) }; [IO.File]::WriteAllBytes("$d\$i", $b) }
  # to Clear space, press the step's button, wait for the check, Tab to the button that agrees, Enter, and Esc soon after
  $o = & "$PSScriptRoot\shot.ps1" -Exe $Exe -OutDir $OutDir -Arguments "--practice $r --light --no-open" -Steps 'key:116 sleep:3000 key:9 key:9 key:9 click:850,316 sleep:4000 shot:window-ask key:9 key:13 sleep:350 key:27 sleep:2500 shot:window-stopped key:27 key:116 sleep:2500 shot:window-after'
  $left = @([IO.Directory]::EnumerateFiles("$cache\_cacache", '*', 'AllDirectories')).Count
  Check "stopped midway: $($Files - $left) of $Files files went, $left stay" ($left -gt 0 -and $left -lt $Files)
  Check '  own files stay' ((Test-Path "$cache\mine.txt") -and (Test-Path "$r\Users\me\Documents\letter.txt"))
  Check '  the window goes on and closes by itself' ("$o" -match 'closed, exit code 0')
} finally { if (Test-Path $base) { cmd /c rmdir /s /q "\\?\$base" } }
# 2. every view, light and dark, at 100 to 250 %
$r = & "$PSScriptRoot\make-practice.ps1"
try {
  $sizes = @{}
  foreach ($mode in 'light', 'dark') { foreach ($dpi in 96, 120, 144, 192, 240) {
    $o = & "$PSScriptRoot\shot.ps1" -Exe $Exe -OutDir $OutDir -Dpi $dpi -Arguments "--practice $r --$mode --no-open" -Steps "key:116 sleep:1500 shot:$mode-$dpi-overview key:36 key:13 shot:$mode-$dpi-part key:27 key:9 key:36 shot:$mode-$dpi-folders key:9 draw:1 key:9 click:300,316 shot:$mode-$dpi-clear click:850,316 sleep:700 shot:$mode-$dpi-ask key:27 key:9 draw:1 key:112 shot:$mode-$dpi-about key:27"
    $sizes[$dpi] = [int](("$o" -split 'saved \S+ ')[1] -split ' ')[0]
    Check "$mode at $([math]::Round($dpi / 0.96)) %: window $($sizes[$dpi]) wide, pictures in $OutDir" (@($o | Where-Object { $_ -match '^saved' }).Count -eq 6 -and "$o" -match 'closed, exit code 0')
  } }
  Add-Type -AssemblyName System.Windows.Forms; $room = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Width
  Check "no window is wider than the screen: $($sizes[240])" ($sizes[240] -le [math]::Max($room, $sizes[96]) + 2)
  Check 'the scale does change' ($sizes[96] -lt $sizes[120] -and $sizes[120] -lt $sizes[144])
} finally { Remove-Practice $r }
"$script:bad wrong"; exit $script:bad
