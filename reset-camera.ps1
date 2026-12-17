# =====================================================================
#  LOQ 15IAX9 Camera - Full Device Reset (SunplusIT sensor re-init)
#  Run in ELEVATED PowerShell.
#  Forces the camera sensor to fully re-initialize its firmware,
#  which should restore the full mode table (720p/1080p).
# =====================================================================

$ErrorActionPreference = 'Continue'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "ERROR: Not running as Administrator." -ForegroundColor Red
    exit 1
}

# Camera composite + its children (MI_00 video, MI_02 DFU)
$composite = "USB\VID_174F&PID_246D\0001"
$video     = "USB\VID_174F&PID_246D&MI_00\6&377277D6&0&0000"
$dfu       = "USB\VID_174F&PID_246D&MI_02\6&377277D6&0&0002"

Write-Host "=== 1. Restarting FrameServer (clears stuck capture sessions) ===" -ForegroundColor Cyan
Stop-Service FrameServer -Force -ErrorAction SilentlyContinue
Start-Service FrameServer -ErrorAction SilentlyContinue
Write-Host "FrameServer state: $((Get-Service FrameServer).Status)"

Write-Host "`n=== 2. Disabling camera devices (releases sensor) ===" -ForegroundColor Cyan
pnputil /disable-device $video
pnputil /disable-device $dfu
pnputil /disable-device $composite
Start-Sleep -Seconds 2

Write-Host "`n=== 3. Enabling camera devices (forces full re-init) ===" -ForegroundColor Cyan
pnputil /enable-device $composite
pnputil /enable-device $video
pnputil /enable-device $dfu
Start-Sleep -Seconds 3

Write-Host "`n=== 4. Device status ===" -ForegroundColor Cyan
Get-PnpDevice -Class Camera | Select-Object Status, FriendlyName, InstanceId | Format-Table -AutoSize

Write-Host "`n=== 5. Mode table check (expect 1280x720+ after re-init) ===" -ForegroundColor Cyan
& 'C:\ffmpeg\bin\ffmpeg.exe' -f dshow -list_options true -i video="Integrated Camera" 2>&1 | Select-String -Pattern "min s|max s|pixel_format"

Write-Host "`nDone." -ForegroundColor Green
