# =====================================================================
#  LOQ Camera - Disable USB Selective Suspend + verify driver binding
#  ELEVATED
# =====================================================================
$ErrorActionPreference = 'Continue'
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host "ERROR: Not admin." -ForegroundColor Red; exit 1 }

Write-Host "=== Disabling USB selective suspend (AC + DC) ===" -ForegroundColor Cyan
powercfg /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
powercfg /setdcvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
powercfg /setactive SCHEME_CURRENT
Write-Host "USB selective suspend set to: $(powercfg /query SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 | Select-String 'Current AC Power Setting Index' | ForEach-Object { $_.Line.Trim() })"

Write-Host "`n=== Camera driver currently bound ===" -ForegroundColor Cyan
Get-CimInstance Win32_PnPSignedDriver -Filter "DeviceID LIKE '%174F%'" | Where-Object { $_.DeviceName -eq 'Integrated Camera' } | Select-Object DriverVersion, InfName | Format-List

Write-Host "Done." -ForegroundColor Green
