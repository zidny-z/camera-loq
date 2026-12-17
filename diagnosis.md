# Diagnostic Findings — Lenovo LOQ 15IAX9 Camera (Software Analysis)

**Date:** 2026-08-01
**Scope:** Software-layer diagnosis only. Hardware ruled out by user.

## System state at time of scan

| Item | Value |
|---|---|
| Camera device | `Integrated Camera` — USB\VID_174F&PID_246D&MI_00 (SunplusIT sensor, Realtek driver) |
| Device status | **OK, Problem code 0** (present and working right now) |
| Driver | **Realtek Web Camera** `10.0.22000.20390` (WHQL, Lenovo-signed, released 2025-11-19) |
| Driver date | 10/14/2025 |
| Camera app | Microsoft.WindowsCamera 2026.2605.7.0 — Ok |
| Lenovo Vantage | **Not installed** |
| Camera privacy | Machine + user level = **Allow** |
| Frame Server service | Stopped (manual start, normal — starts on demand) |
| usbvideo service | Running |
| WdmCompanionFilter | Stopped (manual, loaded on demand) |
| Power scheme | Balanced |

## Key findings

1. **Driver is the correct, model-specific WHQL driver** — NOT a generic Windows driver. Windows Update installed it today (2026-08-01 14:26, Flight RD:1173A2) from `RtLeJF.inf`. The camera previously ran the older 10.0.22000.20327 (2024-05-28), now outranked. So the repeated "update driver" advice doesn't apply — the current driver is current.

2. **Camera is healthy right now** — Status OK, error code 0. The failure is transient: it appears after certain events (sleep/resume, app stream conflicts, driver restart cycles), not a permanently dead device.

3. **The smoking gun — Discord held the camera during a device removal (Kernel-PnP event 225, 2026-08-01 10:58):**
   - A device-removal/restart cycle was attempted on `USB\VID_174F&PID_246D&MI_00`.
   - **Discord.exe (renderer) blocked the removal** — it held the camera stream open (`--enable-h264-mf --video-capture-use-gpu-memory-buffer`).
   - Result: the device cannot cleanly re-enumerate → camera "vanishes" / app shows "not detected" until something releases it (app restart / reboot).
   - This matches the exact symptom: *camera often crashes / not detected, intermittent.*

4. **No Camera app crash events** in Windows Error Reporting / Application Error in the last 30 days. The "camera app crashes" is the app losing the stream (device vanished) — not an app fault. The Frame Server logs show no pipeline errors either.

5. **Stack composition:** `usbvideo.sys` (kernel) + `WdmCompanionFilter.sys` (Realtek companion filter, loaded on demand) + DMFT camera config (`RS_RGB_DMFT_CAMERA_26080.NT`). This Realtek DMFT + companion-filter architecture is exactly the stack known to be sensitive to stream-holder contention — if an app holds the capture session while Windows restarts the device, the re-enumeration can hang.

6. **WUDFRd load failures (0xC0000365)** are unrelated — they belong to Intel audio (`INTELAUDIO`) and a PCI USB controller (`PCI\VEN_8086&DEV_A71D` = Intel Raptor Lake xHCI root), not the camera. Status 0xC0000365 = "driver is not needed / WUDF not loaded" — benign for a boot verification device.

7. **Other apps using the camera stack right now:** Brave browser (video_capture service), Edge WebView2 (SearchHost + Google Drive), Podman Desktop, Discord. All Chromium-based apps share the same Media Foundation capture path.

## Conclusion

This is a **software/stream-contention issue**, not hardware and not the app itself:
- The camera hardware + driver are healthy.
- Windows tried to restart the camera device while **Discord held the video stream** and refused to release it.
- When this happens, the device stays in a limbo state → Camera app and other apps see "not detected" until the holder releases the device or the machine reboots.
- Because this happens during sleep/resume or driver-restart cycles (and every Windows Update / driver reinstall triggers a device restart), the user saw it "survive" 21 reinstalls — the trigger is the **runtime conflict**, not the installation.

## Recommended fixes (in order)

1. **Kill the stream-holder before using the camera / restart camera stack:**
   - Close Discord (fully, including tray) when you need the camera, or
   - Restart the camera stack without rebooting:
     ```powershell
     # Restart the camera frame server + device (admin)
     Stop-Service FrameServer -Force
     Start-Service FrameServer
     Disable-PnpDevice -InstanceId "USB\VID_174F&PID_246D&MI_00\6&377277D6&0&0000" -Confirm:$false
     Enable-PnpDevice  -InstanceId "USB\VID_174F&PID_246D&MI_00\6&377277D6&0&0000" -Confirm:$false
     ```

2. **Disable hardware acceleration / GPU capture in Chromium apps that auto-open the camera** (Discord, Brave, Edge): Settings → Advanced → turn off "Use hardware acceleration when available". This stops `--video-capture-use-gpu-memory-buffer` contention with the Realtek DMFT filter.

3. **Stop the auto camera-grab:** In Discord → Settings → Voice & Video → turn off "Open video on..." / disable camera when not in a call; same for Brave/Edge sites that request camera.

4. **Prevent the driver restart storms** — block Windows Update from reinstalling camera driver versions over the current one (now that it's the correct WHQL version, use the "Show or hide updates" troubleshooter if WU keeps pushing different revisions).

5. **Power management hardening (optional but standard for Realtek DMFT cams):**
   - Device Manager → Integrated Camera → Power Management → uncheck "Allow the computer to turn off this device to save power".
   - Power Options → Advanced → USB settings → **USB selective suspend = Disabled** (Balanced scheme is active).

6. **If the camera becomes "not detected" again:** the fastest reset is Device Manager → scan for hardware changes (or reboot). A device-disable/enable cycle (command above) clears the stuck state without a reboot.

## What was NOT found

- No app-level Camera.exe crashes (no WER records).
- No FrameServer / MF pipeline errors in the logs.
- No Vantage privacy block (Vantage not installed).
- No hardware error codes (no Code 10/19/43/52) at scan time.
- The WUDFRd 0xC0000365 warnings are Intel audio/USB-controller related, not the camera.

## Next step if symptoms persist after the above

Re-run the scan **immediately after** the camera next fails (while it's still in the broken state) — Device Manager will then show the actual error code, and Event Viewer will have the exact Kernel-PnP event for that moment. That pins the failure to a specific driver in the Realtek stack.
