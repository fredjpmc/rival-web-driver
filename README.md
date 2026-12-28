# Rival Web Driver

Unofficial WebHID configurator for SteelSeries Rival 105 and Rival 3.

Phase 1: detection only. Identifies exact model by VID/PID, opens the HID device, and dumps HID collections/report IDs. No settings are written.

Supported:
- Rival 105 — 1038:1814
- Rival 3 — 1038:1824
- Rival 3 firmware v0.37.0.0 — 1038:184C

Requirements: desktop Chrome or Edge, USB cable connection. Android 16 and Bluetooth are not supported for WebHID configuration.

Backend protocol reference: rivalcfg 4.17.0. UI direction inspired by ATK HUB connect-device flow; no ATK assets or code used.

Not affiliated with SteelSeries or ATK.
