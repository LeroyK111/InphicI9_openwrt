# FEL RAM boot. Does not write eMMC.
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Fel = Join-Path $PSScriptRoot "sunxi-fel.exe"
$Uboot = Join-Path $Root "firmware\u-boot-fel.bin"
$Fit = Join-Path $Root "firmware\inphic-i9.itb"
$Scr = Join-Path $Root "firmware\fel-ram-boot.scr"
$Smc = Join-Path $Root "firmware\smc-return.bin"

foreach ($path in @($Fel, $Uboot, $Fit, $Scr, $Smc)) {
	if (-not (Test-Path $path)) { throw "missing $path" }
}

Write-Host "Hold the bottom reset button, then plug USB1. Release reset after FEL enumerates."
Write-Host "Checking FEL..."
& $Fel ver
if ($LASTEXITCODE -ne 0) { throw "FEL device not found. Install the WinUSB driver with tools\zadig-2.9.exe first." }

Write-Host "Leaving secure monitor..."
& $Fel write 0x1000 $Smc
& $Fel exe 0x1000
& $Fel ver
if ($LASTEXITCODE -ne 0) { throw "FEL lost after monitor return" }

Write-Host "Loading U-Boot, FIT and boot script into RAM..."
& $Fel -v -p uboot $Uboot write 0x45000000 $Fit write 0x43100000 $Scr
if ($LASTEXITCODE -ne 0) { throw "FEL RAM boot failed" }
Write-Host "RAM boot started. This does not change eMMC. Wait for LAN, hotspot, SSH and the web UI."
