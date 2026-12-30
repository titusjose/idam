# Packs the portable download: idam-VERSION-portable-x64.zip with the exe and the LICENSE, and the zip's SHA-256 beside it.
param([string]$Exe = (& "$PSScriptRoot\where.ps1" app), [string]$OutDir = (Split-Path $Exe))
$ErrorActionPreference = 'Stop'
$version = [regex]::Match([IO.File]::ReadAllText("$PSScriptRoot\..\core\about.blood"), 'VERSION: str = "([^"]+)"').Groups[1].Value
$name = "idam-$version-portable-x64.zip"; [void][IO.Directory]::CreateDirectory($OutDir); $zip = Join-Path $OutDir $name
Compress-Archive -LiteralPath $Exe, "$PSScriptRoot\..\LICENSE" -DestinationPath $zip -CompressionLevel Optimal -Force
# as sha256sum writes it, so that "sha256sum -c" can check it
[IO.File]::WriteAllText("$zip.sha256", "$((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLower()) *$name`n")
$zip
