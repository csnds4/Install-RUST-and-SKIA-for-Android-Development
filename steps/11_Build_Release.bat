@echo off
title Rust Android Setup - Step 11: build release exe and apk
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
if (!(Test-Path $env:RUST_CFG)) { $alt = "$env:LOCALAPPDATA\RustSetup\rust_setup_config.ps1"; if (Test-Path $alt) { $env:RUST_CFG = $alt } }
if (!(Test-Path $env:RUST_CFG)) {
    Write-Host "[ERROR] rust_setup_config.ps1 was not found in this folder:" -ForegroundColor Red
    Write-Host "        $(Split-Path $env:RUST_CFG)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Run this file from the SAME folder where you ran 00_Prerequisites_and_Drive.bat" -ForegroundColor Yellow
    Write-Host "(the folder that contains rust_setup_config.ps1). Copy it there and run it again." -ForegroundColor Yellow
    Write-Host "If the file does not exist anywhere, run 00_Prerequisites_and_Drive.bat first." -ForegroundColor Yellow
    exit 1
}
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
$proj = "$appsDir\slint_counter"

$freeGB = [math]::Round((Get-PSDrive $driveLetter).Free / 1GB, 1)
Write-Host "Free space on ${driveRoot} : $freeGB GB" -ForegroundColor Cyan
if ($freeGB -lt 2.5) { Write-Host "[FAILED] Less than 2.5 GB free on ${driveRoot}. Free up space and run this step again." -ForegroundColor Red; exit 1 }
if ($freeGB -lt 5) { Write-Host "[WARNING] Only $freeGB GB free. The build may need about 3-4 GB temporarily; it can fail with 'disk full' if space runs out." -ForegroundColor Yellow }

if (!(Test-Path "$env:USERPROFILE\.android\debug.keystore")) {
    Write-Host "[FAILED] debug.keystore not found. Run 09_Paths_and_Keystore.bat first (needed to sign the APK)." -ForegroundColor Red
    exit 1
}

if (Test-Path "$proj\Cargo.toml") {
    Write-Host "Using the existing project at $proj" -ForegroundColor Yellow
} else {
    Write-Host "No project found - creating a sample Slint counter app at $proj" -ForegroundColor Cyan
    New-Item -ItemType Directory -Path "$proj\src", "$proj\ui" -Force | Out-Null
    $utf8 = New-Object System.Text.UTF8Encoding $false
    $ks = $env:USERPROFILE.Replace('\', '\\') + '\\.android\\debug.keystore'

    $cargoToml = @'
[package]
name = "slint_counter"
version = "0.1.0"
edition = "2021"

[lib]
crate-type = ["cdylib", "rlib"]
path = "src/lib.rs"

[[bin]]
name = "slint_counter_desktop"
path = "src/main.rs"

[dependencies]
slint = { version = "1.15", features = ["backend-android-activity-06"] }

[build-dependencies]
slint-build = "1.15"

[profile.release]
opt-level = "s"
strip = true

[package.metadata.android]
package = "com.example.slint_counter"
build_targets = ["aarch64-linux-android"]

[package.metadata.android.sdk]
min_sdk_version = 24
target_sdk_version = 35

[package.metadata.android.signing.release]
path = "@@KEYSTORE@@"
keystore_password = "android"
'@
    [IO.File]::WriteAllText("$proj\Cargo.toml", $cargoToml.Replace('@@KEYSTORE@@', $ks), $utf8)

    $buildRs = @'
fn main() {
    slint_build::compile("ui/app.slint").unwrap();
}
'@
    [IO.File]::WriteAllText("$proj\build.rs", $buildRs, $utf8)

    $appSlint = @'
import { Button } from "std-widgets.slint";

export component MainWindow inherits Window {
    title: "Slint Counter";
    in-out property <int> counter: 0;

    VerticalLayout {
        alignment: center;
        spacing: 16px;
        padding: 24px;

        Text {
            text: "Counter: \{root.counter}";
            font-size: 32px;
            horizontal-alignment: center;
        }
        Button {
            text: "Increment";
            clicked => { root.counter += 1; }
        }
    }
}
'@
    [IO.File]::WriteAllText("$proj\ui\app.slint", $appSlint, $utf8)

    $libRs = @'
slint::include_modules!();

pub fn run_app() -> Result<(), slint::PlatformError> {
    let ui = MainWindow::new()?;
    ui.run()
}

#[cfg(target_os = "android")]
#[unsafe(no_mangle)]
fn android_main(app: slint::android::AndroidApp) {
    slint::android::init(app).unwrap();
    run_app().unwrap();
}
'@
    [IO.File]::WriteAllText("$proj\src\lib.rs", $libRs, $utf8)

    $mainRs = @'
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

fn main() -> Result<(), slint::PlatformError> {
    slint_counter::run_app()
}
'@
    [IO.File]::WriteAllText("$proj\src\main.rs", $mainRs, $utf8)
    Write-Host "[OK] Sample project created." -ForegroundColor Green
}

cd $proj
# Hide the console window of the Windows exe (only for release builds)
$mainPath = "$proj\src\main.rs"
if ((Test-Path $mainPath) -and -not ((Get-Content $mainPath -Raw) -match 'windows_subsystem')) {
    $orig = [IO.File]::ReadAllText($mainPath)
    $hdr = '#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]' + "`n`n"
    [IO.File]::WriteAllText($mainPath, $hdr + $orig, (New-Object System.Text.UTF8Encoding $false))
    Write-Host "[OK] Console window disabled in src\main.rs" -ForegroundColor Green
}
if ((((Get-Content "$proj\Cargo.toml" -Raw) -match 'skia'))) { cargo clean -p skia-bindings }

Write-Host "`nBuilding the Windows release exe (uses crates already cached in $cargoHome - downloads only what is missing)..." -ForegroundColor Cyan
$env:CARGO_NET_OFFLINE = "true"
cargo build --release --bin slint_counter_desktop
if ($LASTEXITCODE -ne 0) {
    Write-Host "Offline build failed (some crates not cached yet) - retrying with download..." -ForegroundColor Yellow
    Remove-Item Env:CARGO_NET_OFFLINE -ErrorAction SilentlyContinue
    cargo build --release --bin slint_counter_desktop
}
if ($LASTEXITCODE -ne 0) { Write-Host "[FAILED] The Windows release build failed. See the error above." -ForegroundColor Red; exit 1 }

Write-Host "`nBuilding the Android release APK..." -ForegroundColor Cyan
$env:CARGO_NET_OFFLINE = "true"
cargo apk build --release --lib
if ($LASTEXITCODE -ne 0) {
    Write-Host "Offline build failed (some crates not cached yet) - retrying with download..." -ForegroundColor Yellow
    Remove-Item Env:CARGO_NET_OFFLINE -ErrorAction SilentlyContinue
    cargo apk build --release --lib
}
Remove-Item Env:CARGO_NET_OFFLINE -ErrorAction SilentlyContinue
if ($LASTEXITCODE -ne 0) { Write-Host "[FAILED] The Android APK build failed. See the error above." -ForegroundColor Red; exit 1 }

$exe = Get-ChildItem "$proj\target\release" -Filter "slint_counter_desktop.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
$apk = Get-ChildItem "$proj\target\release\apk" -Filter "*.apk" -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike "*unaligned*" } | Select-Object -First 1
if (!$exe -or !$apk) { Write-Host "[FAILED] Build finished but the .exe or .apk was not found under $proj\target." -ForegroundColor Red; exit 1 }

$out = "$appsDir\output"
New-Item -ItemType Directory -Path $out -Force | Out-Null
Copy-Item $exe.FullName $out -Force
Copy-Item $apk.FullName $out -Force
Write-Host "`nFinished files copied to: $out" -ForegroundColor Green
Get-ChildItem $out | ForEach-Object { Write-Host ("  {0}  ({1} KB)" -f $_.Name, [math]::Round($_.Length / 1KB)) -ForegroundColor Green }

$tgt = "$proj\target"
$sizeGB = [math]::Round(((Get-ChildItem $tgt -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum) / 1GB, 2)
Write-Host "`nThe build cache folder ($tgt) uses about $sizeGB GB." -ForegroundColor Cyan
Write-Host "Delete it to save space? Your .exe and .apk are already saved in $out." -ForegroundColor Cyan
Write-Host "(The next build will recompile, but will not need to download crates again.)" -ForegroundColor Cyan
Write-Host "Press Y to delete it, any other key to keep it: " -NoNewline
$k = [Console]::ReadKey($true)
Write-Host ""
if ($k.KeyChar -eq 'y' -or $k.KeyChar -eq 'Y') {
    Remove-Item $tgt -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "[OK] Deleted $tgt" -ForegroundColor Green
}
Start-Process explorer.exe $out
Write-Host "`n[SUCCESS] Step 11 completed! Setup on $driveRoot is 100% ready!" -ForegroundColor Green
