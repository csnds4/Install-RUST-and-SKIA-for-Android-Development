@echo off
title Rust Android Setup - Step 11: build release exe and apk
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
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
if ($freeGB -lt 5) { Write-Host "[FAILED] Less than 5 GB free on ${driveRoot}. Free up space and run this step again." -ForegroundColor Red; exit 1 }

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
fn main() -> Result<(), slint::PlatformError> {
    slint_counter::run_app()
}
'@
    [IO.File]::WriteAllText("$proj\src\main.rs", $mainRs, $utf8)
    Write-Host "[OK] Sample project created." -ForegroundColor Green
}

cd $proj
if ((((Get-Content "$proj\Cargo.toml" -Raw) -match 'skia')) -and ($newUser -ne "zax" -or $driveLetter -ne "F")) { cargo clean -p skia-bindings }

Write-Host "`nBuilding the Windows release exe (the first build downloads and compiles Slint, this takes several minutes)..." -ForegroundColor Cyan
cargo build --release --bin slint_counter_desktop
if ($LASTEXITCODE -ne 0) { Write-Host "[FAILED] The Windows release build failed. See the error above." -ForegroundColor Red; exit 1 }

Write-Host "`nBuilding the Android release APK..." -ForegroundColor Cyan
cargo apk build --release --lib
if ($LASTEXITCODE -ne 0) { Write-Host "[FAILED] The Android APK build failed. See the error above." -ForegroundColor Red; exit 1 }

$exe = Get-ChildItem "$proj\target\release" -Filter "slint_counter_desktop.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
$apk = Get-ChildItem "$proj\target\release\apk" -Filter "*.apk" -ErrorAction SilentlyContinue | Select-Object -First 1
if ($exe) { Write-Host "Windows app: $($exe.FullName)" -ForegroundColor Green }
if ($apk) { Write-Host "Android APK: $($apk.FullName)" -ForegroundColor Green }
Write-Host "`n[SUCCESS] Step 11 completed! Setup on $driveRoot is 100% ready!" -ForegroundColor Green
