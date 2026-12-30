# Where things are: app (idam.exe), scan (scan.exe) or tmp. As set by tools/env.sh, else build\ here.
param([Parameter(Mandatory)][ValidateSet('app', 'scan', 'tmp')][string]$What)
$build = [IO.Path]::GetFullPath("$PSScriptRoot\..\build")
switch ($What) {
  'app' { Join-Path $(if ($env:OUT) { $env:OUT } else { "$build\app" }) 'idam.exe' }
  'scan' { Join-Path $(if ($env:DEV) { $env:DEV } else { "$build\dev" }) 'scan.exe' }
  'tmp' { (Get-Item -LiteralPath ([IO.Path]::GetTempPath())).FullName.TrimEnd('\') }      # the long form: a short one such as USERNA~1 is not what a scan shows
}
