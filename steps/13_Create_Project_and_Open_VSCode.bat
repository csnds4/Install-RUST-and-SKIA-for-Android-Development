@echo off
title Rust Android Setup - Create project and open in VS Code
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
if (!(Test-Path $env:RUST_CFG)) { $alt = "$env:LOCALAPPDATA\RustSetup\rust_setup_config.ps1"; if (Test-Path $alt) { $env:RUST_CFG = $alt } }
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
