# 准备 VSTO 部署文件并调用 Inno Setup 编译安装包
# 用法: powershell -ExecutionPolicy Bypass -File Build-Inno.ps1
# 版本号在 PptPageSaver.iss 顶部 #define MyAppVersion 改（两处：版本宏 + OutputBaseFilename）

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$proj = Join-Path $root "vsto\PptPageSaver"
$release = Join-Path $proj "bin\Release"
$stage = Join-Path $PSScriptRoot "Installer"
$iscc = Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 6\ISCC.exe"
if (-not (Test-Path $iscc)) { $iscc = "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" }
if (-not (Test-Path $iscc)) { throw "ISCC.exe not found" }

Write-Host "==> Preparing staging files"
New-Item -ItemType Directory -Force -Path $stage | Out-Null

foreach ($f in @("PptPageSaver.dll","PptPageSaver.dll.manifest","PptPageSaver.vsto","Microsoft.Office.Tools.Common.v4.0.Utilities.dll")) {
    $src = Join-Path $release $f
    if (-not (Test-Path $src)) { throw "Missing: $src (build Release first)" }
    Copy-Item $src (Join-Path $stage $f) -Force
}

$redist = Join-Path $proj "publish\VSTOR40\vstor_redist.exe"
if (-not (Test-Path $redist)) { $redist = Join-Path $proj "..\offline\vstor_redist.exe" }
if (-not (Test-Path $redist)) { throw "vstor_redist.exe not found" }
Copy-Item $redist (Join-Path $stage "vstor_redist.exe") -Force

Write-Host "==> Compiling with Inno Setup"
& $iscc (Join-Path $PSScriptRoot "PptPageSaver.iss")
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }

Write-Host "==> Done"
Get-ChildItem (Join-Path $root "installer") -Filter "*.exe" | ForEach-Object {
    Write-Host ("Installer: " + $_.FullName + " (" + [math]::Round($_.Length/1MB,1) + " MB)")
}
