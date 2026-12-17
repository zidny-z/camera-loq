# =====================================================================
#  LOQ Camera - Clean rebind to oem26.inf + full re-init test
#  ELEVATED
# =====================================================================
$ErrorActionPreference = 'Continue'
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host "ERROR: Not admin." -ForegroundColor Red; exit 1 }

$composite = "USB\VID_174F&PID_246D\0001"
$video     = "USB\VID_174F&PID_246D&MI_00\6&377277D6&0&0000"
$dfu       = "USB\VID_174F&PID_246D&MI_02\6&377277D6&0&0002"

Write-Host "=== 1. Disable camera (composite + children) ===" -ForegroundColor Cyan
Disable-PnpDevice -InstanceId $video -Confirm:$false -ErrorAction SilentlyContinue
Disable-PnpDevice -InstanceId $dfu -Confirm:$false -ErrorAction SilentlyContinue
Disable-PnpDevice -InstanceId $composite -Confirm:$false -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

Write-Host "=== 2. Force reinstall of oem26.inf on the device ===" -ForegroundColor Cyan
pnputil /add-driver "C:\Windows\System32\DriverStore\FileRepository\rtlejf.inf_amd64_d5741cada7129236\rtlejf.inf" /install
Start-Sleep -Seconds 2

Write-Host "=== 3. Enable camera ===" -ForegroundColor Cyan
Enable-PnpDevice -InstanceId $composite -Confirm:$false -ErrorAction SilentlyContinue
Enable-PnpDevice -InstanceId $video -Confirm:$false -ErrorAction SilentlyContinue
Enable-PnpDevice -InstanceId $dfu -Confirm:$false -ErrorAction SilentlyContinue
Start-Sleep -Seconds 4

Write-Host "=== 4. Final driver binding ===" -ForegroundColor Cyan
Get-CimInstance Win32_PnPSignedDriver -Filter "DeviceID LIKE '%174F%'" | Where-Object { $_.DeviceName -eq 'Integrated Camera' } | Select-Object DriverVersion, InfName | Format-List
Get-CimInstance Win32_PnPEntity -Filter "DeviceID LIKE '%174F%'" | Select-Object Name, Status, ConfigManagerErrorCode | Format-Table -AutoSize
