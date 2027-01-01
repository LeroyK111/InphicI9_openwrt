# Write the clean eMMC image. The box must already be running OpenWrt in RAM or from eMMC.
param(
	[Parameter(Mandatory = $true)]
	[string]$BoxIp
)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Img = Join-Path $Root "firmware\inphic-i9-emmc.img"
$Expected = "098fbc1526fee8775c982795513adad05a18ecc0727c64c50a77882c91740172"
$FitExpected = "066f5ec4e9ac54acfde5d16060c1052bbc8d1bbdc96a8095c597b9296614ea72"
$Sectors = 198656
$SshOpts = @(
	"-o", "StrictHostKeyChecking=no",
	"-o", "UserKnownHostsFile=NUL",
	"-o", "ConnectTimeout=8"
)

function Invoke-Box {
	param([Parameter(Mandatory = $true)][string]$Remote)
	& ssh @SshOpts "root@$BoxIp" $Remote
	if ($LASTEXITCODE -ne 0) { throw "remote command failed" }
}

if (-not (Test-Path $Img)) { throw "missing $Img" }
$hostHash = (Get-FileHash -Algorithm SHA256 $Img).Hash.ToLower()
if ($hostHash -ne $Expected) { throw "image hash mismatch: $hostHash" }

Write-Host "Stopping persist save on $BoxIp ..."
Write-Host "If asked for a password and none has been set yet, press Enter."
Invoke-Box 'if [ -f /tmp/inphic-monitor.pid ]; then kill $(cat /tmp/inphic-monitor.pid) 2>/dev/null || true; fi; echo MONITOR_STOPPED'

Write-Host "Uploading image to $BoxIp ..."
& scp @("-O") @SshOpts $Img "root@${BoxIp}:/tmp/inphic-i9-emmc.img"
if ($LASTEXITCODE -ne 0) { throw "upload failed" }

$remoteHash = (& ssh @SshOpts "root@$BoxIp" "sha256sum /tmp/inphic-i9-emmc.img") | Out-String
if ($remoteHash -notmatch $Expected) { throw "uploaded image hash mismatch: $remoteHash" }

Write-Host "Writing eMMC..."
Invoke-Box "dd if=/tmp/inphic-i9-emmc.img of=/dev/mmcblk0 bs=512 conv=fsync && sync"

$readHash = (& ssh @SshOpts "root@$BoxIp" "dd if=/dev/mmcblk0 bs=512 count=$Sectors | sha256sum") | Out-String
if ($readHash -notmatch $Expected) { throw "eMMC readback hash mismatch: $readHash" }

$header = (& ssh @SshOpts "root@$BoxIp" "dd if=/dev/mmcblk0 bs=512 skip=16 count=1 | hexdump -C | head -n 1") | Out-String
if ($header -notmatch "54 4f 43 30 2e 47 4c 48") { throw "TOC0 header missing after write" }

$fitHash = (& ssh @SshOpts "root@$BoxIp" "mkdir -p /mnt/boot; mount -t vfat /dev/mmcblk0p1 /mnt/boot; sha256sum /mnt/boot/inphic-i9.itb; rm -rf /mnt/boot/persist; ls /mnt/boot; umount /mnt/boot") | Out-String
if ($fitHash -notmatch $FitExpected) { throw "FAT FIT hash mismatch: $fitHash" }
if ($fitHash -match "(?m)^persist$") { throw "persist still present after clean write" }

Write-Host "WRITE_OK"
Write-Host "Power off the box immediately, unplug USB1, then power on for a cold boot."
