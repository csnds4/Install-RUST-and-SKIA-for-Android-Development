@echo off
title Rust Android Setup - Step 9: paths and debug keystore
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

Write-Host "`n=== Step 9: Updating Drive/Username Paths & Debug Keystore ===" -ForegroundColor Cyan
$newUser = $env:USERNAME
$jbrBin = "$env:JAVA_HOME\bin"
if (Test-Path "$appsDir\slint_counter\Cargo.toml") {
    $ksNew = ($env:USERPROFILE -replace '\\', '\\') + '\\.android'
    (Get-Content "$appsDir\slint_counter\Cargo.toml") -replace "[A-Za-z]:\\\\Users\\\\[^\\]+\\\\\.android", $ksNew | Set-Content "$appsDir\slint_counter\Cargo.toml"
}
if (Test-Path $appsDir) {
    Get-ChildItem $appsDir -Recurse -Filter "tasks.json" | ForEach-Object {
        $txt = Get-Content $_.FullName
        $txt = $txt -replace "C:\\\\Users\\\\[^\\]+\\\\AppData", "C:\\Users\\$newUser\\AppData"
        $txt = $txt -replace "[A-Z]:\\\\RUST_APPS", "$driveRoot\\RUST_APPS"
        Set-Content $_.FullName $txt
    }
}
if (Test-Path "$env:USERPROFILE\.android\debug.keystore") {
    Write-Host "[SKIPPED] debug.keystore already exists." -ForegroundColor Yellow
} else {
    if (!$env:JAVA_HOME -or !(Test-Path "$jbrBin\keytool.exe")) { Write-Host "[FAILED] keytool not found (JAVA_HOME is not set). Run 08_Android_Env_and_PATH.bat first." -ForegroundColor Red; exit 1 }
    New-Item -ItemType Directory -Path "$env:USERPROFILE\.android" -Force | Out-Null
    & "$jbrBin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
}
Write-Host "`n[SUCCESS] Step 9 (Paths & Keystore) completed!" -ForegroundColor Green
Write-Host "Next: run 10_Fetch_Crates_and_Skia_Patch.bat" -ForegroundColor Cyan
