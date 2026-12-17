That sounds exhausting — 21 reinstalls and it's still crashing is a real driver/firmware conflict, not something a fresh Windows install will fix at this point. Let me check if there's anything specific known about this model first.Good news, in a way: this isn't just you. It's a widely reported issue across the LOQ 15IRX9/15IAX9 line — Lenovo's own forums have multiple threads about this exact "camera not detected / crashes" problem, and it traces back to how Intel's IPU6 camera stack (used on these 13th-gen Intel builds) interacts with Windows' camera frame server and Lenovo's own software (Vantage, camera privacy layer), not to anything wrong with your install. So 21 reinstalls wouldn't have fixed it — the root cause usually isn't corruption, it's a driver/service stack mismatch or a firmware quirk.

Full "reverse engineering" of the camera app itself (decompiling Lenovo's camera software) is overkill and honestly not something I can responsibly walk you through — vendor apps are closed-source and messing with their binaries risks violating terms of service and could brick things further. But you don't need that. What you actually need is **systematic diagnosis of the driver/service stack**, which is much more tractable. Here's what to gather and check:

**1. Identify the actual camera hardware path**
- Open Device Manager → Cameras / Imaging devices. Note the exact device name (e.g. "Intel(R) IPU6 ..." or a MIPI camera sensor name).
- Run `dxdiag` and check under "Video Capture" or Device Manager's Details tab → Hardware IDs. Paste those here.

**2. Check Event Viewer for the actual crash**
- Event Viewer → Windows Logs → Application and System, filtered around the time the camera crashes.
- Look for errors from `FrameServer`, `IPU6`, `Camera`, or app crashes (faulting module name). The faulting module name is the single most useful clue — share that.

**3. Check what's fighting for camera control**
- Is Lenovo Vantage installed? Its "camera privacy" toggle has caused exactly this symptom on LOQ models (blocking camera access even when hardware is fine). Try fully uninstalling Vantage (not just disabling) and see if the camera behaves.
- Check Settings → Privacy & Security → Camera — confirm access isn't blocked for desktop apps.
- Check Services (`services.msc`) for "Windows Camera Frame Server" — is it running?

**4. Driver version specifics**
- Rather than "reinstalling" repeatedly, get the **exact** IPU6 driver version currently installed (Device Manager → Driver tab → Driver Details) and compare against Intel's/Lenovo's actual latest for this exact SKU — sometimes Windows Update pushes a generic IPU6 driver that's less stable than Lenovo's model-specific one, or vice versa.

**5. Reliability Monitor**
- Search "Reliability Monitor" in Start — it gives a timeline of crashes with clickable technical details, often more useful than Event Viewer for spotting patterns (e.g., crashes tied to a specific app like Teams/Zoom vs. the built-in Camera app).

If you paste me:
- the exact faulting module/error from Event Viewer or Reliability Monitor,
- the Hardware ID of the camera device,
- current driver version,
- whether Vantage is installed,

...I can actually help pinpoint what's conflicting, which is a much more useful target than reverse-engineering an app that probably isn't even the actual point of failure.
