# Plan — Lenovo LOQ 15IAX9 Camera Diagnosis

**Device:** Lenovo LOQ 15IAX9 · Intel i5-13450HX · RTX 3050 6GB
**Symptom:** Camera app crashes / camera "not detected" · persists after 21 Windows reinstalls, BIOS updates, and driver updates.

## Key conclusion (from 5 models: Sonnet, Gemini, Kimi, DeepSeek, Qwen)

**Reverse-engineering the Camera app will NOT fix this.** The app is only a consumer of the video feed. If the device isn't detected, the failure is in the hardware, firmware, kernel-driver, or power-management layer. The problem is systemic to the LOQ 15IAX9/15IRX9 line: the **Intel IPU6 camera stack** conflicts with the Windows **Frame Server** and Lenovo's **Vantage privacy layer** — plus a known hardware failure mode (hinge ribbon cable).

**Stop reinstalling Windows.** 21 clean installs didn't fix it — the cause lives outside the OS partition.

## Phase 1 — Lenovo/physical checks (do first, free, 5 min)

1. **Physical privacy shutter** over the lens — on LOQ models closing it **physically disconnects the sensor**. Ensure it's open (lens visible).
2. **Fn + camera hotkey** (e.g., Fn+F8) — make sure camera isn't disabled at firmware level.
3. **BIOS** (F2 at boot) → Configuration / I/O Port Access / Security → confirm **Camera = Enabled**.
4. **Lenovo Vantage** → Device → Display & Camera → **Camera Privacy Mode = OFF**. If problems persist, **fully uninstall Vantage** as a test (its privacy layer is a known cause on LOQ).

## Phase 2 — Isolate app vs. hardware (10 min)

Test the camera in **OBS Studio**, **webcamtests.com**, **Zoom**, or **Teams**:
- Works elsewhere, crashes only in Windows Camera app → app-specific; use an alternative app.
- Fails everywhere → driver/firmware/hardware issue → proceed to Phase 3.

## Phase 3 — Collect diagnostic data

Run these PowerShell commands (Admin) and save output:

```powershell
Get-PnpDevice -Class Camera | Format-List *
Get-PnpDevice -Class Camera | Select-Object Status, Problem | Format-Table -AutoSize
Get-EventLog -LogName System -Source "Kernel-PnP" -Newest 20 | Format-Table TimeGenerated, EntryType, Message -Wrap
Get-Service "FrameServer" | Format-List Status, StartType
```

| # | Data item | How to obtain |
|---|---|---|
| 1 | **Hardware ID** | Device Manager → camera (or unknown USB device) → Properties → Details → Hardware Ids (top value, e.g. `USB\VID_13D3&PID_56xx`) |
| 2 | **Device status code** | Properties → General tab (Code 10 / 19 / 43 / 52 …) |
| 3 | **Driver version & provider** | Properties → Driver tab; compare with Lenovo's latest for this exact SKU |
| 4 | **Faulting module from app crash** | Event Viewer → Application → "Application Error" at crash time → Faulting module name (tells us if it's a Realtek/Sunplus driver, Media Foundation DLL, or kernel panic) |
| 5 | **System log errors** | Event Viewer → System → filter Source = `Kernel-PnP`, `DriverFrameworks-UserMode`, USB/xHCI/ACPI around crash times |
| 6 | **SetupAPI log** | `C:\Windows\INF\setupapi.dev.log` → search Hardware ID → copy blocks with `!!!` errors |
| 7 | **Reliability Monitor** | Start → "Reliability Monitor" → critical events on crash days |
| 8 | **USB bus state** | USBDeview / USB Device Tree Viewer — does the device vanish, or show "Device Descriptor Request Failed" (Code 43)? |
| 9 | **BIOS version** | `msinfo32` → BIOS Version/Date |
| 10 | **BSOD minidumps** (if any) | `C:\Windows\Minidump\*.dmp` matching crash timestamps |
| 11 | **Frame Server status** | `services.msc` → "Windows Camera Frame Server" — is it running? |

## Phase 4 — Driver / power-management fixes (before declaring hardware fault)

12. Install **Lenovo's exact camera driver** (by serial number from Lenovo's support site) after fully uninstalling the current one ("Delete driver software"). Use Microsoft's **"Show or hide updates" troubleshooter** to block Windows Update from re-pushing the generic/broken IPU6 driver.
13. Camera Properties → Power Management → uncheck **"Allow the computer to turn off this device to save power"**.
14. Power Options → Advanced → USB settings → disable **USB selective suspend**.

## Phase 5 — Hardware isolation & verdict

15. **Linux Live USB** (e.g., Ubuntu "Cheese") — camera also fails there ⇒ hardware.
16. **BIOS camera test** (some Lenovos expose one) — failing in BIOS ⇒ hardware.
17. If hardware-confirmed: camera connects via a **ribbon cable routed through the hinge** — a common pinch/fray/loose-connector failure on LOQ. Fix: **warranty claim** or a **$15-30 replacement camera module** (~5-screw swap).

## Minimum data to send back for targeted analysis

1. Hardware ID + device status code
2. Faulting module name (Event Viewer → Application Error)
3. Current driver version + whether Lenovo Vantage is installed
4. Latest `setupapi.dev.log` lines around a failure
5. Result of the OBS/webcamtests.com isolation test (Phase 2)

With these, the failing layer (app / driver / firmware / hardware) can be pinpointed and a targeted fix recommended — no more blind reinstalls.
