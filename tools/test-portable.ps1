# Checks the download: packs it, compares the checksum, unzips it elsewhere, scans a made-up folder from there, and
# looks for anything the app left behind: beside itself, in the settings folders, in the registry.
param([string]$Exe = (& "$PSScriptRoot\where.ps1" app), [string]$OutDir = (Split-Path $Exe))
$ErrorActionPreference = 'Stop'; $script:bad = 0
function Check($what, $good) { if ($good) { "ok     $what" } else { "WRONG  $what"; $script:bad++ } }
function Traces { # everything with the app's name where programs keep settings
  foreach ($d in $env:APPDATA, $env:LOCALAPPDATA, "$env:LOCALAPPDATA\..\LocalLow", $env:ProgramData, "$env:USERPROFILE", "$env:APPDATA\TITUSLabs", "$env:LOCALAPPDATA\TITUSLabs") { Get-ChildItem -LiteralPath $d -Force -ErrorAction SilentlyContinue | Where-Object Name -match '^\.?(idam|tituslabs)' | ForEach-Object FullName }
  foreach ($k in 'HKCU:\Software', 'HKLM:\Software', 'HKCU:\Software\TITUSLabs', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall') { Get-ChildItem -LiteralPath $k -ErrorAction SilentlyContinue | Where-Object PSChildName -match '^(idam|tituslabs)' | ForEach-Object Name }
  foreach ($k in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run') { (Get-Item -LiteralPath $k -ErrorAction SilentlyContinue).Property | Where-Object { $_ -match '^(idam|tituslabs)' } }
}
$zip = & "$PSScriptRoot\pack.ps1" -Exe $Exe -OutDir $OutDir
$work = Join-Path (& "$PSScriptRoot\where.ps1" tmp) "idam-portable-$PID"; $to = "$work\some other folder"; $drive = "$work\drive"
[void][IO.Directory]::CreateDirectory("$drive\files"); [IO.File]::WriteAllText("$drive\.practice", ''); [IO.File]::WriteAllBytes("$drive\files\a.bin", (New-Object byte[] 3000000))
try {
  $said = [IO.File]::ReadAllText("$zip.sha256").Trim() -split ' \*'
  Check "checksum of $($said[1])" ($said[0] -eq (Get-FileHash -LiteralPath $zip).Hash -and $said[1] -eq (Split-Path $zip -Leaf))
  Expand-Archive -LiteralPath $zip -DestinationPath $to
  $state = { (Get-ChildItem -LiteralPath $to -Recurse -Force | Sort-Object FullName | ForEach-Object { "$($_.Name) $((Get-FileHash -LiteralPath $_.FullName).Hash)" }) -join '; ' }
  Check 'holds idam.exe and LICENSE, nothing else' ((((Get-ChildItem -LiteralPath $to -Recurse -Force).Name | Sort-Object) -join ' ') -eq 'idam.exe LICENSE')
  Check 'the exe in it is the one that was built' ((Get-FileHash -LiteralPath "$to\idam.exe").Hash -eq (Get-FileHash -LiteralPath $Exe).Hash)
  $files = & $state; $traces = @(Traces) -join '; '
  $ran = & "$PSScriptRoot\shot.ps1" -Exe "$to\idam.exe" -OutDir "$work\shots" -Arguments "--practice `"$drive`" --no-open" -Steps 'key:116 wait key:9 key:9 key:112 sleep:200 shot:about'
  Check 'starts from another folder, scans and closes' ("$ran" -match 'exit code 0' -and (Test-Path "$work\shots\about.png"))
  Check 'leaves nothing beside itself' ((& $state) -eq $files)
  Check "leaves no settings: $(if ($traces) { "there before: $traces" } else { 'none' })" ((@(Traces) -join '; ') -eq $traces)
} finally { Remove-Item -LiteralPath $work -Recurse -Force }
"$([math]::Ceiling((Get-Item $zip).Length / 1024)) KB, $script:bad wrong"; exit $script:bad
