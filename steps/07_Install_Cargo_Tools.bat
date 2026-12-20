@echo off
title Rust Android Setup - Step 7: cargo-apk and slint-viewer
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

Write-Host "`n=== Step 7: Checking / Installing cargo-apk & slint-viewer ===" -ForegroundColor Cyan
$freeGB = [math]::Round((Get-PSDrive $driveLetter).Free / 1GB, 1)
Write-Host "Free space on ${driveRoot} : $freeGB GB (compiling these tools needs several GB)" -ForegroundColor Cyan
if ($freeGB -lt 5) { Write-Host "[FAILED] Less than 5 GB free on ${driveRoot}. Free up space and run this step again." -ForegroundColor Red; exit 1 }
$env:CARGO_TARGET_DIR = $tempCargo
$env:CARGO_REGISTRIES_CRATES_IO_PROTOCOL = "sparse"
if (Test-Path "$bin\cargo-apk.exe") {
    Write-Host "[SKIPPED] cargo-apk already installed." -ForegroundColor Yellow
} else {
    cargo install cargo-apk --locked
}
if (Test-Path "$bin\slint-viewer.exe") {
    Write-Host "[SKIPPED] slint-viewer already installed." -ForegroundColor Yellow
} else {
    cargo install slint-viewer --locked
}
$env:CARGO_TARGET_DIR = ""
Remove-Item -Recurse -Force $tempCargo -ErrorAction SilentlyContinue
if (!(Test-Path "$bin\cargo-apk.exe") -or !(Test-Path "$bin\slint-viewer.exe")) {
    Write-Host "[FAILED] cargo-apk or slint-viewer is missing in $bin. See the error above, fix it and run this step again." -ForegroundColor Red
    exit 1
}
Write-Host "`n[SUCCESS] Step 7 (cargo-apk & slint-viewer) completed!" -ForegroundColor Green
Write-Host "Next: run 08_Android_Env_and_PATH.bat" -ForegroundColor Cyan
