# Checks that the exe's file properties, core/about.blood, LICENSE and the window's title agree on name, version and maker.
param([string]$Exe = (& "$PSScriptRoot\where.ps1" app))
$about = [IO.File]::ReadAllText("$PSScriptRoot\..\core\about.blood")
$say = @{}; foreach ($m in [regex]::Matches($about, 'pub const (\w+): str = "([^"]*)"')) { $say[$m.Groups[1].Value] = $m.Groups[2].Value }
$v = (Get-Item $Exe).VersionInfo; $bad = 0
function Same($what, $is, $should) { if ($is -ceq $should) { "ok     $what`: $is" } else { "WRONG  $what`: '$is' instead of '$should'"; $script:bad++ } }
Same 'product' $v.ProductName $say.NAME
Same 'description' $v.FileDescription $say.NAME
Same 'company' $v.CompanyName $say.MAKER
Same 'copyright' $v.LegalCopyright $say.COPYRIGHT
Same 'version' ($v.ProductVersion -replace '^(\d+\.\d+\.\d+)\.0$', '$1') $say.VERSION
$read = { param($f) [IO.File]::ReadAllText("$PSScriptRoot\..\$f") }
Same 'home page in the README' ((& $read 'README.md') -match "\[Home page\]\($([regex]::Escape($say.HOME))\)") $true
$repo = @('README.md', 'docs\index.html', 'docs\guide.html', 'docs\faq.html' | ForEach-Object { [regex]::Matches((& $read $_), 'https://[^\s"<>()]+?(?=/(releases|blob|issues)/?|">Source)') } | ForEach-Object Value | Sort-Object -Unique)
Same 'one address of the repository' $repo.Count 1
foreach ($f in 'index', 'guide', 'faq') { Same "version on $f.html" ([regex]::Match((& $read "docs\$f.html"), 'data-fill="version">([^<]*)').Groups[1].Value) $say.VERSION }
foreach ($f in 'index', 'guide') { Same "download on $f.html" ([regex]::Match((& $read "docs\$f.html"), '/releases/download/([^"]*)').Groups[1].Value) "v$($say.VERSION)/idam-$($say.VERSION)-portable-x64.zip" }
Same 'version in CHANGELOG.md' ([regex]::Match((& $read 'CHANGELOG.md'), '(?m)^## (\S+)').Groups[1].Value) $say.VERSION
$flat = { param($s) ($s -replace '\\"', '"' -replace '\s+', ' ').Trim() }
$file = & $flat ([IO.File]::ReadAllText("$PSScriptRoot\..\LICENSE"))
$shown = "MIT License $($say.COPYRIGHT) " + (([regex]::Matches($about.Substring($about.IndexOf('fn license()')), '(?m)^\s+\[?"((?:[^"\\]|\\.)*)"[,\]]') | ForEach-Object { & $flat $_.Groups[1].Value }) -join ' ')
Same 'license is the same text' ($shown -ceq $file) $true
$p = Start-Process $Exe -PassThru; [void]$p.WaitForInputIdle(10000); Start-Sleep -Milliseconds 500; $p.Refresh()
Same 'window title' $p.MainWindowTitle $say.NAME
[void]$p.CloseMainWindow(); if (-not $p.WaitForExit(5000)) { $p.Kill() }
"$bad wrong"; exit $bad
