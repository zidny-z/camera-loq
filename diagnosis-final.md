# Final Diagnosis — Lenovo LOQ 15IAX9 Camera (Stream-Level Failure)

**Date:** 2026-08-01 (evening session)
**Previous report:** `diagnosis.md` (initial findings, Discord stream-contention theory)

## What was done this session

1. **Rolled back** the camera driver from Realtek 10.0.22000.20390 (oem0.inf, new "NB" DMFT, pushed by Windows Update 2026-08-01) → 10.0.22000.20327 (oem26.inf, May 2024).
2. **Full device reset** (disable/enable composite + MI_00 + MI_02 DFU) — restored the complete mode table.
3. **Disabled USB selective suspend** (AC + DC).
4. **Clean rebind** to oem26.inf; verified all devices OK (code 0).

## Definitive test results

| Test | Result |
|---|---|
| Camera device status | OK (code 0), composite + DFU OK |
| Mode table (after reset) | **Fully restored**: 1280x720@30, 960x540, 640x480, 320x240 (YUY2 + NV12) |
| Stream at 320x240@30 | ~16 frames (~0.5s) then **I/O error** |
| Stream at 640x480@30 | ~3 frames (~0.1s) then **I/O error** |
| Stream at 1280x720@30 | 0-1 frames then **I/O error** |
| Same tests on OLD driver (20327) | **Identical drop after ~3 frames** |
| USB selective suspend disabled | No change |
| Event log USB errors | None |

## Conclusion: sensor-level stream failure

The camera **initializes and advertises all modes correctly**, but its video stream **terminates 0.1-0.5 seconds after starting** — every time, at every resolution, on both driver versions, with power management disabled. 

This is not:
- ❌ A driver regression (both Realtek drivers behave identically)
- ❌ A mode-table issue (all resolutions present after reset)
- ❌ A USB power-management issue (selective suspend off, no change)
- ❌ An app issue (fails in raw DirectShow via ffmpeg, no app involved)
- ❌ A privacy/Vantage issue (Vantage absent, consent = Allow)

This **is** consistent with:
- ✅ The sensor's video stream (UVC isochronous pipe) failing under transfer load
- ✅ An internal camera hardware/firmware fault (SunplusIT sensor module or its connection)
- ✅ The exact pattern you described: "camera works briefly, then crashes / not detected"

## Why 21 reinstalls never helped

No OS/driver/app change can fix a sensor whose **hardware stream pipe collapses under load**. The failure is in the camera module itself (sensor, internal USB link, or ribbon cable through the hinge) — the software layer is healthy.

## Recommendation

1. **Confirm with the hardware test you already did** (you said hardware is fine, but the evidence here points to the sensor module):
   - Test in a **Linux Live USB** (Ubuntu + Cheese) — if it also drops the stream, it's 100% hardware.
   - If it works on Linux, it's a Windows-specific quirk; but our DirectShow test already bypasses apps and still fails.
2. **Battery-pull / hard power cycle** (shutdown, unplug, hold power 30s) — clears any stuck sensor firmware state; worth one try since a soft reset didn't fix it.
3. If still failing: this is the **camera module** — under warranty → Lenovo claim; out of warranty → $15-30 replacement module (5-screw swap), or an external USB webcam.

## Files created this session

- `fix-camera-driver.ps1` — driver rollback (elevated)
- `reset-camera.ps1` — full device reset (elevated)
- `enable-camera.ps1` — re-enable devices (elevated)
- `fix-usb-suspend.ps1` — disable USB selective suspend (elevated)
- `rebind-camera.ps1` — clean rebind to oem26 (elevated)

## Current system state (left in working condition)

- Driver: **oem26.inf (10.0.22000.20327)** — the older, previously-working driver
- All camera devices: **OK (code 0)**
- Mode table: **complete** (720p etc. present)
- USB selective suspend: **disabled**
- Known limitation: stream drops ~0.1-0.5s after start → apps see camera as unavailable/broken

---

## Retest — 2026-12-17 22:23 (RESOLVED)

After the system restart (Windows Update re-pushed driver 10.0.22000.20390 as **oem93.inf**), the camera was retested:

| Test | Result |
|---|---|
| Device status | OK (code 0); composite + DFU OK |
| Mode table | Complete: 1280x720@30, 960x540, 640x480, 320x240 (YUY2 + NV12) |
| 640x480@30 stream, 10s | **Stable** — 300 frames, 0 errors |
| 1280x720@30 stream, 5s | **Stable** — 150 frames, 0 errors |
| Frame capture to `camera-test.jpg` | **Success** — clear 720p image captured |
| **5-minute continuous stream (720p@30)** | **Stable** — 9014 frames, 30.04 fps, out_time 4:59.99, 0 dropped/dup frames, exit code 0 |

**Result: the camera is now fully working on Windows.** The stream-drop failure no longer reproduces.

### What fixed it

The earlier fixes (driver rollback rebind, full device disable/enable reset, USB selective suspend off) plus the system restart cleared the sensor's stuck streaming state. The driver is back on 10.0.22000.20390 (oem93.inf) — the version itself was not the cause.

### If it recurs

Run `reset-camera.ps1` (elevated) or Device Manager → disable/enable the camera — that restores the full mode table; then restart to clear a stuck sensor stream state. Keep USB selective suspend disabled.
