@echo off
title Rust + Android + Slint setup - ALL STEPS IN ONE
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
$ErrorActionPreference = 'Continue'
Write-Host "`n############ Rust + Android + Slint setup (all steps) ############" -ForegroundColor Cyan
Write-Host "Steps: 0 Prerequisites/drive, 1 Ninja, 2 Python, 3 Cargo/Rustup home, 4 Rust toolchain, 5 config + python3," -ForegroundColor Cyan
Write-Host "       6 Android target, 7 cargo tools, 8 Android env + PATH, 9 keystore, 10 crates, 11 build exe + apk," -ForegroundColor Cyan
Write-Host "       12 VS Code check, 13 create project (12 and 13 are optional)." -ForegroundColor Cyan
$startAtIn = Read-Host "`nStart from step number [default: 0 = from the beginning, use a higher number to resume]"
$startAt = 0
if (-not [string]::IsNullOrWhiteSpace($startAtIn)) { if (![int]::TryParse($startAtIn.Trim(), [ref]$startAt)) { $startAt = 0 } }

function Set-RustEnv {
    $script:driveRoot = "${driveLetter}:"
    $script:rustDir = "$driveRoot\Rust"
    $script:appsDir = "$driveRoot\RUST_APPS"
    $script:cargoHome = "$rustDir\.cargo"
    $script:rustupHome = "$rustDir\.rustup"
    $script:bin = "$cargoHome\bin"
    $script:tempCargo = "$driveRoot\TempCargo"
    $script:newUser = $env:USERNAME
    $env:CARGO_HOME = $cargoHome
    $env:RUSTUP_HOME = $rustupHome
    $env:PATH = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
    foreach ($n in 'ANDROID_HOME','ANDROID_NDK','ANDROID_NDK_ROOT','JAVA_HOME','LIBCLANG_PATH','SKIA_NINJA_COMMAND','SKIA_GN_COMMAND') {
        $v = [Environment]::GetEnvironmentVariable($n, 'User')
        if ($v) { Set-Item "env:$n" $v }
    }
}

if ($startAt -gt 0) {
    if (!(Test-Path $env:RUST_CFG)) { Write-Host "[ERROR] rust_setup_config.ps1 not found. Start from step 0 first." -ForegroundColor Red; exit 1 }
    . $env:RUST_CFG
    Set-RustEnv
}

if ($startAt -le 0) {
Write-Host "`n=== Prerequisite Check ===" -ForegroundColor Cyan
$q1 = Read-Host "1. Is Android Studio (with Android SDK Platform 35, NDK (Side by side), and Android SDK Build-Tools checked in SDK Manager) installed?. (y/n)"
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

Write-Host "`nDrives on this PC:" -ForegroundColor Cyan
$drives = @(Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free -ne $null -and $_.Name.Length -eq 1 } | Sort-Object Free -Descending)
foreach ($d in $drives) { Write-Host ("  {0}:  {1} GB free" -f $d.Name, [math]::Round($d.Free / 1GB, 1)) }
$defaultDrive = if ($drives.Count -gt 0) { $drives[0].Name } else { "C" }
$inputDrive = Read-Host "`nEnter the drive letter to install Rust & RUST_APPS on (e.g. C, D, E) [default: $defaultDrive]"
if ([string]::IsNullOrWhiteSpace($inputDrive)) { $inputDrive = $defaultDrive }
$driveLetter = $inputDrive.Trim().TrimEnd(':').ToUpper()
$driveRoot = "${driveLetter}:"

if (!(Test-Path "$driveRoot\")) {
    Write-Host "[ERROR] Drive $driveRoot\ does not exist on this PC!" -ForegroundColor Red
    exit 1
}
$freeGB = [math]::Round((Get-PSDrive $driveLetter).Free / 1GB, 1)
Write-Host "Free space on ${driveRoot} : $freeGB GB (the full setup needs about 8 GB)" -ForegroundColor Cyan
if ($freeGB -lt 8) { Write-Host "[WARNING] Less than 8 GB free on ${driveRoot}. Consider another drive." -ForegroundColor Yellow }
$rustDir = "$driveRoot\Rust"
$appsDir = "$driveRoot\RUST_APPS"
$cargoHome = "$rustDir\.cargo"
$rustupHome = "$rustDir\.rustup"
$bin = "$cargoHome\bin"
$tempCargo = "$driveRoot\TempCargo"
Write-Host "Target selected: $rustDir and $appsDir" -ForegroundColor Green
$cfgLine = "`$driveLetter = '$driveLetter'"
try { Set-Content -Path $env:RUST_CFG -Value $cfgLine -ErrorAction Stop }
catch {
    Write-Host "[FAILED] Could not save the settings file ($env:RUST_CFG): $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "If you opened this from inside a ZIP, extract the ZIP to a normal folder (for example Downloads or Desktop) and run it again." -ForegroundColor Yellow
    exit 1
}
Write-Host "Settings saved to: $env:RUST_CFG" -ForegroundColor Green
Write-Host "`n[SUCCESS] Step 0 (Prerequisites & drive) completed! Settings saved." -ForegroundColor Green
Set-RustEnv
}

if ($startAt -le 1) {
Set-RustEnv
Write-Host "`n=== Step 1: Checking / Installing Ninja ===" -ForegroundColor Cyan
if (Get-Command ninja -ErrorAction SilentlyContinue) {
    Write-Host "[SKIPPED] Ninja is already installed." -ForegroundColor Yellow
} else {
    winget install --id Ninja-build.Ninja -e --source winget --accept-source-agreements --accept-package-agreements
}
$env:PATH = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
if (!(Get-Command ninja -ErrorAction SilentlyContinue)) { Write-Host "[FAILED] Ninja is not installed. See the error above, fix it and run this step again." -ForegroundColor Red; exit 1 }
Write-Host "`n[SUCCESS] Step 1 (Ninja) completed!" -ForegroundColor Green
}

if ($startAt -le 2) {
Set-RustEnv
Write-Host "`n=== Step 2: Checking / Installing Python 3 ===" -ForegroundColor Cyan
if (Get-Command python -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike "*WindowsApps*" }) {
    Write-Host "[SKIPPED] Python 3 is already installed." -ForegroundColor Yellow
} else {
    winget install --id Python.Python.3.12 -e --source winget --accept-source-agreements --accept-package-agreements
}
$env:PATH = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
$realPython = Get-Command python -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike "*WindowsApps*" }
if (!$realPython) { Write-Host "[FAILED] Python is not installed. See the error above, fix it and run this step again." -ForegroundColor Red; exit 1 }
Write-Host "`n[SUCCESS] Step 2 (Python 3) completed!" -ForegroundColor Green
}

if ($startAt -le 3) {
Set-RustEnv
Write-Host "`n=== Step 3: Setting CARGO_HOME & RUSTUP_HOME to $rustDir ===" -ForegroundColor Cyan
New-Item -ItemType Directory -Path $bin, $rustupHome -Force | Out-Null
[Environment]::SetEnvironmentVariable("CARGO_HOME", $cargoHome, "User")
[Environment]::SetEnvironmentVariable("RUSTUP_HOME", $rustupHome, "User")
$env:CARGO_HOME = $cargoHome
$env:RUSTUP_HOME = $rustupHome
Write-Host "`n[SUCCESS] Step 3 (CARGO_HOME & RUSTUP_HOME) completed!" -ForegroundColor Green
}

if ($startAt -le 4) {
Set-RustEnv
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
}

if ($startAt -le 5) {
Set-RustEnv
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
}

if ($startAt -le 6) {
Set-RustEnv
Write-Host "`n=== Step 6: Checking / Adding Android ARM64 Target ===" -ForegroundColor Cyan
$targets = rustup target list --installed
if ($targets -contains "aarch64-linux-android") {
    Write-Host "[SKIPPED] aarch64-linux-android target already installed." -ForegroundColor Yellow
} else {
    rustup target add aarch64-linux-android
}
Write-Host "`n[SUCCESS] Step 6 (Android ARM64 Target) completed!" -ForegroundColor Green
}

if ($startAt -le 7) {
Set-RustEnv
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
}

if ($startAt -le 8) {
Set-RustEnv
Write-Host "`n=== Step 8: Configuring Android SDK, NDK, Java, Ninja & PATH ===" -ForegroundColor Cyan
$sdk = @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$env:LOCALAPPDATA\Android\Sdk") | Where-Object { $_ -and (Test-Path "$_\ndk") } | Select-Object -First 1
if (!$sdk) { $sdk = "$env:LOCALAPPDATA\Android\Sdk" }
$ndk = (Get-ChildItem "$sdk\ndk" -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1).FullName
if (!$ndk) { Write-Host "[FAILED] No NDK found in $sdk\ndk. In Android Studio open SDK Manager > SDK Tools and install NDK (Side by side), then run this step again." -ForegroundColor Red; exit 1 }
$llvmBin = "$ndk\toolchains\llvm\prebuilt\windows-x86_64\bin"
if (!(Test-Path $llvmBin)) { Write-Host "[FAILED] $llvmBin not found. The NDK install looks incomplete." -ForegroundColor Red; exit 1 }
$jbr = @("$env:ProgramFiles\Android\Android Studio\jbr", "$env:LOCALAPPDATA\Programs\Android Studio\jbr") | Where-Object { Test-Path "$_\bin\keytool.exe" } | Select-Object -First 1
if (!$jbr) { Write-Host "[FAILED] Android Studio's Java (jbr) was not found. Install Android Studio first." -ForegroundColor Red; exit 1 }
$jbrBin = "$jbr\bin"
$ninja = (Get-Command ninja -ErrorAction SilentlyContinue).Source
if (!$ninja) { $ninja = (Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "ninja.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1).FullName }
if (!$ninja) { Write-Host "[FAILED] ninja.exe not found. Run 01_Install_Ninja.bat first." -ForegroundColor Red; exit 1 }
$ninjaDir = Split-Path $ninja
Write-Host "SDK: $sdk`nNDK: $ndk`nJava: $jbr`nNinja: $ninja" -ForegroundColor Green

[Environment]::SetEnvironmentVariable("ANDROID_HOME", $sdk, "User")
[Environment]::SetEnvironmentVariable("ANDROID_NDK", $ndk, "User")
[Environment]::SetEnvironmentVariable("ANDROID_NDK_ROOT", $ndk, "User")
[Environment]::SetEnvironmentVariable("JAVA_HOME", $jbr, "User")
[Environment]::SetEnvironmentVariable("LIBCLANG_PATH", $llvmBin, "User")
[Environment]::SetEnvironmentVariable("SKIA_NINJA_COMMAND", $ninja, "User")

$curPath = [Environment]::GetEnvironmentVariable("Path", "User")
$curPath | Set-Content (Join-Path (Split-Path $env:RUST_CFG) "user_path_backup.txt")
$newEntries = @($bin, $llvmBin, $ninjaDir, $jbrBin)
$filtered = $curPath -split ';' | Where-Object { $_ -and ($newEntries -notcontains $_) -and ($_ -notmatch '^[A-Za-z]:\\Rust\\\.cargo\\bin$') }
[Environment]::SetEnvironmentVariable("Path", (($newEntries + $filtered) -join ';'), "User")

$env:ANDROID_HOME = $sdk; $env:ANDROID_NDK = $ndk; $env:ANDROID_NDK_ROOT = $ndk; $env:JAVA_HOME = $jbr
$env:LIBCLANG_PATH = $llvmBin; $env:SKIA_NINJA_COMMAND = $ninja
$env:PATH = "$bin;$llvmBin;$ninjaDir;$jbrBin;$env:PATH"
Write-Host "`n[SUCCESS] Step 8 (Android SDK, NDK, Java & PATH) completed!" -ForegroundColor Green
}

if ($startAt -le 9) {
Set-RustEnv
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
}

if ($startAt -le 10) {
Set-RustEnv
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
}

if ($startAt -le 11) {
Set-RustEnv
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
}

$optVs = if ($startAt -le 13) { Read-Host "`nOptional: check / install Visual Studio Code and create a Rust project on the Desktop? (y/n)" } else { 'n' }
if ($optVs -eq 'y' -or $optVs -eq 'Y') {
if ($startAt -le 12) {
& {
function Get-CodeDir {
    $cands = @("$env:LOCALAPPDATA\Programs\Microsoft VS Code", "$env:ProgramFiles\Microsoft VS Code", "${env:ProgramFiles(x86)}\Microsoft VS Code")
    foreach ($c in $cands) { if (Test-Path "$c\Code.exe") { return $c } }
    $cmd = Get-Command code -ErrorAction SilentlyContinue
    if ($cmd) {
        $d = Split-Path (Split-Path $cmd.Source)
        if (Test-Path "$d\Code.exe") { return $d }
    }
    return $null
}

Write-Host "`n=== Visual Studio Code check ===" -ForegroundColor Cyan
$ans = Read-Host "Is Visual Studio Code installed? (y/n)"
$dir = Get-CodeDir

if ($dir) {
    Write-Host "[OK] Visual Studio Code found at $dir" -ForegroundColor Green
} else {
    if ($ans -eq 'y') { Write-Host "[WARN] You said it is installed, but it was not found in the usual places." -ForegroundColor Yellow }
    $inst = Read-Host "Install Visual Studio Code now with winget? (y/n)"
    if ($inst -eq 'y') {
        winget install --id Microsoft.VisualStudioCode -e --source winget --accept-source-agreements --accept-package-agreements
        $env:PATH = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
        $dir = Get-CodeDir
    }
    if (!$dir) {
        Write-Host "[STOPPED] Visual Studio Code is not installed. Get it from https://code.visualstudio.com and run this step again." -ForegroundColor Red
        exit 1
    }
    Write-Host "[OK] Visual Studio Code installed at $dir" -ForegroundColor Green
}

$ext = Read-Host "Install the rust-analyzer extension (recommended for Rust)? (y/n)"
if ($ext -eq 'y') {
    if (Test-Path "$dir\bin\code.cmd") {
        & "$dir\bin\code.cmd" --install-extension rust-lang.rust-analyzer
    } else {
        Write-Host "[WARN] code.cmd not found in $dir\bin - install rust-analyzer from the Extensions tab in VS Code." -ForegroundColor Yellow
    }
}

Write-Host "`n[SUCCESS] Visual Studio Code check completed!" -ForegroundColor Green
}
}
if ($startAt -le 13) {
& {
function Get-CodeDir {
    $cands = @("$env:LOCALAPPDATA\Programs\Microsoft VS Code", "$env:ProgramFiles\Microsoft VS Code", "${env:ProgramFiles(x86)}\Microsoft VS Code")
    foreach ($c in $cands) { if (Test-Path "$c\Code.exe") { return $c } }
    $cmd = Get-Command code -ErrorAction SilentlyContinue
    if ($cmd) {
        $d = Split-Path (Split-Path $cmd.Source)
        if (Test-Path "$d\Code.exe") { return $d }
    }
    return $null
}

$env:PATH = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
if (Test-Path $env:RUST_CFG) {
    . $env:RUST_CFG
    $driveRoot = "${driveLetter}:"
    $rustDir = "$driveRoot\Rust"
    $env:CARGO_HOME = "$rustDir\.cargo"
    $env:RUSTUP_HOME = "$rustDir\.rustup"
    $env:PATH = "$rustDir\.cargo\bin;$env:PATH"
}

Write-Host "`n=== Create a Rust project on the Desktop and open it in VS Code ===" -ForegroundColor Cyan

if (!(Get-Command cargo -ErrorAction SilentlyContinue)) {
    Write-Host "[FAILED] cargo was not found. Finish 04_Install_Rust_Toolchain.bat first." -ForegroundColor Red
    exit 1
}
$dir = Get-CodeDir
if (!$dir) {
    Write-Host "[FAILED] Visual Studio Code was not found. Run 12_Check_VSCode.bat first." -ForegroundColor Red
    exit 1
}

$name = Read-Host "Project name [default: hello_rust]"
if ([string]::IsNullOrWhiteSpace($name)) { $name = "hello_rust" }
$name = $name.Trim()
if ($name -notmatch '^[A-Za-z_][A-Za-z0-9_-]*$') {
    Write-Host "[ERROR] Use only letters, digits, - and _ , and do not start with a digit." -ForegroundColor Red
    exit 1
}

$desktop = [Environment]::GetFolderPath('Desktop')
$proj = Join-Path $desktop $name

if (Test-Path $proj) {
    Write-Host "[SKIPPED] $proj already exists - opening it." -ForegroundColor Yellow
} else {
    Push-Location $desktop
    cargo new $name
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0 -or !(Test-Path "$proj\Cargo.toml")) {
        Write-Host "[FAILED] cargo could not create the project. See the error above." -ForegroundColor Red
        exit 1
    }
    Write-Host "[OK] Project created at $proj" -ForegroundColor Green
}

$args2 = '"{0}"' -f $proj
if (Test-Path "$proj\src\main.rs") { $args2 += ' "{0}"' -f "$proj\src\main.rs" }
Start-Process -FilePath "$dir\Code.exe" -ArgumentList $args2

Write-Host "`n[SUCCESS] Opened $proj in Visual Studio Code!" -ForegroundColor Green
Write-Host "In VS Code open the terminal and run: cargo run" -ForegroundColor Cyan
}
}
}

$optClean = Read-Host "`nOptional: run the cleanup now to free disk space? (y/n)"
if ($optClean -eq 'y' -or $optClean -eq 'Y') {
& {
if (Test-Path $env:RUST_CFG) { . $env:RUST_CFG } else { $driveLetter = (Read-Host "Config file not found. Which drive letter is Rust installed on (e.g. D)?").Trim().TrimEnd(":").ToUpper() }
$driveRoot = "${driveLetter}:"
$rustDir = "$driveRoot\Rust"
$appsDir = "$driveRoot\RUST_APPS"
$cargoHome = "$rustDir\.cargo"
$rustupHome = "$rustDir\.rustup"
$tempCargo = "$driveRoot\TempCargo"

function Get-SizeMB($p) {
    if (!(Test-Path $p)) { return 0 }
    $m = Get-ChildItem $p -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum
    return [math]::Round(([double]$m.Sum) / 1MB, 0)
}
function Ask($text) {
    Write-Host "$text  [Y = delete, any other key = keep] " -NoNewline
    $k = [Console]::ReadKey($true); Write-Host ""
    return ($k.KeyChar -eq 'y' -or $k.KeyChar -eq 'Y')
}
$script:freed = 0
function Clean($label, $path, $note) {
    if (!(Test-Path $path)) { return }
    $mb = Get-SizeMB $path
    Write-Host "`n$label" -ForegroundColor Cyan
    Write-Host "  $path  (about $mb MB)"
    Write-Host "  $note" -ForegroundColor DarkGray
    if ($mb -eq 0 -and (Get-ChildItem $path -Force -ErrorAction SilentlyContinue).Count -eq 0) { return }
    if (Ask "  Delete?") {
        Remove-Item $path -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path $path) { Write-Host "  [PARTLY] Some files are in use - close other programs and run again." -ForegroundColor Yellow }
        else { Write-Host "  [OK] Deleted." -ForegroundColor Green; $script:freed += $mb }
    }
}

Write-Host "`n=== Rust setup cleanup ===" -ForegroundColor Cyan
$before = [math]::Round((Get-PSDrive $driveLetter).Free / 1GB, 2)
Write-Host "Free space on ${driveRoot} before: $before GB"
Write-Host "Nothing is deleted without your Y. Installed tools, the Rust toolchain and your .exe/.apk output are never touched." -ForegroundColor Yellow

Clean "1. Unpacked crate sources (safe)" "$cargoHome\registry\src" "Cargo unpacks them again from the cache when needed. No download."
Clean "2. Rustup temporary files (safe)" "$rustupHome\tmp" "Left over from interrupted installs."
Clean "3. Rustup downloads (safe)" "$rustupHome\downloads" "Installer downloads that are no longer needed."
Clean "4. Temp build folder from step 7 (safe)" $tempCargo "Used only while installing cargo-apk and slint-viewer."
if (Test-Path $appsDir) {
    foreach ($d in Get-ChildItem $appsDir -Directory -ErrorAction SilentlyContinue) {
        if ($d.Name -ieq 'output') { continue }
        Clean "5. Build cache of project '$($d.Name)' (safe)" "$($d.FullName)\target" "Rebuilt automatically on the next build (no crate download). Finished files in $appsDir\output stay."
    }
}
Clean "6. Git-based crate checkouts" "$cargoHome\git" "Cargo fetches these again only if a project needs them."
Clean "7. Downloaded crate packages (needs internet again later!)" "$cargoHome\registry\cache" "If you delete this, the next build must download crates again - and your firewall blocked that before. Keep it unless you are sure."
Clean "8. Crate index cache" "$cargoHome\registry\index" "Also needed for offline builds. Keep it unless you are sure."

$after = [math]::Round((Get-PSDrive $driveLetter).Free / 1GB, 2)
Write-Host "`nFree space on ${driveRoot} after: $after GB (was $before GB)" -ForegroundColor Green
Write-Host "[SUCCESS] Cleanup finished." -ForegroundColor Green
}
}
Write-Host "`n############ ALL DONE ############" -ForegroundColor Green
