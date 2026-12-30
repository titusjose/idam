# Makes a made-up drive for tests: a folder that looks like one, with a file named .practice in it.
# Everything in it is new and worthless. Prints its path.
param([string]$Under = (& "$PSScriptRoot\where.ps1" tmp), [string]$Name = ('practice-' + [guid]::NewGuid().ToString('N').Substring(0, 8)))
$ErrorActionPreference = 'Stop'
$base = Join-Path $Under $Name; if (Test-Path $base) { throw "$base is there already" }; $r = "$base\drive"; $out = "$base\outside"
$old = (Get-Date).AddDays(-30); $script:n = 0
function Add-Dir($p) { [void][IO.Directory]::CreateDirectory("$r\$p") }
function Put($p, $kb = 1200, [switch]$Old) {
  $f = if ([IO.Path]::IsPathRooted($p)) { $p } else { "$r\$p" }; [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($f))
  $b = New-Object byte[] ($kb * 1024); $script:n++; (New-Object Random $script:n).NextBytes($b); [IO.File]::WriteAllBytes($f, $b)
  if ($Old) { [IO.File]::SetCreationTime($f, $script:old); [IO.File]::SetLastWriteTime($f, $script:old) } }
function Age($p) { foreach ($d in @(Get-ChildItem -LiteralPath "$r\$p" -Recurse -Directory -Force | Where-Object { -not ($_.Attributes -band 1024) } | ForEach-Object FullName) + "$r\$p") { [IO.Directory]::SetCreationTime($d, $old); [IO.Directory]::SetLastWriteTime($d, $old) } }
function Junction($p, $to) { [void](New-Item -ItemType Junction -Path "$r\$p" -Value $to) }
[void][IO.Directory]::CreateDirectory($r); [IO.File]::WriteAllText("$r\.practice", '')
Put "$out\precious.bin" 2000; Put "$out\sub\precious2.bin" 2000
$l = 'Users\me\AppData\Local'; $ro = 'Users\me\AppData\Roaming'
# temporary files: old ones go, new ones stay, also when only one thing inside is new
Put "$l\Temp\old\a.bin" -Old; Put "$l\Temp\old\deep\b.bin" -Old; Put "$l\Temp\old\deep\locked.bin" -Old; Put "$l\Temp\old\readonly.bin" -Old; [IO.File]::SetAttributes("$r\$l\Temp\old\readonly.bin", 'ReadOnly')
Age "$l\Temp\old"
Put "$l\Temp\mixed\old.bin" -Old; Put "$l\Temp\mixed\new.bin"; Put "$l\Temp\new.bin"; Put "$l\Temp\old-single.bin" -Old
Junction "$l\Temp\link" $out; Put 'tmp\my-own-work.bin' -Old; Put 'Windows\Temp\service.bin' -Old; Put 'Windows\Temp\today.bin'
# caches: only their known contents
Put "$l\npm-cache\_cacache\x\1.bin"; Put "$l\npm-cache\_npx\tool\run.js" 100; Put "$l\npm-cache\mine.txt" 5
Put 'work\app\npm-cache\_cacache\1.bin'; Add-Dir 'work\app\.git'; Put 'Users\me\Documents\npm-cache\_cacache\1.bin'
Put "$l\pip\cache\http\1.bin"; Put "$l\pip\cache\notes.txt" 5
Put "$l\uv\cache\archive-v0\p\only-here.bin"; Put "$l\uv\cache\archive-v0\p\shared.bin"; Add-Dir 'work\env'; [void](New-Item -ItemType HardLink -Path "$r\work\env\shared.bin" -Value "$r\$l\uv\cache\archive-v0\p\shared.bin")
Put 'Users\me\go\pkg\mod\m@v1\a.go'; [IO.File]::SetAttributes("$r\Users\me\go\pkg\mod\m@v1\a.go", 'ReadOnly'); Junction 'Users\me\go\pkg\mod\m@v1\way-out' $out; Put "$l\go-build\0a\x-d"; Put "$l\go-build\trim.txt" 1
Junction 'Users\me\.gradle' "$out\sub"; Put 'Users\me\.cargo\registry\src\c\lib.rs'; Put 'Users\me\.cargo\registry\index\i' 50; Put 'Users\me\.nuget\packages\lib\1.nupkg'
# a browser: cache goes, everything else stays
$c = "$l\BraveSoftware\Brave-Browser\User Data\Default"; Put "$c\Cache\Cache_Data\f_1"; Put "$c\Code Cache\js\1"; Put "$c\Service Worker\CacheStorage\s\1"; Put "$c\Login Data" 40; Put "$c\Bookmarks" 40; Put 'other\User Data\X\Cache\Cache_Data\1'
Put "$l\ms-playwright\chromium-1\chrome-win\x.bin"; Put "$l\ms-playwright\chromium-2\x.bin"; Put "$l\ms-playwright\mcp-profile\Cookies" 40
Copy-Item $env:SystemRoot\System32\PING.EXE "$r\$l\ms-playwright\chromium-1\chrome-win\shell.exe"; Copy-Item $env:SystemRoot\System32\PING.EXE "$out\brave.exe"
# one that changes between the check and the clearing, in names from several languages
$many = [string][char]0x0D07 + [char]0x0D1F + [char]0x0D02 + ' ' + [char]0x00FC + [char]0x6F22 + [char]::ConvertFromUtf32(0x1F4BE)
Put "$l\Yarn\Cache\v5\$many\$many.bin"; Put "$l\Yarn\Cache\v6\changed.bin"; Put "$l\Yarn\Cache\v6\swapped\1.bin"; Put "$l\Yarn\Cache\v6\plain.bin"
# dumps
Put "$l\CrashDumps\a.dmp"; Put "$l\CrashDumps\keep.txt" 5; Put 'Windows\Minidump\m.dmp'; Put 'ProgramData\Microsoft\Windows\WER\ReportQueue\r1\Report.wer'; Put 'Windows\MEMORY.DMP'; Put 'Windows\System32\important.dll'
# own files and disks: never a button
Put 'Users\me\Downloads\setup.exe'; Put 'Windows\SoftwareDistribution\Download\update.cab' 9000; Put 'wsl\ubuntu\ext4.vhdx'; Put 'Docker\docker_data.vhdx'; Put 'pagefile.sys'; Put 'hiberfil.sys'
# Recycle Bin: $I names what $R holds
function Bin($id, $was, $kb) { Put "`$Recycle.Bin\S-1-5-21-1\`$R$id.bin" $kb; $w = [Text.Encoding]::Unicode.GetBytes("$was`0"); $b = New-Object IO.BinaryWriter ([IO.File]::Create("$r\`$Recycle.Bin\S-1-5-21-1\`$I$id.bin")); $b.Write([long]2); $b.Write([long]($kb * 1024)); $b.Write((Get-Date).ToFileTime()); $b.Write([int]($was.Length + 1)); $b.Write($w); $b.Close() }
Bin 'AAAAAA' 'X:\Photos\blurred.jpg' 1500; Bin 'BBBBBB' 'X:\Old\report.docx' 300
# names that are hard to handle
$deep = "\\?\$r\Users\me\.espressif\dist\" + ((1..6 | ForEach-Object { 'd' * 60 }) -join '\'); [void][IO.Directory]::CreateDirectory($deep); [IO.File]::WriteAllBytes("$deep\deep.bin", (New-Object byte[] 1500000)); [IO.File]::WriteAllBytes("\\?\$r\Users\me\.espressif\dist\aux", (New-Object byte[] 5000)); [IO.File]::WriteAllBytes("\\?\$r\Users\me\.espressif\dist\dot.", (New-Object byte[] 5000))
$r
