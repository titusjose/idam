# Memory and CPU of a program and all its child processes, as JSON.
param([int]$RootPid, [int]$Seconds = 15)
$ErrorActionPreference = 'Stop'
$all = Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId, CreationDate
$tree = @($RootPid); $born = @{}; foreach ($p in $all) { $born[[int]$p.ProcessId] = $p.CreationDate }
do { $n = $tree.Count; foreach ($p in $all) { $id = [int]$p.ProcessId; $up = [int]$p.ParentProcessId; if ($tree -contains $up -and $tree -notcontains $id -and $born[$id] -ge $born[$up]) { $tree += $id } } } while ($tree.Count -gt $n)
function Read-Cpu { $s = 0.0; foreach ($i in $tree) { $p = Get-Process -Id $i -ErrorAction SilentlyContinue; if ($p) { $s += $p.TotalProcessorTime.TotalMilliseconds } }; $s }
$sw = [Diagnostics.Stopwatch]::StartNew(); $a = Read-Cpu; Start-Sleep -Seconds $Seconds; $b = Read-Cpu; $ms = $sw.Elapsed.TotalMilliseconds
$ws = 0; $priv = 0; $live = 0
foreach ($c in Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Property IDProcess, WorkingSetPrivate, PrivateBytes) { if ($tree -contains [int]$c.IDProcess) { $ws += $c.WorkingSetPrivate; $priv += $c.PrivateBytes; $live++ } }
$load = [math]::Round((Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'").PercentProcessorTime)
[pscustomobject]@{ computerLoadPct = $load; processes = $live; privateWorkingSetMB = [math]::Round($ws / 1MB, 1); privateBytesMB = [math]::Round($priv / 1MB, 1); cpuMsPerSecond = [math]::Round(($b - $a) / $ms * 1000, 2); seconds = $Seconds } | ConvertTo-Json -Compress
