# Builds the native program from your own disc image.
#
#   powershell -ExecutionPolicy Bypass -File scripts\windows\build.ps1 -Iso "D:\Games\Spy vs. Spy.iso"
#   ... -Widescreen
#
# Needs scripts\windows\setup.ps1 to have run once. The disc check refuses
# anything that is not the PAL PS2 release (SLES_53078).

param(
    [Parameter(Mandatory = $true)][string]$Iso,
    [string]$Name = 'spyvsspy',
    [switch]$Widescreen,
    [string]$Pnach = "",
    [int]$Frames = 0,
    [string]$Vendor = ""
)

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
if (-not $Vendor) { $Vendor = Join-Path $Root 'vendor\ps2-native-recomp' }

$pnachName = 'SLES-53078_6A31FB5C.pnach'
$pnachUrl = "https://raw.githubusercontent.com/PCSX2/pcsx2_patches/9390265b07318fa491c91209b86cca17ccf78820/patches/$pnachName"
$pnachSha256 = 'A573EFF94A3F7DC3B3648D3983E62F4E83E08252412B04776287B587C506E3C5'

function Get-WidescreenPatch {
    param([string]$LocalPath = "")
    if ($LocalPath) {
        if (-not (Test-Path $LocalPath)) { throw "$LocalPath does not exist" }
        return (Resolve-Path $LocalPath).Path
    }
    $cacheDir = Join-Path $env:LOCALAPPDATA 'spyvsspy-native'
    $cache = Join-Path $cacheDir $pnachName
    if ((Test-Path $cache) -and ((Get-FileHash $cache -Algorithm SHA256).Hash -eq $pnachSha256)) {
        return $cache
    }
    New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null
    Write-Host '== downloading the widescreen patch'
    Invoke-WebRequest -Uri $pnachUrl -OutFile $cache
    if ((Get-FileHash $cache -Algorithm SHA256).Hash -ne $pnachSha256) {
        Remove-Item $cache -Force
        throw 'the widescreen patch did not match the pinned SHA-256'
    }
    return $cache
}

if ($Pnach -and -not $Widescreen) { throw '-Pnach only applies with -Widescreen' }
if (-not (Test-Path $Iso)) { throw "$Iso does not exist" }
$Iso = (Resolve-Path $Iso).Path

$bash = @(
    "$env:ProgramFiles\Git\bin\bash.exe",
    "$env:ProgramFiles\Git\usr\bin\bash.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $bash) { throw 'Git Bash not found. Install Git for Windows.' }

if (-not (Test-Path (Join-Path $Vendor '.git'))) {
    throw "the recompiler is not in $Vendor. Run scripts\windows\setup.ps1 first."
}

Write-Host '== checking the disc'
& python (Join-Path $Root 'scripts\verify-disc.py') $Iso
if ($LASTEXITCODE -ne 0) { throw 'the disc check failed, nothing was built' }

$port = (Join-Path $Vendor 'scripts\port.sh') -replace '\\', '/'
$isoPosix = $Iso -replace '\\', '/'
$vendorPosix = $Vendor -replace '\\', '/'
$keyFile = Join-Path $Vendor "games\$Name\keys.ini"
$fresh = -not (Test-Path $keyFile)
$portArgs = @("'$Name'", "'$isoPosix'", '--native-only')
if ($Widescreen) {
    $patchFile = Get-WidescreenPatch -LocalPath $Pnach
    $patchPosix = $patchFile -replace '\\', '/'
    $portArgs += @('--widescreen', "--pnach '$patchPosix'")
}
if ($Frames -gt 0) { $portArgs = @('--frames', "$Frames") + $portArgs }

Write-Host "== recompiling and building $Name"
& $bash -lc "cd '$vendorPosix' && bash '$port' $($portArgs -join ' ')"
if ($LASTEXITCODE -ne 0) { throw 'the build failed, see the output above' }

# A folder with no key file has never been played, so the preset may go in
# without overwriting anyone's bindings.
$keyPreset = Join-Path $Root 'config\keys.ini'
if ($fresh -and (Test-Path $keyPreset)) {
    Copy-Item $keyPreset $keyFile
    Write-Host "== key preset in games\$Name\keys.ini"
}

Set-Content -Path (Join-Path $Vendor "games\$Name\source.txt") -Value $Iso
Write-Host ''
Write-Host 'done. play it with:'
Write-Host '  powershell -ExecutionPolicy Bypass -File scripts\windows\play.ps1'
