# Clears everything that has a button, in a made-up drive full of traps, and compares every file before
# and after. Touches nothing but its own new folder.
param([string]$Scan = (& "$PSScriptRoot\where.ps1" scan), [int]$Part = 0)
$ErrorActionPreference = 'Stop'; $script:bad = 0
if (-not $Part) {          # three made-up drives side by side
  $jobs = 1..3 | ForEach-Object { Start-Job { param($f, $s, $n) & powershell -NoProfile -ExecutionPolicy Bypass -File $f -Scan $s -Part $n 2>$null; "exit $LASTEXITCODE" } -ArgumentList $PSCommandPath, $Scan, $_ }
  $text = $jobs | ForEach-Object { $_ | Wait-Job | Receive-Job -ErrorAction SilentlyContinue }; $jobs | Remove-Job; $text; $good = @($text | Where-Object { $_ -eq 'exit 0' }).Count; "$good of 3 parts are right"; exit (3 - $good)
}
function Check($what, $ok) { if ($ok) { "ok    $what" } else { "WRONG $what"; $script:bad++ } }
$r = & "$PSScriptRoot\make-practice.ps1"; $base = Split-Path $r; $out = "$base\outside"; $l = "$r\Users\me\AppData\Local"
function Files { $h = @{}; foreach ($p in (cmd /c "dir /s /b /a-d `"\\?\$base`"")) { if ($p -match "way-out|\\Temp\\link|\.gradle") { continue }; $h[$p.Replace("\\?\$base\", '').Replace("$base\", '')] = 1 }; $h }
function Act($verb, $title, $wait) { $a = @($verb, $r, $title); if ($wait) { $a += $wait }; & $Scan @a | ConvertFrom-Json }
# Checks, does $change 2 seconds later, and clears 6 seconds after the check. "late" when the clearing did not wait for the change.
function Act-While($title, [scriptblock]$change) {
  $i = New-Object Diagnostics.ProcessStartInfo $Scan, "--clear `"$r`" `"$title`" 6"; $i.UseShellExecute = $false; $i.RedirectStandardOutput = $true; $i.CreateNoWindow = $true; $i.StandardOutputEncoding = [Text.Encoding]::UTF8
  $q = [Diagnostics.Process]::Start($i); $read = $q.StandardOutput.ReadToEndAsync(); Start-Sleep -Seconds 2; & $change; $script:late = $q.HasExited; $q.WaitForExit(); $read.Result | ConvertFrom-Json }
function Clear-Step($title, [string[]]$gone, $why, $wait) {      # exactly these files must disappear, no more and no less
  $a = Files; $script:o = Act '--clear' $title $wait; $b = Files
  $went = @($a.Keys | Where-Object { -not $b[$_] } | Sort-Object); $want = @($gone | ForEach-Object { "drive\$_" } | Sort-Object)
  Check "$title`: $why ($($went.Count) files, $([math]::Round($o.cleared / 1MB, 1)) MB)" ((($went -join '|') -eq ($want -join '|')) -and $o.done)
  if (($went -join '|') -ne ($want -join '|')) { "      went: $($went -join ', ')"; "      want: $($want -join ', ')" } }
$u = 'Users\me\AppData\Local'; $hold = $null; $brave = $null; $shell = $null
try {
  if ($Part -eq 1) {
  $a = Files; foreach ($t in (& $Scan --check $r | ConvertFrom-Json)) { [void](Act '--check' $t[0]) }; $b = Files; Check "a check removes nothing ($($a.Count) files)" ($a.Count -eq $b.Count)
  $s = @{}; foreach ($t in (& $Scan --check $r | ConvertFrom-Json)) { $s[$t[0]] = $t[2] }
  Check 'no button for Downloads, page file, Docker and Linux disks' (-not ($s['Downloads'] + $s['Page file'] + $s['Docker disk'] + $s['WSL disk']) -and $s.ContainsKey('Docker disk') -and $s.ContainsKey('WSL disk') -and $s.ContainsKey('Downloads') -and $s.ContainsKey('Page file'))
  $free = (& $Scan --check $r 'Downloads' | ConvertFrom-Json).why; Check "and a reason instead: $free" ([bool]$free)
  # temporary files, with one held open and one that comes up between check and clearing
  $hold = [IO.File]::Open("$l\Temp\old\deep\locked.bin", 'Open', 'Read', 'Read')
  $p = Act '--check' 'Temporary files'; Check "who uses a file is named: $($p.notes)" ("$($p.notes)" -match 'powershell')
  Clear-Step 'Temporary files' "$u\Temp\old\a.bin", "$u\Temp\old\deep\b.bin", "$u\Temp\old\readonly.bin", "$u\Temp\old-single.bin", 'Windows\Temp\service.bin' 'only old ones; new, mixed, held open and own ones stay'
  Check "  the one held open is counted as left: $($o.left)" ($o.left -ge 1); $hold.Close(); $hold = $null
  Check '  nothing behind a link was touched' ((Test-Path "$out\precious.bin") -and (Test-Path "$out\sub\precious2.bin") -and (Test-Path "$l\Temp\link"))
  Check '  own \tmp folder is named and stays' ($p.items | Where-Object { $_[0] -eq "$r\tmp" -and $_[3] })
  }
  if ($Part -eq 2) {
  $a = Files; $o = Act-While 'npm cache' { [IO.File]::WriteAllBytes("$l\npm-cache\_cacache\x\late.bin", (New-Object byte[] 90000)) }; Check 'the change came between check and clearing' (-not $late); $b = Files; $went = @($a.Keys | Where-Object { -not $b[$_] })
  Check "npm cache: only _cacache; npx tools, own notes, a project and Documents stay ($($went -join ', '))" ($went.Count -eq 1 -and $went[0] -eq "drive\$u\npm-cache\_cacache\x\1.bin")
  Check '  what came up after the check stays' (Test-Path "$l\npm-cache\_cacache\x\late.bin")
  # between the check and the clearing: one file is written to, and one folder becomes a link to somewhere else
  $many = [string][char]0x0D07 + [char]0x0D1F + [char]0x0D02 + ' ' + [char]0x00FC + [char]0x6F22 + [char]::ConvertFromUtf32(0x1F4BE); $y = "$l\Yarn\Cache"
  $o = Act-While 'Yarn cache' { [IO.File]::AppendAllText("$y\v6\changed.bin", 'new'); [IO.Directory]::Move("$y\v6\swapped", "$out\moved"); cmd /c mklink /j "$y\v6\swapped" "$out\sub" | Out-Null }; Check 'the changes came between check and clearing' (-not $late)
  Check 'Yarn cache: names from other languages go' (-not (Test-Path -LiteralPath "$y\v5"))
  Check '  what was written to after the check stays' ((Test-Path "$y\v6\changed.bin") -and -not (Test-Path "$y\v6\plain.bin"))
  Check '  a folder that became a link after the check: nothing behind it goes' ((Test-Path "$out\sub\precious2.bin") -and (Test-Path "$out\moved\1.bin"))
  Clear-Step 'pip cache' "$u\pip\cache\http\1.bin" 'own notes stay'
  $p = Act '--check' 'uv cache'; Clear-Step 'uv cache' "$u\uv\cache\archive-v0\p\only-here.bin", "$u\uv\cache\archive-v0\p\shared.bin" 'the name in the cache goes'
  Check "  the environment keeps its file, and its space is not claimed: $($p.size) announced, $($o.cleared) cleared" ((Get-Item "$r\work\env\shared.bin").Length -eq 1228800 -and $p.size -eq 1228800 -and $o.cleared -eq 1228800)
  Clear-Step 'Go modules' 'Users\me\go\pkg\mod\m@v1\a.go', "$u\go-build\0a\x-d" 'read-only files too'
  Check '  a link inside is removed as a link, what it points to stays' ((Test-Path "$out\precious.bin") -and (Test-Path "$out\sub\precious2.bin") -and -not (Test-Path "$r\Users\me\go\pkg\mod\m@v1\way-out"))
  Clear-Step 'Rust crates' 'Users\me\.cargo\registry\src\c\lib.rs' 'the index stays'
  Clear-Step 'PlatformIO and ESP-IDF downloads' ('Users\me\.espressif\dist\' + ((1..6 | ForEach-Object { 'd' * 60 }) -join '\') + '\deep.bin'), 'Users\me\.espressif\dist\aux', 'Users\me\.espressif\dist\dot.' 'long and odd names'
  $running = @(Get-Process dotnet, devenv, MSBuild -ErrorAction SilentlyContinue).Count
  if ($running) { $o = Act '--clear' 'NuGet packages'; Check "NuGet packages: stays, because $($o.close -join ' and ') runs here" ($o.cleared -eq 0 -and $o.close.Count) } else { Clear-Step 'NuGet packages' 'Users\me\.nuget\packages\lib\1.nupkg' 'all of it' }
  }
  if ($Part -eq 3) {
  # programs that are running
  $brave = Start-Process "$out\brave.exe" '-n 100 127.0.0.1' -PassThru -WindowStyle Hidden; Start-Sleep -Milliseconds 300
  $a = Files; $o = Act '--clear' 'Browser caches'; $b = Files; Check "Browser caches: nothing goes while Brave is open ($($o.close))" ($a.Count -eq $b.Count -and $o.close -contains 'Brave' -and $o.cleared -eq 0)
  Stop-Process -Id $brave.Id; $brave.WaitForExit(); $brave = $null
  if (@(Get-Process brave -ErrorAction SilentlyContinue).Count) { '      your own Brave is running, so the second half is not tested here' } else { Clear-Step 'Browser caches' "$u\BraveSoftware\Brave-Browser\User Data\Default\Cache\Cache_Data\f_1", "$u\BraveSoftware\Brave-Browser\User Data\Default\Code Cache\js\1" 'cache only; bookmarks, passwords, offline data and unknown browsers stay' }
  $shell = Start-Process "$l\ms-playwright\chromium-1\chrome-win\shell.exe" '-n 100 127.0.0.1' -PassThru -WindowStyle Hidden; Start-Sleep -Milliseconds 300
  Clear-Step 'Test browsers' "$u\ms-playwright\chromium-2\x.bin" 'the one that runs stays, and so does the profile'
  Stop-Process -Id $shell.Id; $shell.WaitForExit(); $shell = $null
  Clear-Step 'Crash dumps' "$u\CrashDumps\a.dmp", 'Windows\Minidump\m.dmp', 'ProgramData\Microsoft\Windows\WER\ReportQueue\r1\Report.wer' 'dumps only'
  Check '  the report folder itself stays' (Test-Path "$r\ProgramData\Microsoft\Windows\WER\ReportQueue")
  Clear-Step 'Windows crash dump' 'Windows\MEMORY.DMP' 'that file only'
  $p = Act '--check' 'Recycle Bin'; Check "Recycle Bin lists what was deleted: $(($p.items | ForEach-Object { $_[0] }) -join ', ')" ($p.items.Count -eq 2 -and $p.items[0][0] -eq 'X:\Photos\blurred.jpg')
  Clear-Step 'Recycle Bin' ('AAAAAA', 'BBBBBB' | ForEach-Object { "`$Recycle.Bin\S-1-5-21-1\`$I$_.bin"; "`$Recycle.Bin\S-1-5-21-1\`$R$_.bin" }) 'all of it'
  Clear-Step 'Hibernation file' 'hiberfil.sys' 'here only the made-up file'
  }
  if ($Part -eq 1) {
  # what must be refused
  cmd /c "`"$Scan`" --clear `"$out`" `"npm cache`" 2>nul"; Check 'a folder without .practice is refused' ($LASTEXITCODE -eq 2)
  $n = 0; foreach ($x in @('0 0 5', '1 0 5', '1 9 5', '99 0 5', '1 1 0', '1 1 99999999999999999999', 'x y z')) { & $Scan --admin @($x -split ' ') $r; if ($LASTEXITCODE -ne 3) { $n++ } }; Check 'the administrator part refuses everything but its own fixed places' ($n -eq 0)
  Check 'the system folder is untouched' (Test-Path "$r\Windows\System32\important.dll")
  }
} finally {
  if ($hold) { $hold.Close() }; foreach ($q in $brave, $shell) { if ($q) { Stop-Process -Id $q.Id -ErrorAction SilentlyContinue } }
  foreach ($j in "$r\Users\me\go\pkg\mod\m@v1\way-out", "$l\Temp\link", "$r\Users\me\.gradle") { if (Test-Path $j) { [IO.Directory]::Delete($j, $false) } }; cmd /c rmdir /s /q "\\?\$base"
}
Check 'cleaned up' (-not (Test-Path $base))
"$script:bad wrong"; exit $script:bad
