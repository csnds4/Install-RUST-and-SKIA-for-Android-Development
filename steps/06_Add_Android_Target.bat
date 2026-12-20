@echo off
title Rust Android Setup - Step 6: Android ARM64 target
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
if (!(Test-Path $env:RUST_CFG)) { $alt = "$env:LOCALAPPDATA\RustSetup\rust_setup_config.ps1"; if (Test-Path $alt) { $env:RUST_CFG = $alt } }
if (!(Test-Path $env:RUST_CFG)) { Write-Host "[ERROR] Run 00_Prerequisites_and_Drive.bat first." -ForegroundColor Red; exit 1 }
. $env:RUST_CFG
$driveRoot = "${driveLetter}:"
$rustDir = "$driveRoot\Rust"
$appsDir = "$driveRoot\RUST_APPS"
$cargoHome = "$rustDir\.cargo"
$rustupHome = "$rustDir\.rustup"
$bin = "$cargoHome\bin"
$tempCargo = "$driveRoot\TempCargo"
$newUser = $env:USERNAME
$env:CARGO_HOME = $cargoHome
$env:RUSTUP_HOME = $rustupHome
$env:PATH = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
foreach ($n in 'ANDROID_HOME','ANDROID_NDK','ANDROID_NDK_ROOT','JAVA_HOME','LIBCLANG_PATH','SKIA_NINJA_COMMAND','SKIA_GN_COMMAND') {
    $v = [Environment]::GetEnvironmentVariable($n, 'User')
    if ($v) { Set-Item "env:$n" $v }
}

Write-Host "`n=== Step 6: Checking / Adding Android ARM64 Target ===" -ForegroundColor Cyan
$targets = rustup target list --installed
if ($targets -contains "aarch64-linux-android") {
    Write-Host "[SKIPPED] aarch64-linux-android target already installed." -ForegroundColor Yellow
} else {
    rustup target add aarch64-linux-android
}
Write-Host "`n[SUCCESS] Step 6 (Android ARM64 Target) completed!" -ForegroundColor Green
Write-Host "Next: run 07_Install_Cargo_Tools.bat" -ForegroundColor Cyan
