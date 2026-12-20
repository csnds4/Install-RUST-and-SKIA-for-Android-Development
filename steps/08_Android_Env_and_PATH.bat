@echo off
title Rust Android Setup - Step 8: Android SDK, NDK, Java and PATH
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
Write-Host "Next: run 09_Paths_and_Keystore.bat" -ForegroundColor Cyan
