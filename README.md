# Rival Web Driver

Unofficial WebHID configurator for SteelSeries Rival 105 and Rival 3.

Live: https://rival-web-driver.vercel.app

## Tabs

- **Device** — detection only. Identifies exact model by VID/PID, opens the HID
  device, and dumps HID collections/report IDs.
- **Warmup Daemon** — port of the private warmup_daemon behavior. Configurable
  schedule (work days + time ranges, saved in localStorage; defaults Mon-Fri
  09:00-14:00 and 14:10-19:00) with Start/Stop. Inside the schedule it cycles
  the 9 iLiFE member colors, 2 seconds each (1 second hold, 1 second fade,
  20 ms steps, matching warmup_mode.py). Outside
  the schedule, and on stop, the LED is set to off. An "Ignore schedule"
  toggle allows test runs at any time.

Daemon color writes are live only: no save command is sent, so nothing is
written to onboard memory and replugging restores the saved lighting. The tab
must stay open (and preferably visible) while the daemon runs.

Supported:
- Rival 105 — 1038:1814 (single LED color write, 0x05 0x00 R G B)
- Rival 3 — 1038:1824 (all-zones color write, 0x05 0x00 0x00 R G B brightness)
- Rival 3 firmware v0.37.0.0 — 1038:184C

Requirements: desktop Chrome or Edge, USB cable connection. Android 16 and
Bluetooth are not supported for WebHID configuration.

Backend protocol reference: rivalcfg 4.17.0. UI direction inspired by ATK HUB
connect-device flow; no ATK assets or code used.

Not affiliated with SteelSeries or ATK.

## Monitoring CPU usage (PowerShell)

The daemon ticks every 20 ms, writes HID only when the color changes (fade
phase only, nothing during hold or outside schedule), and updates the DOM
only when displayed values change. Expected cost is well under 1% of one
core.

PowerShell cannot see which Chrome renderer process belongs to which tab:
command lines show the process type (`renderer`, `gpu-process`, etc.) but not
the tab title or URL. Two ways to pinpoint the driver tab:

1. Chrome's own Task Manager (Shift+Esc) lists tabs by title with CPU and
   PID. That is the only direct per-tab view.
2. Run the driver in a dedicated Chrome profile, so every process of that
   instance belongs to the driver alone:

   ```powershell
   & "$env:ProgramFiles\Google\Chrome\Application\chrome.exe" `
       --user-data-dir="$env:TEMP\rival-driver-profile" `
       --app=https://rival-web-driver.vercel.app
   ```

   The monitor script below auto-detects that profile (command line contains
   `rival-driver-profile`) and then measures only those processes. Without
   it, the script labels process types and reports all-Chrome and
   renderer-only totals; compare daemon stopped vs running, the difference
   is the daemon cost.

To monitor one known PID (for example the driver tab's renderer PID from
Chrome Shift+Esc) for N seconds, use `monitor-cpu.ps1` in this repo:

```powershell
.\monitor-cpu.ps1 -ProcessId 12345 -Seconds 30
```

No `-ExecutionPolicy Bypass` needed. If the file was downloaded (not cloned)
and PowerShell refuses it as untrusted, remove the Mark-of-the-Web once with
`Unblock-File .\monitor-cpu.ps1`, then run it directly as above.

Paste the whole block below into PowerShell to monitor Chrome as a whole;
it updates in place every second, Ctrl+C to stop:

```powershell
$cores = [Environment]::ProcessorCount
function Snap {
    $procs = Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" `
        -ErrorAction SilentlyContinue
    $dedicated = @($procs | Where-Object { $_.CommandLine -like '*rival-driver-profile*' })
    $use = if ($dedicated.Count) { $dedicated } else { $procs }
    $h = @{}
    foreach ($p in $use) {
        $type = if ($p.CommandLine -match '--type=([a-z-]+)') { $Matches[1] } else { 'browser' }
        try {
            $cpu = (Get-Process -Id $p.ProcessId -ErrorAction Stop).TotalProcessorTime.TotalSeconds
            $h[$p.ProcessId] = [pscustomobject]@{ Cpu = $cpu; Type = $type }
        } catch {}
    }
    [pscustomobject]@{ Map = $h; Dedicated = [bool]$dedicated.Count }
}
$prev = Snap
$sw = [Diagnostics.Stopwatch]::StartNew()
while ($true) {
    Start-Sleep -Milliseconds 1000
    $elapsed = $sw.Elapsed.TotalSeconds; $sw.Restart()
    $cur = Snap
    $rows = foreach ($id in $cur.Map.Keys) {
        if ($prev.Map.ContainsKey($id)) {
            [pscustomobject]@{
                Pid = $id; Type = $cur.Map[$id].Type
                Cpu1Core = ($cur.Map[$id].Cpu - $prev.Map[$id].Cpu) / $elapsed * 100
            }
        }
    }
    $prev = $cur
    $total = ($rows | Measure-Object Cpu1Core -Sum).Sum
    $renderers = ($rows | Where-Object Type -eq 'renderer' |
        Measure-Object Cpu1Core -Sum).Sum
    $scope = if ($cur.Dedicated) { 'dedicated driver profile' } else { 'all Chrome' }
    $top = $rows | Sort-Object Cpu1Core -Descending | Select-Object -First 1
    $line = "{0}  [{1}] total {2:N2}% of 1 core ({3:N2}% of all {4} cores), renderers {5:N2}%, procs {6}, top PID {7} {8} {9:N2}%   " -f `
        (Get-Date -Format 'HH:mm:ss'), $scope, $total, ($total / $cores), $cores, $renderers, $cur.Map.Count, $top.Pid, $top.Type, $top.Cpu1Core
    Write-Host ("`r" + $line) -NoNewline
}
```
