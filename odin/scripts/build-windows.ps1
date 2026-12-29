# Build + test the Odin port on Windows. Run from the repo root:
#   odin\scripts\build-windows.ps1
# Requires Odin (dev-2026-12a or newer) on PATH:
#   https://github.com/odin-lang/Odin/releases
$ErrorActionPreference = 'Stop'

Write-Host "== odin version =="
odin version

Write-Host "== check + test core library =="
odin check odin/uib -no-entry-point
odin test odin/uib

Write-Host "== build examples =="
odin build odin/examples/counter -out:counter.exe
odin build odin/examples/hello_window -out:hello_window.exe

Write-Host "== build C ABI shared library =="
odin build odin/ffi -build-mode:shared -out:libuibuild

Write-Host ""
Write-Host "Done. Try:"
Write-Host "  .\counter.exe"
Write-Host "  .\hello_window.exe"
