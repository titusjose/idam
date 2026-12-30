# The pictures in results/, of a made-up drive only: a real one would show its owner's folder names.
param([string]$Exe = (& "$PSScriptRoot\where.ps1" app))
$r = & "$PSScriptRoot\make-practice.ps1"
try { foreach ($m in 'light', 'dark') { & "$PSScriptRoot\shot.ps1" -Exe $Exe -OutDir ([IO.Path]::GetFullPath("$PSScriptRoot\..\results")) -Arguments "--practice $r --$m --no-open" -Steps "key:116 sleep:1500 shot:$m-folders key:9 key:9 shot:$m-clear click:300,316 shot:$m-step click:300,316 click:850,316 sleep:800 shot:$m-confirm key:27 key:112 shot:$m-about" } }
finally { foreach ($j in "$r\Users\me\go\pkg\mod\m@v1\way-out", "$r\Users\me\AppData\Local\Temp\link", "$r\Users\me\.gradle") { if (Test-Path $j) { [IO.Directory]::Delete($j, $false) } }; cmd /c rmdir /s /q "\\?\$(Split-Path $r)" }
