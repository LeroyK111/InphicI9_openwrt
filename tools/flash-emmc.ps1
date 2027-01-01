# Write the clean eMMC image. The box must already be running OpenWrt in RAM or from eMMC.
param(
	[Parameter(Mandatory = $true)]
	[string]$BoxIp
)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Img = Join-Path $Root "firmware\inphic-i9-emmc.img"
$Expected = "c895f5e62cfdcc9ff6aa063b5fbf9c1090e1d804f4e3ef9b580974167116cd48"
$FitExpected = "2762262991df7488d0ec479ef3fa7e1e6437e7c773450fee69a6205b1ef0f76b"
$Sectors = 198656

if (-not (Test-Path $Img)) { throw "missing $Img" }
$hostHash = (Get-FileHash -Algorithm SHA256 $Img).Hash.ToLower()
if ($hostHash -ne $Expected) { throw "image hash mismatch: $hostHash" }

$ssh = @("-o", "StrictHostKeyChecking=accept-new", "-o", "ConnectTimeout=8", "root@$BoxIp")
Write-Host "Uploading image to $BoxIp ..."
Write-Host "If asked for a password and none has been set yet, press Enter."
& scp @("-o", "StrictHostKeyChecking=accept-new", "-o", "ConnectTimeout=8") $Img "root@${BoxIp}:/tmp/inphic-i9-emmc.img"
if ($LASTEXITCODE -ne 0) { throw "upload failed" }

$remoteHash = (& ssh @ssh "sha256sum /tmp/inphic-i9-emmc.img") | Out-String
if ($remoteHash -notmatch $Expected) { throw "uploaded image hash mismatch: $remoteHash" }

Write-Host "Writing eMMC..."
& ssh @ssh "dd if=/tmp/inphic-i9-emmc.img of=/dev/mmcblk0 bs=512 conv=fsync && sync"
if ($LASTEXITCODE -ne 0) { throw "eMMC write failed" }

$readHash = (& ssh @ssh "dd if=/dev/mmcblk0 bs=512 count=$Sectors | sha256sum") | Out-String
if ($readHash -notmatch $Expected) { throw "eMMC readback hash mismatch: $readHash" }

$header = (& ssh @ssh "dd if=/dev/mmcblk0 bs=512 skip=16 count=1 | hexdump -C | head -n 1") | Out-String
if ($header -notmatch "54 4f 43 30 2e 47 4c 48") { throw "TOC0 header missing after write" }

$fitHash = (& ssh @ssh "mkdir -p /mnt/boot; mount -t vfat /dev/mmcblk0p1 /mnt/boot; sha256sum /mnt/boot/inphic-i9.itb; umount /mnt/boot") | Out-String
if ($fitHash -notmatch $FitExpected) { throw "FAT FIT hash mismatch: $fitHash" }

Write-Host "WRITE_OK"
Write-Host "Power off the box, unplug USB1, then power on for a cold boot."
