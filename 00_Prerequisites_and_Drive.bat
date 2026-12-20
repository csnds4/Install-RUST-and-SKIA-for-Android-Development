@echo off
title Rust Android Setup - Step 0: Prerequisites and drive
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
if (!(Test-Path $env:RUST_CFG)) { $alt = "$env:LOCALAPPDATA\RustSetup\rust_setup_config.ps1"; if (Test-Path $alt) { $env:RUST_CFG = $alt } }
Write-Host "`n=== Prerequisite Check ===" -ForegroundColor Cyan
$q1 = Read-Host "1. Is Android Studio (with Android SDK Platform 35, NDK (Side by side), and Android SDK Build-Tools checked in SDK Manager) installed?. (y/n)"
if ($q1 -ne 'y' -and $q1 -ne 'Y') {
    Write-Host "[STOPPED] Please install Android Studio with SDK Platform 35, NDK (Side by side), and Build-Tools first, then re-run this script." -ForegroundColor Red
    exit 1
}

$q2 = Read-Host "2. Are Visual Studio C++ Build Tools (Desktop development with C++) installed? (y/n)"
if ($q2 -ne 'y' -and $q2 -ne 'Y') {
    Write-Host "[STOPPED] Please install Visual Studio C++ Build Tools first, then re-run this script." -ForegroundColor Red
    exit 1
}

Write-Host "[OK] Prerequisites confirmed!" -ForegroundColor Green

Write-Host "`nDrives on this PC:" -ForegroundColor Cyan
$drives = @(Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free -ne $null -and $_.Name.Length -eq 1 } | Sort-Object Free -Descending)
foreach ($d in $drives) { Write-Host ("  {0}:  {1} GB free" -f $d.Name, [math]::Round($d.Free / 1GB, 1)) }
$defaultDrive = if ($drives.Count -gt 0) { $drives[0].Name } else { "C" }
$inputDrive = Read-Host "`nEnter the drive letter to install Rust & RUST_APPS on (e.g. C, D, E) [default: $defaultDrive]"
if ([string]::IsNullOrWhiteSpace($inputDrive)) { $inputDrive = $defaultDrive }
$driveLetter = $inputDrive.Trim().TrimEnd(':').ToUpper()
$driveRoot = "${driveLetter}:"

if (!(Test-Path "$driveRoot\")) {
    Write-Host "[ERROR] Drive $driveRoot\ does not exist on this PC!" -ForegroundColor Red
    exit 1
}
$freeGB = [math]::Round((Get-PSDrive $driveLetter).Free / 1GB, 1)
Write-Host "Free space on ${driveRoot} : $freeGB GB (the full setup needs about 8 GB)" -ForegroundColor Cyan
if ($freeGB -lt 8) { Write-Host "[WARNING] Less than 8 GB free on ${driveRoot}. Consider another drive." -ForegroundColor Yellow }
$rustDir = "$driveRoot\Rust"
$appsDir = "$driveRoot\RUST_APPS"
$cargoHome = "$rustDir\.cargo"
$rustupHome = "$rustDir\.rustup"
$bin = "$cargoHome\bin"
$tempCargo = "$driveRoot\TempCargo"
Write-Host "Target selected: $rustDir and $appsDir" -ForegroundColor Green
Set-Content -Path $env:RUST_CFG -Value "`$driveLetter = '$driveLetter'"
# Backup copy so the other steps still work if they are run from a different folder
$altDir = "$env:LOCALAPPDATA\RustSetup"
New-Item -ItemType Directory -Path $altDir -Force | Out-Null
Set-Content -Path "$altDir\rust_setup_config.ps1" -Value "`$driveLetter = '$driveLetter'"
Write-Host "`n[SUCCESS] Step 0 (Prerequisites & drive) completed! Settings saved." -ForegroundColor Green
Write-Host "Next: run 01_Install_Ninja.bat" -ForegroundColor Cyan
