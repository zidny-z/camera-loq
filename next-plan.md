# Next Plan — Lenovo LOQ 15IAX9 Camera Diagnosis

## Background

**Prompt:** How to reverse engineer the camera app on a Lenovo LOQ 15IAX9 (i5-13450HX, RTX 3050 6GB) after 21 failed attempts (Windows reinstalls, BIOS updates, driver updates). Camera still crashes / not detected. User wants to know what to provide for reverse engineering.

**Models consulted:** Claude Sonnet, Gemini, Kimi, DeepSeek, Qwen.

---

## Consensus across all 5 models

1. **Reverse engineering the Camera app is the wrong approach.** Every model agrees. The Camera app is just a consumer of the video feed — if the device isn't detected or crashes, the root cause sits at the **hardware, firmware, kernel-driver, or power-management** layer, not in the app's code. Patching/disassembling the UWP app won't bring a missing device back.
2. **The problem is systemic to the LOQ 15IRX9/15IAX9 line**, not unique to this user. Sonnet specifically notes it's a widely reported issue tied to the **Intel IPU6 camera stack** interacting with Windows Frame Server and Lenovo's software (Vantage, camera privacy layer).
3. **Stop reinstalling Windows.** 21 clean installs didn't fix it → the cause persists outside the OS partition (EC firmware, ribbon cable, USB controller, or a driver stack mismatch that Windows Update keeps re-pushing).
4. **Collect diagnostic telemetry first**, then pinpoint the conflict.

---

## Model-by-model highlights

| Model | Key angle / unique contribution |
|---|---|
| **Sonnet** | Frames it as an IPU6-vs-FrameServer-vs-Vantage stack conflict. Calls out Lenovo Vantage's camera privacy toggle as a known culprit. Asks for faulting module, Hardware ID, driver version, Vantage install status. |
| **Gemini** | Focuses on low-level tracing: `setupapi.dev.log`, Event Viewer faulting module, USB bus state via USBDeview/USB Tree Viewer. Asks whether the whole system stutters or just the app exits. |
| **Kimi** | Most direct about hardware failure. Provides PowerShell commands (`Get-PnpDevice -Class Camera`, `Get-EventLog Kernel-PnP`). Suggests Linux Live USB / BIOS camera test to isolate hardware from OS. Mentions $15-30 replacement module swap. |
| **DeepSeek** | Most detailed "debug data" checklist (msinfo32 export, setupapi.dev.log blocks, minidump analysis). Recommends blocking Windows Update camera driver via "Show or hide updates" troubleshooter, disabling USB selective suspend, and unchecking "Allow computer to turn off this device". |
| **Qwen** | Strongest on Lenovo-specific quirks: physical privacy shutter (physically disconnects sensor), Vantage Camera Privacy Mode, and the hinge ribbon-cable pinch/fray failure mode. Recommends testing in OBS/webcamtests.com to isolate the Windows Camera app. |

---

## Consolidated troubleshooting plan

### Phase 1 — Lenovo / physical checks (do first, cheap & fast)
1. **Physical privacy shutter** — ensure the slider over the lens is open (Qwen: closing it physically disconnects the sensor on some LOQ models).
2. **Fn + camera hotkey** (e.g. Fn+F8) — make sure the camera isn't disabled at firmware level.
3. **BIOS** — F2 → Configuration / I/O Port Access / Security → confirm Camera is **Enabled**.
4. **Lenovo Vantage** → Device → Display & Camera → ensure **Camera Privacy Mode** is **OFF**. If issues persist, fully **uninstall Vantage** as a test (Sonnet identifies its privacy layer as a known cause).

### Phase 2 — Isolate app vs hardware
5. Test the camera in **OBS Studio**, **webcamtests.com**, **Zoom**, or **Teams**.
   - Works elsewhere, only crashes in Windows Camera app → app-specific bug; use an alternative app.
   - Fails everywhere → driver/firmware/hardware issue.

### Phase 3 — Collect diagnostic data (to share back for analysis)

| # | Data item | How to obtain |
|---|---|---|
| 1 | **Hardware ID** | Device Manager → camera (or unknown USB device) → Properties → Details → Hardware Ids (top value, e.g. `USB\VID_13D3&PID_56xx`). |
| 2 | **Device status code** | Same Properties → General tab → "Device status" (Code 10/19/43/52...). |
| 3 | **Driver version & provider** | Properties → Driver tab (provider, date, version). Compare to Lenovo's latest for this exact SKU. |
| 4 | **Faulting module from app crash** | Event Viewer → Windows Logs → Application → "Application Error" at crash time → copy Faulting application name + **Faulting module name** + Exception code. |
| 5 | **System log errors** | Event Viewer → System → filter Source = `Kernel-PnP`, `DriverFrameworks-UserMode`, USB/xHCI/ACPI around crash times. |
| 6 | **SetupAPI log** | `C:\Windows\INF\setupapi.dev.log` → search for the camera's Hardware ID → copy blocks with `!!!` errors. |
| 7 | **Reliability Monitor** | Start → "Reliability Monitor" → note critical events on crash days. |
| 8 | **PowerShell output** | `Get-PnpDevice -Class Camera \| Format-List *` and `Get-EventLog -LogName System -Source "Kernel-PnP" -Newest 20 \| Format-Table ... -Wrap`. |
| 9 | **USB bus state** | USBDeview or USB Device Tree Viewer — does the device disappear or change to "Device Descriptor Request Failed" (Code 43)? |
| 10 | **BIOS version** | `msinfo32` → BIOS Version/Date. |
| 11 | **BSOD minidumps** (if any) | `C:\Windows\Minidump\*.dmp` matching crash timestamps. |

### Phase 4 — Driver / power-management fixes (before declaring hardware fault)
12. **Install Lenovo's exact camera driver** for the LOQ 15IAX9 (by serial number) after fully uninstalling the current one (check "Delete driver software"). Use Microsoft's **"Show or hide updates" troubleshooter** to block Windows Update from re-pushing the generic/broken IPU6 driver.
13. **Power Management** — camera Properties → uncheck "Allow the computer to turn off this device to save power".
14. **Power Options** → Advanced → USB settings → disable **USB selective suspend**.

### Phase 5 — Hardware isolation / verdict
15. **Linux Live USB** (e.g. Ubuntu, use "Cheese") — if the camera also fails there, it's hardware.
16. **BIOS camera test** (some Lenovos expose one) — failing in BIOS = hardware.
17. If hardware-confirmed: the camera connects via a **ribbon cable routed through the hinge** — common pinch/fray/loose-connector failure on LOQ. Fix is a **warranty claim** or a **$15-30 replacement module** (~5-screw swap).

---

## What to send back (minimum useful set)

1. Hardware ID + Device status code
2. Faulting module name from the app crash (Event Viewer → Application Error)
3. Current driver version + whether Lenovo Vantage is installed
4. Latest `setupapi.dev.log` lines around a failure
5. Result of the OBS/webcamtests.com isolation test

With those, the failing layer (app / driver / firmware / hardware) can be pinpointed and a targeted fix recommended — no more blind reinstalls.
