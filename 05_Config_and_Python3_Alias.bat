@echo off
title Rust Android Setup - Step 5: config.toml and python3 alias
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

Write-Host "`n=== Step 5: Configuring config.toml & python3.exe Alias ===" -ForegroundColor Cyan
if (!(Test-Path "$cargoHome\config.toml")) {
    Set-Content -Path "$cargoHome\config.toml" -Value "[http]`ncheck-revoke = false"
} else {
    Write-Host "[SKIPPED] $cargoHome\config.toml already exists." -ForegroundColor Yellow
}
$py = (Get-Command python -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike "*WindowsApps*" } | Select-Object -First 1).Source
if (!$py) {
    Write-Host "[WARN] No real Python found, python3.exe alias not created. Run 02_Install_Python.bat first." -ForegroundColor Yellow
} elseif (!(Test-Path "$bin\python3.exe")) {
    Copy-Item $py "$bin\python3.exe" -Force
} else {
    Write-Host "[SKIPPED] python3.exe already exists in $bin." -ForegroundColor Yellow
}
Write-Host "`n[SUCCESS] Step 5 (config.toml & python3.exe) completed!" -ForegroundColor Green
Write-Host "Next: run 06_Add_Android_Target.bat" -ForegroundColor Cyan
