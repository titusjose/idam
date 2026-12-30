# Makes a folder with links, hard links, a locked folder and odd files, scans it, compares with what is
# known, and removes it again. Only touches its own new folder.
param([string]$Scan = (& "$PSScriptRoot\where.ps1" scan), [string]$Under = (& "$PSScriptRoot\where.ps1" tmp))
$ErrorActionPreference = 'Stop'
$base = Join-Path $Under ('disk-test-' + [guid]::NewGuid().ToString('N').Substring(0, 8)); $in = "$base\in"; $out = "$base\out"; $me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$script:bad = 0; function Check($what, $ok) { if ($ok) { "ok    $what" } else { "WRONG $what"; $script:bad++ } }
function New-Bytes($path, $n, $random = $true) { $b = New-Object byte[] $n; if ($random) { (New-Object Random 7).NextBytes($b) }; [IO.File]::WriteAllBytes($path, $b) }
function Read-Scan { $j = & $Scan $in 0 4 | Out-String | ConvertFrom-Json; $script:folder = @{}; foreach ($l in $j.list) { $script:folder[$l[4]] = $l }; $j }
[void](New-Item -ItemType Directory "$in\plain", "$in\hard\a", "$in\hard\b", "$in\links", "$in\locked", "$in\packed", "$in\odd", $out)
try {
  New-Bytes "$in\plain\big.bin" 1000000; New-Bytes "$in\plain\tiny.txt" 10; [void](New-Item -ItemType File "$in\plain\empty.txt")
  New-Bytes "$in\hard\a\one.bin" 3000000; [void](New-Item -ItemType HardLink -Path "$in\hard\a\two.bin" -Value "$in\hard\a\one.bin"); [void](New-Item -ItemType HardLink -Path "$in\hard\b\three.bin" -Value "$in\hard\a\one.bin")
  New-Bytes "$out\outside.bin" 7000000; New-Item -ItemType HardLink -Path "$in\hard\b\half-outside.bin" -Value "$out\outside.bin" | Out-Null
  [void](New-Item -ItemType Junction -Path "$in\links\away" -Value $out); [void](New-Item -ItemType Junction -Path "$in\links\loop" -Value $in); $links = 2
  try { [void](New-Item -ItemType SymbolicLink -Path "$in\links\folder-link" -Value $out); [void](New-Item -ItemType SymbolicLink -Path "$in\links\file-link" -Value "$out\outside.bin"); $links = 4 } catch { '      symbolic links need Developer Mode or an administrator here: junctions only' }
  New-Bytes "$in\locked\hidden.bin" 2000000; icacls "$in\locked" /deny "${me}:(RD)" | Out-Null
  New-Bytes "$in\packed\ntfs.bin" 4000000 $false; compact /c "$in\packed\ntfs.bin" | Out-Null
  [IO.File]::WriteAllText("$in\packed\xpress.txt", ('the same words again ' * 200000)); compact /c /exe:xpress4k "$in\packed\xpress.txt" | Out-Null
  # this kind of compression does nothing on some disks (GitHub's); then the file takes its full size, and must count so
  $full = 0; if ((compact "$in\packed\xpress.txt" | Out-String) -match '=\s*1[.,]0\s') { $full = 4202496; '      this disk does not take XPRESS compression: xpress.txt has to count in full' }
  [IO.File]::WriteAllBytes("$in\packed\sparse.bin", (New-Object byte[] 1)); fsutil sparse setflag "$in\packed\sparse.bin" | Out-Null; $f = [IO.File]::OpenWrite("$in\packed\sparse.bin"); $f.SetLength(50MB); $f.Close()
  $long = "\\?\$in\odd\" + ((1..6 | ForEach-Object { 'a' * 60 }) -join '\'); [void][IO.Directory]::CreateDirectory($long); [IO.File]::WriteAllBytes("$long\deep.bin", (New-Object byte[] 500000))
  $name = [string][char]0x0D2E + [char]0x0D32 + ' ' + [char]::ConvertFromUtf32(0x1F4BE); [void](New-Item -ItemType Directory "$in\odd\$name"); New-Bytes "$in\odd\$name\x.bin" 100000
  $j = Read-Scan; $c = 4096; function Clusters($n) { [math]::Ceiling($n / $c) * $c }; function Own($p) { $folder["$in\$p"][2] }
  $slack = 16384          # a folder's own list of names
  Check "plain files: $(Own 'plain') bytes" ([math]::Abs((Own 'plain') - (Clusters 1000000)) -le $slack)
  Check "three names of one file count once: $($folder["$in\hard"][0]) bytes" ([math]::Abs($folder["$in\hard"][0] - (Clusters 3000000) - (Clusters 7000000)) -le $slack -and $j.again -eq 2)
  Check "$($j.links) of $links links seen, none followed: $($folder["$in\links"][0]) bytes" ($j.links -eq $links -and $folder["$in\links"][0] -le $slack)
  # an administrator's shell may read everything (GitHub's does); then the folder has to be counted instead
  $open = $false; try { $open = [IO.Directory]::GetFiles("$in\locked").Count -eq 1 } catch { }
  if ($open) { Check 'the locked folder is open to this administrator, and counted' ($j.skippedCount -eq 0 -and [math]::Abs((Own 'locked') - (Clusters 2000000)) -le $slack) }
  else { Check 'the locked folder is reported and not guessed' ($j.skippedCount -eq 1 -and $j.skipped[0][1] -eq "$in\locked" -and $j.skipped[0][0] -eq 5) }
  Check "compressed and sparse files count what they take: $(Own 'packed') of 58,200,000 bytes" ((Own 'packed') -lt 1000000 + $full -and (Own 'packed') -gt $full)
  Check 'paths over 260 characters' (@($folder.Keys | Where-Object { $_.Length -gt 380 }).Count -ge 1 -and $folder["$in\odd"][0] -ge 600000)
  Check 'names in other scripts' ($j.big | Where-Object { $_[1].EndsWith('x.bin') })
  $parts = ($folder.Values | ForEach-Object { $_[2] } | Measure-Object -Sum).Sum; Check "folders add up to the total: $($j.bytes)" ($parts -eq $j.bytes -and $folder[$in][0] -eq $j.bytes)
  $k = & "$PSScriptRoot\check-size.ps1" $in | ConvertFrom-Json; Check "the independent count agrees: $($k.bytes) bytes, $($k.files) files" ($k.bytes -eq $j.bytes -and $k.again -eq $j.again)
} finally {
  # links go first, as links, so that nothing they point to is touched
  icacls "$in\locked" /remove:d $me | Out-Null
  foreach ($l in 'away', 'loop', 'folder-link') { if (Test-Path "$in\links\$l") { [IO.Directory]::Delete("$in\links\$l", $false) } }
  if (Test-Path "$in\links\file-link") { [IO.File]::Delete("$in\links\file-link") }
  if ((Test-Path "$out\outside.bin")) { cmd /c rmdir /s /q "\\?\$base" }
}
Check 'cleaned up' (-not (Test-Path $base)); "$script:bad wrong"; exit $script:bad
