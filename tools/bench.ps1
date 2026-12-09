# Brelm performance bench on a Windows PC with a graphics card (the real frame-time numbers).
# Run from PowerShell, with this branch of the game unzipped or cloned at -Game:
#   powershell -ExecutionPolicy Bypass -File tools\bench.ps1 -Game D:\BrelmBench\game [-Mode route|soak|arms] [-Res 2560x1440]
# Downloads Godot 4.3 into -Root once, imports the game once, then runs the bench in a window and
# writes the CSV, hitch list and summary to -Root\out\<mode>-<time>\. Uses its own user folder, so
# your own worlds, characters and settings are never touched. Don't use the PC while it runs.
# Run the route twice: the first run also compiles shaders (cold), the second shows the warm game.
param(
    [string]$Root = "D:\BrelmBench",
    [string]$Game = "",
    [string]$Mode = "route",
    [string]$Res = "2560x1440",
    [int]$Seed = 1111,
    [int]$Secs = 300,
    [int]$SoakMin = 30,
    [switch]$Windowed
)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
if ($Game -eq "") { $Game = Join-Path $Root "game" }
if (-not (Test-Path "$Game\project.godot")) { throw "No game at $Game (unzip or clone the branch there first)" }
New-Item -ItemType Directory -Force -Path $Root | Out-Null

$godot = Join-Path $Root "godot\Godot_v4.3-stable_win64_console.exe"
if (-not (Test-Path $godot)) {
    Write-Host "Downloading Godot 4.3 (once)..."
    Invoke-WebRequest "https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_win64.exe.zip" -OutFile "$Root\godot.zip"
    Expand-Archive "$Root\godot.zip" -DestinationPath "$Root\godot" -Force
    Remove-Item "$Root\godot.zip"
}
if (-not (Test-Path "$Game\.godot\imported")) {
    Write-Host "Importing the game's files (first time only, a few minutes)..."
    $ErrorActionPreference = "Continue"
    & $godot --headless --path $Game --import 2>&1 | Out-File "$Root\import.log"
    $ErrorActionPreference = "Stop"
}

$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$out = Join-Path $Root "out\$Mode-$stamp"
New-Item -ItemType Directory -Force -Path $out | Out-Null
# Its own user folder: Godot keeps user:// under %APPDATA%
$env:APPDATA = Join-Path $Root "userdata"
New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null

$csv = ($out -replace '\\', '/') + "/perf.csv"
$gargs = @("--path", $Game, "--resolution", $Res)
if (-not $Windowed) { $gargs = @("--fullscreen") + $gargs }
$gargs += @("--", "level=12", "seed=$Seed", "bench=$Mode", "perf=$csv", "secs=$Secs", "soak_min=$SoakMin")
Write-Host "Running the $Mode bench (world load first, then the run)..."
$ErrorActionPreference = "Continue"
$t0 = Get-Date
& $godot @gargs 2>&1 | Tee-Object -FilePath "$out\game.log" | Select-String "^PERF|SCRIPT ERROR"
Write-Host ("Done in {0:N1} minutes. Results in {1}" -f ((Get-Date) - $t0).TotalMinutes, $out)
if (Test-Path "$out\perf.csv.summary.json") {
    $s = Get-Content "$out\perf.csv.summary.json" | ConvertFrom-Json
    Write-Host ("world ready {0} s | avg {1} ms | p95 {2} ms | p99 {3} ms | max {4} ms | hitches>50ms {5}" -f $s.world_ready_s, $s.avg_ms, $s.p95_ms, $s.p99_ms, $s.max_ms, $s.hitches_over_50ms)
    Write-Host ("video memory {0} MB | static {1} MB (peak {2}) | {3}" -f $s.video_mb_end, $s.static_mb_end, $s.static_mb_peak, $s.route)
}
