# =====================================================================
#  LOQ 15IAX9 Camera Driver Rollback + Verify Script
#  Run this in an ELEVATED PowerShell (Run as Administrator)
# =====================================================================
#  WHY: The camera currently exposes only 160x120@10fps to apps
#  (driver mode-table regression in oem0.inf = Realtek 10.0.22000.20390
#  "NB" DMFT, installed 2026-08-01 by Windows Update).
#  This script removes that driver so Windows falls back to the older
#  working Realtek driver (oem26.inf = 10.0.22000.20327).
# =====================================================================

$ErrorActionPreference = 'Continue'

# --- 0. Verify elevation ---
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "ERROR: Not running as Administrator. Right-click PowerShell -> Run as administrator." -ForegroundColor Red
    exit 1
}

Write-Host "=== Step 1: Show current camera driver ===" -ForegroundColor Cyan
pnputil /enum-devices /instanceid "USB\VID_174F&PID_246D&MI_00\6&377277D6&0&0000" /drivers

Write-Host "`n=== Step 2: Delete bad new driver (oem0.inf) from store ===" -ForegroundColor Cyan
pnputil /delete-driver oem0.inf /force
if ($LASTEXITCODE -ne 0) {
    Write-Host "Delete oem0.inf failed (exit $LASTEXITCODE). Trying again after uninstall..." -ForegroundColor Yellow
    # Try uninstall first, then delete
    pnputil /delete-driver oem0.inf /uninstall /force
}

Write-Host "`n=== Step 3: Rescan hardware ===" -ForegroundColor Cyan
pnputil /scan-devices

Write-Host "`n=== Step 4: Restart the camera device (falls back to oem26.inf) ===" -ForegroundColor Cyan
pnputil /restart-device "USB\VID_174F&PID_246D&MI_00\6&377277D6&0&0000"

Start-Sleep -Seconds 3

Write-Host "`n=== Step 5: Verify which driver is now bound ===" -ForegroundColor Cyan
pnputil /enum-devices /instanceid "USB\VID_174F&PID_246D&MI_00\6&377277D6&0&0000" /drivers

Write-Host "`n=== Step 6: Verify camera mode table (should show 1280x720 / 1920x1080 modes) ===" -ForegroundColor Cyan
& 'C:\ffmpeg\bin\ffmpeg.exe' -f dshow -list_options true -i video="Integrated Camera" 2>&1 | Select-String -Pattern "min s|max s|pixel_format"

Write-Host "`nDone. If Step 6 shows only 160x120, the bad driver is still present;"
Write-Host "otherwise the camera should now work in all apps." -ForegroundColor Green
