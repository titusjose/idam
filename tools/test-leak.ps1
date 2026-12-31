# Does memory keep growing? Repeats the same things in one run of the real window and compares the middle
# of the run with its end. Reads only: a real drive is scanned; opening a step's check happens in a made-up drive.
#   -Drive D -Times 40     scans that drive again and again
#   -Times 300             scans a made-up drive, goes through all views, opens and closes About and a step
param([string]$Exe = (& "$PSScriptRoot\where.ps1" app), [string]$Drive = '', [int]$Times = 40)
$base = ''
if ($Drive) { $arguments = "$Drive --dark --no-open"; $round = 'key:116 wait memory'; $first = 'wait memory' }
else {
  $r = & "$PSScriptRoot\make-practice.ps1"; $base = Split-Path $r; $arguments = "--practice $r --dark --no-open"; $first = 'key:116 sleep:1500'
  $round = 'key:116 sleep:150 key:36 key:13 draw:1 key:27 key:9 key:36 key:13 key:8 key:9 draw:1 key:9 draw:1 click:850,316 sleep:300 draw:1 key:27 draw:1 key:9 draw:1 key:112 draw:1 key:9 key:13 draw:1 key:27 key:9 draw:1 memory'
}
try { $out = @(& "$PSScriptRoot\shot.ps1" -Exe $Exe -Arguments $arguments -Steps "$first $((@($round) * $Times) -join ' ')") }
finally {
  if ($base) {
    foreach ($j in "$r\Users\me\go\pkg\mod\m@v1\way-out", "$r\Users\me\AppData\Local\Temp\link", "$r\Users\me\.gradle") { if (Test-Path $j) { [IO.Directory]::Delete($j, $false) } }
    cmd /c rmdir /s /q "\\?\$base"
  }
}
$n = @($out | Where-Object { $_ -match '^memory: ([\d.]+) MB working set, ([\d.]+) MB private, ([\d.]+) MB highest working set, (\d+) threads, (\d+) handles, (\d+) drawing and (\d+) window' } | ForEach-Object { , @([double]$matches[1], [double]$matches[2], [double]$matches[3], [int]$matches[5], [int]$matches[6], [int]$matches[7]) })
$k = [int][math]::Floor($n.Count / 5); function Mid($part, $i) { $s = @($part | ForEach-Object { $_[$i] } | Sort-Object); $s[$s.Count -shr 1] }
"$($n.Count) rounds; median of each fifth of the run"
'   private MB  working set MB  highest MB  handles  drawing objects  window objects'
for ($f = 0; $f -lt 5; $f++) { $p = $n[($f * $k)..(($f + 1) * $k - 1)]; '{0,13} {1,15} {2,11} {3,8} {4,16} {5,15}' -f (Mid $p 1), (Mid $p 0), (Mid $p 2), (Mid $p 3), (Mid $p 4), (Mid $p 5) }
$out | Select-Object -Last 2
