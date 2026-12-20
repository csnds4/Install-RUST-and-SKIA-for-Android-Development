@echo off
title Rust Android Setup - Step 4: Rust toolchain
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

Write-Host "`n=== Step 4: Installing or Repairing Rust Toolchain on $rustDir ===" -ForegroundColor Cyan
$freeGB = [math]::Round((Get-PSDrive $driveLetter).Free / 1GB, 1)
Write-Host "Free space on ${driveRoot} : $freeGB GB" -ForegroundColor Cyan
if ($freeGB -lt 2) {
    Write-Host "[FAILED] Less than 2 GB free on ${driveRoot}. Free up space (for example run Clean_Space.bat) or run 00_Prerequisites_and_Drive.bat again and pick another drive." -ForegroundColor Red
    exit 1
}
if (Test-Path "$bin\rustup.exe") {
    Write-Host "[SKIPPED] rustup.exe found in $bin - repairing proxy binaries..." -ForegroundColor Yellow
    "cargo.exe","rustc.exe","rustdoc.exe","rustfmt.exe","cargo-fmt.exe","cargo-clippy.exe","clippy-driver.exe" | ForEach-Object {
        $name = $_
        $dst = "$bin\$name"
        if (!(Test-Path $dst) -or (Get-Item $dst).Length -ne (Get-Item "$bin\rustup.exe").Length) {
            try { Copy-Item "$bin\rustup.exe" $dst -Force -ErrorAction Stop }
            catch { Write-Host "[WARN] $name is in use - left as it is. Close VS Code / terminals running cargo and re-run only if Rust is broken." -ForegroundColor Yellow }
        }
    }
} else {
    winget install --id Rustlang.Rustup -e --source winget --force --accept-source-agreements --accept-package-agreements
}
$curPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($curPath -notlike "*$bin*") { [Environment]::SetEnvironmentVariable("Path", "$bin;$curPath", "User") }
$env:PATH = "$bin;$env:PATH"
if (!(Test-Path "$bin\rustup.exe")) { Write-Host "[FAILED] rustup.exe was not found in $bin. See the error above, fix it and run this step again." -ForegroundColor Red; exit 1 }
$null = & "$bin\rustc.exe" --version 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "No default Rust toolchain is configured - installing stable with the minimal profile (about 0.6 GB on disk)..." -ForegroundColor Cyan
    & "$bin\rustup.exe" set profile minimal
    & "$bin\rustup.exe" default stable
}
& "$bin\rustc.exe" --version
if ($LASTEXITCODE -ne 0) { Write-Host "[FAILED] rustc does not run. Fix the error above and run this step again." -ForegroundColor Red; exit 1 }
Write-Host "`n[SUCCESS] Step 4 (Rust Toolchain) completed!" -ForegroundColor Green
Write-Host "Next: run 05_Config_and_Python3_Alias.bat" -ForegroundColor Cyan
