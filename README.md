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
core. To verify on Windows, paste this whole block into PowerShell; it
updates in place every second, Ctrl+C to stop. It measures all Chrome
processes together (PowerShell cannot see per-tab CPU; use Chrome's Shift+Esc
Task Manager for that). Compare the total with the daemon stopped vs running;
the difference is the daemon cost.

```powershell
$cores = [Environment]::ProcessorCount
function Snap {
    $h = @{}
    Get-Process chrome -ErrorAction SilentlyContinue | ForEach-Object {
        try { $h[$_.Id] = $_.TotalProcessorTime.TotalSeconds } catch {}
    }
    $h
}
$prev = Snap
$sw = [Diagnostics.Stopwatch]::StartNew()
Clear-Host
while ($true) {
    Start-Sleep -Milliseconds 1000
    $elapsed = $sw.Elapsed.TotalSeconds; $sw.Restart()
    $cur = Snap
    $rows = foreach ($id in $cur.Keys) {
        if ($prev.ContainsKey($id)) {
            [pscustomobject]@{ Pid = $id; Cpu1Core = ($cur[$id] - $prev[$id]) / $elapsed * 100 }
        }
    }
    $prev = $cur
    $total = ($rows | Measure-Object Cpu1Core -Sum).Sum
    [Console]::SetCursorPosition(0, 0)
    "{0}  Chrome total: {1:N2}% of 1 core  ({2:N2}% of all {3} cores)  procs: {4}   " -f `
        (Get-Date -Format 'HH:mm:ss'), $total, ($total / $cores), $cores, $cur.Count
    $rows | Sort-Object Cpu1Core -Descending | Select-Object -First 5 | ForEach-Object {
        "  PID {0,-6} {1,6:N2}% of 1 core   " -f $_.Pid, $_.Cpu1Core
    }
}
```
