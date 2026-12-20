@echo off
title Rust Android Setup - Step 10: crates and Skia patches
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

Write-Host "`n=== Step 10: Fetching Crates & Patching Skia Scripts ===" -ForegroundColor Cyan
if (Test-Path "$appsDir\slint_counter") {
    cd "$appsDir\slint_counter"
    $env:CARGO_NET_OFFLINE = "true"
    cargo fetch
    if ($LASTEXITCODE -ne 0) { Remove-Item Env:CARGO_NET_OFFLINE -ErrorAction SilentlyContinue; cargo fetch }
    Remove-Item Env:CARGO_NET_OFFLINE -ErrorAction SilentlyContinue
    $gn = (Get-ChildItem "$cargoHome\registry\src" -Recurse -Filter "gn.exe" -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
    if ($gn) {
        [Environment]::SetEnvironmentVariable("SKIA_GN_COMMAND", $gn, "User")
        $env:SKIA_GN_COMMAND = $gn
        $fgn = (Get-ChildItem "$cargoHome\registry\src" -Recurse -Filter "fetch-gn" -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
        if ($fgn) { "import sys; sys.exit(0)" | Set-Content $fgn }
    }
    $fh = (Get-ChildItem "$cargoHome\registry\src" -Recurse -Filter "find_headers.py" -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
    if ($fh) { (Get-Content $fh) -replace "desc = json.loads\(out\)", "desc = json.loads(out[out.find('{'):])" | Set-Content $fh }
} else {
    Write-Host "[SKIPPED] $appsDir\slint_counter not found yet." -ForegroundColor Yellow
}
Write-Host "`n[SUCCESS] Step 10 (Crate Cache & Skia Patches) completed!" -ForegroundColor Green
Write-Host "Next: run 11_Build_Release.bat" -ForegroundColor Cyan
