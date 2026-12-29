param(
    [Parameter(Mandatory = $true)][int]$ProcessId,
    [int]$Seconds = 30,
    [int]$IntervalMs = 1000
)

$cores = [Environment]::ProcessorCount
$proc = Get-Process -Id $ProcessId -ErrorAction Stop
$name = $proc.ProcessName
$prevCpu = $proc.TotalProcessorTime.TotalSeconds
$sw = [Diagnostics.Stopwatch]::StartNew()
$total = [Diagnostics.Stopwatch]::StartNew()
$samples = @()

Clear-Host
while ($total.Elapsed.TotalSeconds -lt $Seconds) {
    Start-Sleep -Milliseconds $IntervalMs
    $elapsed = $sw.Elapsed.TotalSeconds; $sw.Restart()
    try {
        $proc = Get-Process -Id $ProcessId -ErrorAction Stop
    } catch {
        Write-Host "`n$(Get-Date -Format 'HH:mm:ss')  PID $ProcessId ($name) exited."
        break
    }
    $cpu = $proc.TotalProcessorTime.TotalSeconds
    $pct1 = ($cpu - $prevCpu) / $elapsed * 100
    $prevCpu = $cpu
    $samples += $pct1
    $avg = ($samples | Measure-Object -Average).Average
    $max = ($samples | Measure-Object -Maximum).Maximum
    [Console]::SetCursorPosition(0, 0)
    "{0}  PID {1} ({2})  now {3:N2}% of 1 core ({4:N2}% of all {5})  avg {6:N2}%  max {7:N2}%  {8:N0}/{9}s   " -f `
        (Get-Date -Format 'HH:mm:ss'), $ProcessId, $name, $pct1, ($pct1 / $cores), `
        $cores, $avg, $max, $total.Elapsed.TotalSeconds, $Seconds
}

if ($samples.Count) {
    $avg = ($samples | Measure-Object -Average).Average
    $max = ($samples | Measure-Object -Maximum).Maximum
    Write-Host "`n$(Get-Date -Format 'HH:mm:ss')  Done: PID $ProcessId ($name), $($samples.Count) samples, avg {0:N2}% of 1 core, max {1:N2}%." -f $avg, $max
}
