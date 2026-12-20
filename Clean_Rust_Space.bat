@echo off
title Rust Setup - Clean unwanted files
set "RUST_CFG=%~dp0rust_setup_config.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); $i=$s.LastIndexOf('#PS_START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PS_START
if (!(Test-Path $env:RUST_CFG)) { $alt = "$env:LOCALAPPDATA\RustSetup\rust_setup_config.ps1"; if (Test-Path $alt) { $env:RUST_CFG = $alt } }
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
