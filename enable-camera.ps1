# Re-enable LOQ camera devices - ELEVATED
$ErrorActionPreference = 'Continue'
$composite = "USB\VID_174F&PID_246D\0001"
$video     = "USB\VID_174F&PID_246D&MI_00\6&377277D6&0&0000"
$dfu       = "USB\VID_174F&PID_246D&MI_02\6&377277D6&0&0002"

Write-Host "Enabling devices..." -ForegroundColor Cyan
try {
    # First make sure composite is enabled (parent must be OK first)
    Enable-PnpDevice -InstanceId $composite -Confirm:$false -ErrorAction Stop
    Write-Host "Composite enabled" -ForegroundColor Green
} catch { Write-Host "Composite enable error: $_" -ForegroundColor Yellow }
Start-Sleep -Milliseconds 1500

try {
    Enable-PnpDevice -InstanceId $video -Confirm:$false -ErrorAction Stop
    Write-Host "Video enabled" -ForegroundColor Green
} catch { Write-Host "Video enable error: $_" -ForegroundColor Yellow }

try {
    Enable-PnpDevice -InstanceId $dfu -Confirm:$false -ErrorAction Stop
    Write-Host "DFU enabled" -ForegroundColor Green
} catch { Write-Host "DFU enable error: $_" -ForegroundColor Yellow }

Start-Sleep -Seconds 3
Write-Host "`nFinal status:" -ForegroundColor Cyan
Get-CimInstance Win32_PnPEntity -Filter "DeviceID LIKE '%174F%'" | Select-Object Name, Status, ConfigManagerErrorCode | Format-Table -AutoSize
