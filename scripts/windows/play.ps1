# Runs the build that build.ps1 made.
#
#   powershell -ExecutionPolicy Bypass -File scripts\windows\play.ps1
#   ... -Ntsc -Scale 2
#
# -Ntsc forces 60 Hz timing. The PAL disc also has a 60 Hz switch in the game's
# Options menu, which is the cleaner way to get it.

param(
    [string]$Name = 'spyvsspy',
    [switch]$Ntsc,
    [int]$Scale = 0,
    [switch]$Fullscreen,
    [string]$Vendor = ""
)

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
if (-not $Vendor) { $Vendor = Join-Path $Root 'vendor\ps2-native-recomp' }

$run = Join-Path $Vendor "build\native-$Name\ps2run.exe"
$game = Join-Path $Vendor "games\$Name"
if (-not (Test-Path $run)) { throw "no build for $Name. Run scripts\windows\build.ps1 first." }

$sourceFile = Join-Path $game 'source.txt'
$iso = if (Test-Path $sourceFile) { (Get-Content $sourceFile -Raw).Trim() } else { Join-Path $game 'disc.iso' }
if (-not (Test-Path $iso)) {
    throw "the disc image is gone: it was at $iso. Build again with -Iso."
}

$keyPreset = Join-Path $Root 'config\keys.ini'
$keyFile = Join-Path $game 'keys.ini'
if ((Test-Path $keyPreset) -and -not (Test-Path $keyFile)) { Copy-Item $keyPreset $keyFile }

if ($Scale -gt 0) { $env:PS2_SCALE = "$Scale" }
$env:PS2_WINDOW_TITLE = 'Spy vs. Spy'

$runArgs = @('--disc', $iso, '--window', '--game-dir', $game, '--memcard', (Join-Path $game "$Name.ps2"), '--no-record')
if ($Ntsc) { $runArgs += '--ntsc' }
if ($Fullscreen) { $runArgs += '--fullscreen' }

Write-Host "== $(Split-Path -Leaf $iso)"
& $run @runArgs
