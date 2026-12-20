@echo off
title Rust Android Setup - Check Visual Studio Code
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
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
Write-Host "Next: run 13_Create_Project_and_Open_VSCode.bat" -ForegroundColor Cyan
