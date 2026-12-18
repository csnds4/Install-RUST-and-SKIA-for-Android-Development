@echo off
title Rust Android Setup - Step 8: Android SDK, NDK, Java and PATH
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

Write-Host "`n=== Step 8: Configuring Android SDK, NDK, Java, Ninja & PATH ===" -ForegroundColor Cyan
$sdk = "$env:LOCALAPPDATA\Android\Sdk"
$ndk = (Get-ChildItem "$sdk\ndk" -Directory | Sort-Object Name -Descending | Select-Object -First 1).FullName
$llvmBin = "$ndk\toolchains\llvm\prebuilt\windows-x86_64\bin"
$jbr = "C:\Program Files\Android\Android Studio\jbr"
$jbrBin = "$jbr\bin"
$ninja = (Get-Command ninja -ErrorAction SilentlyContinue).Source
if (!$ninja) { $ninja = (Get-ChildItem C:\ -Filter "ninja.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1).FullName }
$ninjaDir = Split-Path $ninja

[Environment]::SetEnvironmentVariable("ANDROID_HOME", $sdk, "User")
[Environment]::SetEnvironmentVariable("ANDROID_NDK", $ndk, "User")
[Environment]::SetEnvironmentVariable("ANDROID_NDK_ROOT", $ndk, "User")
[Environment]::SetEnvironmentVariable("JAVA_HOME", $jbr, "User")
[Environment]::SetEnvironmentVariable("LIBCLANG_PATH", $llvmBin, "User")
[Environment]::SetEnvironmentVariable("SKIA_NINJA_COMMAND", $ninja, "User")

$curPath = [Environment]::GetEnvironmentVariable("Path", "User")
$newEntries = @($bin, $llvmBin, $ninjaDir, $jbrBin)
$filtered = $curPath -split ';' | Where-Object { $_ -and ($newEntries -notcontains $_) }
[Environment]::SetEnvironmentVariable("Path", (($newEntries + $filtered) -join ';'), "User")

$env:ANDROID_HOME = $sdk; $env:ANDROID_NDK = $ndk; $env:ANDROID_NDK_ROOT = $ndk; $env:JAVA_HOME = $jbr
$env:LIBCLANG_PATH = $llvmBin; $env:SKIA_NINJA_COMMAND = $ninja
$env:PATH = "$bin;$llvmBin;$ninjaDir;$jbrBin;$env:PATH"
Write-Host "`n[SUCCESS] Step 8 (Android SDK, NDK, Java & PATH) completed!" -ForegroundColor Green
Write-Host "Next: run 09_Paths_and_Keystore.bat" -ForegroundColor Cyan
