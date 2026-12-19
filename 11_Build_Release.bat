@echo off
title Rust Android Setup - Step 11: build release exe and apk
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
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

Write-Host "`n=== Step 11: Building Release Windows .exe & Android .apk ===" -ForegroundColor Cyan
if (!(Test-Path "$appsDir\slint_counter")) {
    Write-Host "[SKIPPED] No project found at $appsDir\slint_counter, so there is nothing to build." -ForegroundColor Yellow
    Write-Host "The Rust and Android setup itself is finished. To build a project later, copy it to $appsDir\slint_counter and run this step again." -ForegroundColor Yellow
    exit 0
}
cd "$appsDir\slint_counter"
if ($newUser -ne "zax" -or $driveLetter -ne "F") { cargo clean -p skia-bindings }
cargo build --release --bin slint_counter_desktop
if ($LASTEXITCODE -ne 0) { Write-Host "[FAILED] The Windows release build failed. See the error above." -ForegroundColor Red; exit 1 }
cargo apk build --release --lib
if ($LASTEXITCODE -ne 0) { Write-Host "[FAILED] The Android APK build failed. See the error above." -ForegroundColor Red; exit 1 }
Write-Host "`n[SUCCESS] Step 11 completed! Setup on $driveRoot is 100% ready!" -ForegroundColor Green
