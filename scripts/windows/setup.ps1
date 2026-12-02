# Windows setup for the Spy vs. Spy native port.
#
#   powershell -ExecutionPolicy Bypass -File scripts\windows\setup.ps1
#
# Installs the toolchain with winget, clones the recompiler at the pinned
# commit, builds its tools and applies the local patches. Needs Git for
# Windows for Git Bash; everything else is installed here.

param(
    [switch]$SkipInstall,
    [string]$Vendor = ""
)

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Upstream = 'https://github.com/exoteric33/ps2-native-recomp.git'
$Pin = '157e1781de61c1b338986a8f6350024838c048f1'
if (-not $Vendor) { $Vendor = Join-Path $Root 'vendor\ps2-native-recomp' }

function Find-Bash {
    $candidates = @(
        "$env:ProgramFiles\Git\bin\bash.exe",
        "$env:ProgramFiles\Git\usr\bin\bash.exe",
        "${env:ProgramFiles(x86)}\Git\bin\bash.exe"
    )
    foreach ($c in $candidates) { if (Test-Path $c) { return $c } }
    $cmd = Get-Command bash.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw 'Git Bash not found. Install Git for Windows: https://git-scm.com/download/win'
}

$bash = Find-Bash

if (-not (Test-Path (Join-Path $Vendor '.git'))) {
    Write-Host "== cloning the recompiler into $Vendor"
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Vendor) | Out-Null
    git clone $Upstream $Vendor
}
git -C $Vendor fetch origin $Pin 2>$null
git -C $Vendor checkout $Pin
Write-Host "== recompiler at $(git -C $Vendor rev-parse --short HEAD)"

if (-not $SkipInstall) {
    Write-Host '== installing the toolchain (clang, cmake, ninja, python, 7zip)'
    & (Join-Path $Vendor 'scripts\bootstrap.ps1')
}

Get-ChildItem -Path (Join-Path $Root 'patches\upstream') -Filter *.patch -ErrorAction SilentlyContinue | ForEach-Object {
    git -C $Vendor apply --check $_.FullName 2>$null
    if ($LASTEXITCODE -eq 0) {
        git -C $Vendor apply $_.FullName
        Write-Host "== applied $($_.Name)"
    } else {
        Write-Host "== $($_.Name) is already applied or does not fit, skipping"
    }
}

Write-Host '== building the recompiler tools'
& $bash -lc "cd '$($Vendor -replace '\\','/')' && bash scripts/setup.sh --native-only"

Write-Host ''
Write-Host 'ready. next:'
Write-Host '  powershell -ExecutionPolicy Bypass -File scripts\windows\build.ps1 -Iso "D:\path\Spy vs. Spy.iso"'
