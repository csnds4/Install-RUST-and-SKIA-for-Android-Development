@echo off
title Rust Android Setup - Step 0: Prerequisites and drive
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
Write-Host "`n=== Prerequisite Check ===" -ForegroundColor Cyan
$q1 = Read-Host "1. Is Android Studio (with Android SDK Platform 35, NDK (Side by side), and Android SDK Build-Tools checked in SDK Manager) installed?.(Your essential list is:
MSVC Build Tools for x64/x86 --One Windows SDK, preferably Windows 10, otherwise the Windows 11 one (keep just one), and  C++ core desktop features, which is already included)-- (y/n)"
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

$inputDrive = Read-Host "`nEnter target drive letter to install Rust & RUST_APPS (e.g. D, E, F, G, H) [default: F]"
if ([string]::IsNullOrWhiteSpace($inputDrive)) { $inputDrive = "F" }
$driveLetter = $inputDrive.Trim().TrimEnd(':').ToUpper()
$driveRoot = "${driveLetter}:"

if (!(Test-Path "$driveRoot\")) {
    Write-Host "[ERROR] Drive $driveRoot\ does not exist on this PC!" -ForegroundColor Red
    exit 1
}
$rustDir = "$driveRoot\Rust"
$appsDir = "$driveRoot\RUST_APPS"
$cargoHome = "$rustDir\.cargo"
$rustupHome = "$rustDir\.rustup"
$bin = "$cargoHome\bin"
$tempCargo = "$driveRoot\TempCargo"
Write-Host "Target selected: $rustDir and $appsDir" -ForegroundColor Green
Set-Content -Path $env:RUST_CFG -Value "`$driveLetter = '$driveLetter'"
Write-Host "`n[SUCCESS] Step 0 (Prerequisites & drive) completed! Settings saved." -ForegroundColor Green
Write-Host "Next: run 01_Install_Ninja.bat" -ForegroundColor Cyan
