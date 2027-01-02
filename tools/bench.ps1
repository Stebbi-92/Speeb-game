# Brelm performance bench on a Windows PC with a graphics card (the real frame-time numbers).
# The easy way: double-click "tools\Brelm Benchmark.bat" in the game folder. It runs the overhaul's
# three scenes one after another (about 25 minutes, most of it raising the world each time) and opens the report.
#
# By hand, from PowerShell in the game folder:
#   powershell -ExecutionPolicy Bypass -File tools\bench.ps1 [-Mode suite|towns|townab|hesk|storm|raid-alone|route|soak|arms|foes]
#       [-Res 1920x1080] [-Root D:\BrelmBench] [-Engine 4.3] [-Windowed]
#       [-Forms old]   (any scene: the Ash Stalker in its old panther body, for a before-and-after)
#   full   everything the overhaul's roadmap needs, in one go ("tools\Brelm Benchmark - Full.bat", about 75 minutes):
#          a short warm-up if the shaders are cold, the towns walk with the new buildings and the old, Saint Hesk's
#          at noon, the night storm, the great raid, the same with the old forms,
#          the foe and gun first-build stutters, and a memory soak (-SoakMin, 10 here). Its report adds the phase
#          gates, the before-and-afters, where the raid's frames go, load times and memory growth.
#   suite  Saint Hesk's Crossing at noon, then a night ash storm on the road, then a great raid
#   hesk   a walk through Saint Hesk's market and both ring streets at noon (240 s)
#   towns  the new town buildings inside and out: Cinderwick's boiling house and a home, Saint Hesk's inn and two
#          townhouses (in at the door, up the stair, round the upper floor), then Hesk's inner ring street (240 s)
#   townab the towns walk twice, with the new town buildings and then with the old ones, for a before-and-after
#          ("tools\Brelm Town Benchmark.bat" runs this)
#   storm  the bench route at 23:00 in an ash storm, the night's forms coming on (300 s; -Weather rain for rain)
#   check  the playtest check ("tools\Brelm Playtest Check.bat", about 10 minutes): a picture tour of one world
#          (call=debug_pccheck: brain-shot falls, blood, tar and bile, the fallen star and a nest, Saint Hesk's wall
#          and gates, the barred gate's knock prompt), pictures of the shooting range, then the great raid cut to
#          240 s (all three waves; -Secs for another length, -NoRaid to leave it out). Writes one report and a zip
#          of it and the pictures, to send back.
#   -Report <folder>,<folder>...  write a report again from runs already made (no game is started)
#   card   (0.53) the 4 GB graphics card check ("tools\Brelm Benchmark - 4 GB card.bat", about 20 minutes): the towns walk
#          and the great raid, with video memory split into pictures and shapes, against a card budget of 3.5 GB
#          (what a 4 GB card has left after Windows and the desktop), as well as the frame budget
#   raid-alone  a great raid at a camp off Cinderwick, with no guest (330 s). A guest's copy of the game on the same
#          PC took the processor's time from it, so the co-op raid is no longer run here (27 December 2026)
#
# Downloads the Godot the game is made for into -Root once (or -Engine, for another), imports the game once
# per engine, then runs each scene in a window and writes the CSV, hitch list and summary to
# -Root\out\<mode>-<time>\, and a report of the whole run to -Root\out\report-<time>.md. Uses its own user
# folder, so your own worlds, characters and settings are never touched. Don't use the PC while it runs.
# The very first run also compiles the shaders, so its numbers are a little worse: run it twice and keep the second.
param(
    [string]$Root = "",
    [string]$Game = "",
    [string]$Mode = "suite",
    [string]$Res = "1920x1080",
    [string]$Engine = "",
    [string]$Weather = "",
    [string]$Forms = "",
    [int]$Seed = 1111,
    [int]$Secs = 0,
    [int]$SoakMin = 0,
    [string[]]$Report = @(),
    [int]$Port = 24690,
    [switch]$Windowed,
    [switch]$NoRaid
)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$Report = @($Report | ForEach-Object { $_ -split ',' } | Where-Object { $_.Trim() -ne "" } | ForEach-Object { $_.Trim() })   # (from a .bat: one comma-separated word)
if ($Mode -eq "check" -and $Secs -le 0) { $Secs = 240 }   # the raid's three waves come at 1, 101 and 201 s
if ($SoakMin -le 0) { $SoakMin = if ($Mode -eq "full") { 10 } else { 30 } }
if ($Root -eq "") { $Root = if (Test-Path "D:\") { "D:\BrelmBench" } else { Join-Path $env:LOCALAPPDATA "BrelmBench" } }
if ($Game -eq "") { $Game = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path }
if (-not (Test-Path "$Game\project.godot")) { throw "No game at $Game (unzip or clone the branch there first)" }
New-Item -ItemType Directory -Force -Path $Root | Out-Null

$reportOnly = $Report.Count -gt 0
# The engine: the one project.godot names (4.3 is 4.3-stable, 4.6 is 4.6.3-stable), unless -Engine says
if ($Engine -eq "") {
    $feat = (Select-String -Path "$Game\project.godot" -Pattern 'config/features=PackedStringArray\("([0-9.]+)"').Matches
    $Engine = if ($feat.Count -gt 0) { $feat[0].Groups[1].Value } else { "4.3" }
    if ($Engine -eq "4.6") { $Engine = "4.6.3" }
}
$gdir = Join-Path $Root "godot-$Engine"
if (-not $reportOnly) {
$godot = Join-Path $gdir "Godot_v$Engine-stable_win64_console.exe"
if (-not (Test-Path $godot)) {
    Write-Host "Downloading Godot $Engine (once)..."
    Invoke-WebRequest "https://github.com/godotengine/godot/releases/download/$Engine-stable/Godot_v$Engine-stable_win64.exe.zip" -OutFile "$Root\godot.zip"
    Expand-Archive "$Root\godot.zip" -DestinationPath $gdir -Force
    Remove-Item "$Root\godot.zip"
}
$mark = "$Game\.godot\bench_engine.txt"
# The engine and the game's files as they stand (how many, and the newest): a new or changed script or asset since
# the last import (a class_name script merged in, say) imports again, or the world cannot load and the run measures
# the title screen
function Get-GameSig {
    $files = @(Get-ChildItem -Path $Game -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '\\\.(godot|git)\\' })
    $newest = ($files | ForEach-Object { $_.LastWriteTimeUtc.Ticks } | Measure-Object -Maximum).Maximum
    return "$Engine|$($files.Count)|$newest"
}
$sig = Get-GameSig
if (-not (Test-Path "$Game\.godot\imported") -or -not (Test-Path $mark) -or (Get-Content $mark -Raw).Trim() -ne $sig) {
    Write-Host "Importing the game's files for Godot $Engine (when they have changed, a few minutes)..."
    $ErrorActionPreference = "Continue"
    & $godot --headless --path $Game --import 2>&1 | Out-File "$Root\import.log"
    $ErrorActionPreference = "Stop"
    Set-Content -Path $mark -Value (Get-GameSig)   # (after: the import writes its own .import files beside the assets)
}
}

# Its own user folders: Godot keeps user:// under %APPDATA%
$userHost = Join-Path $Root "userdata"
New-Item -ItemType Directory -Force -Path $userHost | Out-Null
$coldShaders = -not (Get-ChildItem -Recurse -Directory -Filter "shader_cache" $userHost -ErrorAction SilentlyContinue)

# The game's own process under the console wrapper (whose memory is what counts)
function Get-GameProcess([int]$wrapperId) {
    $kid = Get-CimInstance Win32_Process -Filter "ParentProcessId=$wrapperId AND Name LIKE 'Godot%'" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($kid) { return Get-Process -Id $kid.ProcessId -ErrorAction SilentlyContinue }
    return Get-Process -Id $wrapperId -ErrorAction SilentlyContinue
}

function Invoke-Bench([string]$m) {
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $out = Join-Path $Root "out\$m-$stamp"
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    $csv = ($out -replace '\\', '/') + "/perf.csv"
    $start = @("level=12")
    # raid-alone: the great raid; raid-oldforms: the same with the Ash Stalker in its old body
    if ($m -like "raid*") {
        $start = @("host=$Port", "begin=12", "name=Host")
    }
    # towns-new and towns-old: the towns walk with the new town buildings, and with the old
    $bm = $m
    $extra = @()
    if ($m -eq "towns-new") { $bm = "towns"; $extra += "townart=1" }
    if ($m -eq "towns-old") { $bm = "towns"; $extra += "townart=0" }
    if ($m -like "raid*") { $bm = "raid" }
    $runSecs = $Secs
    if ($m -eq "warm") { $bm = "towns"; $runSecs = 60 }
    $opts = @("seed=$Seed", "bench=$bm", "perf=`"$csv`"", "secs=$runSecs", "soak_min=$SoakMin", "res=$Res") + $extra
    if ($Windowed) { $opts += "windowed=1" }
    if ($Weather -ne "") { $opts += "weather=$Weather" }
    if ($Forms -ne "") { $opts += "forms=$Forms" }
    elseif ($m -eq "raid-oldforms") { $opts += "forms=old" }
    if ($m -like "raid*") { $opts += "guests=0" }
    $gargs = @("--path", "`"$Game`"", "--") + $start + $opts
    Write-Host ""
    Write-Host "== $m : raising the world (a minute or two), then the run =="
    $env:APPDATA = $userHost
    $p = Start-Process -FilePath $godot -ArgumentList $gargs -PassThru -NoNewWindow `
        -RedirectStandardOutput "$out\game.log" -RedirectStandardError "$out\game.err.log"
    # The whole process's memory, as Windows counts it, every two seconds
    $peakWs = [long]0; $peakPriv = [long]0; $t0 = Get-Date
    while (-not $p.HasExited) {
        $gp = Get-GameProcess $p.Id
        if ($gp) {
            $gp.Refresh()
            $peakWs = [Math]::Max($peakWs, $gp.PeakWorkingSet64)
            $peakPriv = [Math]::Max($peakPriv, $gp.PrivateMemorySize64)
        }
        Start-Sleep -Seconds 2
        if (((Get-Date) - $t0).TotalMinutes -gt 60) { Stop-Process -Id $p.Id -Force; break }
    }
    $mins = ((Get-Date) - $t0).TotalMinutes
    $sumFile = "$out\perf.csv.summary.json"
    if (-not (Test-Path $sumFile)) {
        Write-Host "The $m bench did not finish. See $out\game.log"
        return [pscustomobject]@{ mode = $m; ok = $false; out = $out }
    }
    $s = Get-Content $sumFile -Raw | ConvertFrom-Json
    $s | Add-Member -NotePropertyName win_peak_working_set_mb -NotePropertyValue ([Math]::Round($peakWs / 1MB)) -Force
    $s | Add-Member -NotePropertyName win_peak_private_mb -NotePropertyValue ([Math]::Round($peakPriv / 1MB)) -Force
    $s | ConvertTo-Json -Depth 6 | Set-Content $sumFile
    Write-Host ("{0}: avg {1} fps, 1% low {2} fps | frame avg {3} ms, p95 {4}, p99 {5}, max {6} | GPU avg {7} ms, p95 {8} | hitches>50ms {9}" -f `
        $m, $s.fps_avg, $s.fps_1pct_low, $s.avg_ms, $s.p95_ms, $s.p99_ms, $s.max_ms, $s.gpu_avg_ms, $s.gpu_p95_ms, $s.hitches_over_50ms)
    Write-Host ("   memory: peak {0} MB in use (private {1} MB), video {2} MB | {3:N1} min | {4}" -f `
        $s.win_peak_working_set_mb, $s.win_peak_private_mb, $s.video_mb_end, $mins, $s.route)
    return [pscustomobject]@{ mode = $m; ok = $true; out = $out; s = $s }
}

# The playtest check's pictures: a game started on one of the debug hooks, its log kept, given at most $mins minutes
function Invoke-Pictures([string]$name, [string[]]$userArgs, [int]$mins) {
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $out = Join-Path $Root "out\$name-$stamp"
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    $env:APPDATA = $userHost
    $env:SHOT_OUT = ($out -replace '\\', '/') + "/pc"
    Get-ChildItem -Recurse -Filter "shot_*.png" $userHost -ErrorAction SilentlyContinue | Remove-Item -Force
    $w, $h = $Res -split 'x'
    $gargs = @("--path", "`"$Game`"", "--resolution", "${w}x${h}", "--") + $userArgs
    Write-Host ""
    Write-Host "== $name : starting (raising the world can take a minute or two) =="
    $t0 = Get-Date
    $p = Start-Process -FilePath $godot -ArgumentList $gargs -PassThru -NoNewWindow `
        -RedirectStandardOutput "$out\game.log" -RedirectStandardError "$out\game.err.log"
    while (-not $p.HasExited) {
        Start-Sleep -Seconds 2
        if (((Get-Date) - $t0).TotalMinutes -gt $mins) {
            Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
            Get-CimInstance Win32_Process -Filter "ParentProcessId=$($p.Id)" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
            Write-Host "   stopped after $mins minutes"
            break
        }
    }
    $env:SHOT_OUT = ""
    # shots= saves into the game's user folder: brought over beside the rest
    Get-ChildItem -Recurse -Filter "shot_*.png" $userHost -ErrorAction SilentlyContinue | ForEach-Object { Move-Item $_.FullName (Join-Path $out "pc_$($_.Name)") -Force }
    $log = @(Get-Content "$out\game.log" -ErrorAction SilentlyContinue) + @(Get-Content "$out\game.err.log" -ErrorAction SilentlyContinue)
    $errs = @($log | Where-Object { $_ -match 'SCRIPT ERROR' })
    $said = @($log | Where-Object { $_ -match '^(PCCHECK|shot \d)' })
    $pics = @(Get-ChildItem -Filter "*.png" $out -ErrorAction SilentlyContinue)
    foreach ($l in $said) { Write-Host "   $l" }
    Write-Host ("   {0} pictures, {1} script errors, {2:N1} min" -f $pics.Count, $errs.Count, ((Get-Date) - $t0).TotalMinutes)
    return [pscustomobject]@{ name = $name; out = $out; said = $said; errs = $errs; pics = $pics;
        done = (($log -match 'PCCHECK done').Count -gt 0) -or ($name -eq "range" -and $pics.Count -gt 0) }
}

$results = @()
$pictures = @()
if ($reportOnly) {
    # Runs already made: each folder's name says its scene (towns-new-20261225-002707 is towns-new)
    foreach ($d in $Report) {
        $sf = Join-Path $d "perf.csv.summary.json"
        $nm = (Split-Path $d -Leaf) -replace '-\d{8}-\d{6}$', ''
        if (Test-Path $sf) { $results += [pscustomobject]@{ mode = $nm; ok = $true; out = $d; s = (Get-Content $sf -Raw | ConvertFrom-Json) } }
        else { $results += [pscustomobject]@{ mode = $nm; ok = $false; out = $d } }
    }
    $coldShaders = $false
} else {
    $modes = if ($Mode -eq "suite") { @("hesk", "towns", "storm", "raid-alone") }
        elseif ($Mode -eq "card") { @("towns", "raid-alone") }
        elseif ($Mode -eq "townab") { @("towns-new", "towns-old") }
        elseif ($Mode -eq "check") { if ($NoRaid) { @() } else { @("raid-alone") } }
        elseif ($Mode -eq "full") { @("towns-new", "towns-old", "hesk", "storm", "raid-alone", "raid-oldforms", "foes", "arms", "soak") }
        else { @($Mode) }
    if ($Mode -eq "full" -and $coldShaders) {
        # The first run on a PC compiles every shader as it goes: a short walk first, so the measured runs are warm
        $null = Invoke-Bench "warm"
        $coldShaders = $false
    }
    if ($Mode -eq "check") {
        $pictures += Invoke-Pictures "tour" @("level=12", "seed=$Seed", "call=debug_pccheck") 8
        $pictures += Invoke-Pictures "range" @("level=13", "call=debug_look", "shots=16,22") 3
    }
    foreach ($m in $modes) { $results += Invoke-Bench $m }
}

# For the overhaul's roadmap: the phase gates, the before-and-afters, and what later phases are planned against
function Get-RoadmapLines($results) {
    $by = @{}
    foreach ($r in $results) { if ($r.ok) { $by[$r.mode] = $r.s } }
    $out = @()
    if ($by.Count -lt 2) { return $out }
    function Pct($a, $b) { if ($b -and [double]$b -ne 0) { return "{0:+0;-0;0}%" -f ((([double]$a) - [double]$b) / [double]$b * 100) } return "-" }
    function FpsOk($s) { return ($s.fps_avg -ge 60) -and ($s.fps_1pct_low -ge 45) }
    function Cost($s, $what) { foreach ($c in $s.costs) { if ($c[0] -eq $what) { return $c } } return $null }
    $out += "", "## For the roadmap", ""
    # The Phase 1 gate: the towns of step 1 and the raid with the Ash Stalker, against the budget
    $out += "### Phase 1 gate (budget: 60 fps average, 1% low 45, under 4 GB)", ""
    foreach ($k in @("towns-new", "hesk", "raid-alone")) {
        if ($by.ContainsKey($k)) {
            $s = $by[$k]
            $v = if ((FpsOk $s) -and $s.win_peak_working_set_mb -lt 4096) { "passes" } else { "does not pass" }
            $out += "- ${k}: $($s.fps_avg) fps average, $($s.fps_1pct_low) at the 1% low, $($s.win_peak_working_set_mb) MB peak: $v"
        }
    }
    $out += "", "### Before and after", ""
    if ($by.ContainsKey("towns-new") -and $by.ContainsKey("towns-old")) {
        $n = $by["towns-new"]; $o = $by["towns-old"]
        $out += "- Town buildings (new against old): average fps $(Pct $n.fps_avg $o.fps_avg), 1% low $(Pct $n.fps_1pct_low $o.fps_1pct_low), video memory $([Math]::Round($n.video_mb_end - $o.video_mb_end)) MB, draw calls at most $($n.scene.draw_calls_peak) against $($o.scene.draw_calls_peak)"
    }
    if ($by.ContainsKey("raid-alone") -and $by.ContainsKey("raid-oldforms")) {
        $n = $by["raid-alone"]; $o = $by["raid-oldforms"]
        $cn = Cost $n "foe:rusher"; $co = Cost $o "foe:rusher"
        $rush = if ($cn -and $co) { ", an Ash Stalker's step $($cn[3]) $([char]0xB5)s against $($co[3]) $([char]0xB5)s" } else { "" }
        $out += "- Forms drawn in code (new against old body): average fps $(Pct $n.fps_avg $o.fps_avg), 1% low $(Pct $n.fps_1pct_low $o.fps_1pct_low), hitches $($n.hitches_over_50ms) against $($o.hitches_over_50ms)$rush"
    }
    $base = if ($by.ContainsKey("raid-alone")) { "raid-alone" } else { "" }
    if ($base -ne "") {
        $s = $by[$base]
        $out += "", "### Where the raid's frames go ($base, ms of each second, $([char]0xB5)s a call)", ""
        foreach ($c in ($s.costs | Select-Object -First 10)) { $out += "- $($c[0]): $($c[1]) ms/s, $($c[3]) $([char]0xB5)s a call" }
        $gpuShare = if ($s.avg_ms -gt 0) { [Math]::Round($s.gpu_avg_ms / $s.avg_ms * 100) } else { 0 }
        $out += "- The card's share of the frame: $gpuShare% (near 100% the card is the limit; well under, the scripts are)"
    }
    $out += "", "### Loading", ""
    foreach ($k in @("towns-new", "raid-alone")) {
        if ($by.ContainsKey($k) -and $by[$k].load_spent) {
            # (0.53) the time spent in each stage, as the game measured it
            $steps = @($by[$k].load_spent.PSObject.Properties | ForEach-Object { [pscustomobject]@{ n = $_.Name; d = [double]$_.Value } })
            $slow = ($steps | Sort-Object d -Descending | Select-Object -First 3 | ForEach-Object { "{0} {1:N1} s" -f $_.n, $_.d }) -join ", "
            $out += "- ${k}: the world ready in $($by[$k].world_ready_s) s; the longest stages: $slow"
        } elseif ($by.ContainsKey($k) -and $by[$k].load_stages) {
            # (a summary from before 0.53: each stretch between two stages' last times, named for the later one)
            $st = $by[$k].load_stages.PSObject.Properties | Sort-Object { [double]$_.Value }
            $prev = 0.0; $steps = @()
            foreach ($p in $st) { $steps += [pscustomobject]@{ n = $p.Name; d = [double]$p.Value - $prev }; $prev = [double]$p.Value }
            $slow = ($steps | Sort-Object d -Descending | Select-Object -First 3 | ForEach-Object { "{0} {1:N1} s" -f $_.n, $_.d }) -join ", "
            $out += "- ${k}: the world ready in $($by[$k].world_ready_s) s; the longest stages: $slow"
        }
    }
    if ($by.ContainsKey("soak") -and $by["soak"].soak_mem -and $by["soak"].soak_mem.Count -ge 2) {
        $m = $by["soak"].soak_mem
        $f = $m[0]; $l = $m[$m.Count - 1]
        $mins = ([double]$l[0] - [double]$f[0]) / 60.0
        $per10 = if ($mins -gt 0) { [Math]::Round(([double]$l[1] - [double]$f[1]) / $mins * 10, 1) } else { 0 }
        $out += "", "### Memory over time (soak)", ""
        $out += "- Over $([Math]::Round($mins)) min: memory $($f[1]) MB to $($l[1]) MB ($per10 MB each 10 min), nodes $($f[3]) to $($l[3]). A steady climb means a leak."
    }
    if ($by.ContainsKey("foes") -and $by["foes"].foes_spawn_ms) {
        $fl = $by["foes"].foes_spawn_ms.PSObject.Properties | Sort-Object { -[double]$_.Value[0] } | Select-Object -First 6
        $out += "", "### First appearances (stutters)", ""
        $out += "- Slowest foes to make the first time (ms): " + (($fl | ForEach-Object { "$($_.Name) $($_.Value[0])" }) -join ", ")
    }
    if ($by.ContainsKey("arms") -and $by["arms"].arms_first_build_ms) {
        $al = $by["arms"].arms_first_build_ms.PSObject.Properties | Sort-Object { -[double]$_.Value } | Select-Object -First 6
        if (-not ($by.ContainsKey("foes"))) { $out += "", "### First appearances (stutters)", "" }
        $out += "- Slowest guns to build the first time (ms): " + (($al | ForEach-Object { "$($_.Name) $($_.Value)" }) -join ", ")
    }
    return $out
}

# The report: one table for the run, against the overhaul's budget (60 fps at 1080p, under 4 GB)
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$rep = Join-Path $Root "out\report-$stamp.md"
$first = ($results | Where-Object { $_.ok } | Select-Object -First 1)
$lines = @("# Brelm bench, $(Get-Date -Format 'yyyy-MM-dd HH:mm')", "")
if ($first) {
    $lines += "Game $((Select-String -Path "$Game\project.godot" -Pattern 'config/version="([^"]+)"').Matches[0].Groups[1].Value), engine $($first.s.engine), $($first.s.renderer)"
    $lines += "GPU: $($first.s.gpu) | CPU: $($first.s.cpu) | picture: $($first.s.scene.picture) | seed $Seed"
    if ($coldShaders) { $lines += "", "First run on this PC: shaders were compiled during it. Run again for the warm numbers." }
}
$lines += "", "| Scene | Avg fps | 1% low fps | Frame p95 ms | Frame p99 ms | Max ms | GPU avg ms | GPU p95 ms | Hitches >50 ms | Peak memory MB | Video MB (pictures / shapes) | Foes at most | Folk near at most | Budget |"
$lines += "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"
foreach ($r in $results) {
    if (-not $r.ok) { $lines += "| $($r.mode) | did not finish, see $($r.out)\game.log |||||||||||||"; continue }
    $s = $r.s
    $fpsOk = ($s.fps_avg -ge 60) -and ($s.fps_1pct_low -ge 45)
    $memOk = ($s.win_peak_working_set_mb -lt 4096)
    $verdict = @()
    if ($fpsOk) { $verdict += "fps ok" } else { $verdict += "fps under" }
    if ($memOk) { $verdict += "memory ok" } else { $verdict += "memory over" }
    # (0.53) A 4 GB card has about 3.5 GB for the game once Windows and the desktop have theirs
    if ($s.video_mb_end -lt 3584) { $verdict += "4 GB card ok" } else { $verdict += "4 GB card over" }
    $split = if ($null -ne $s.texture_mb_end) { " ($($s.texture_mb_end) / $($s.buffer_mb_end))" } else { "" }
    $lines += "| $($r.mode) | $($s.fps_avg) | $($s.fps_1pct_low) | $($s.p95_ms) | $($s.p99_ms) | $($s.max_ms) | $($s.gpu_avg_ms) | $($s.gpu_p95_ms) | $($s.hitches_over_50ms) | $($s.win_peak_working_set_mb) | $($s.video_mb_end)$split | $($s.scene.foes_peak) | $($s.scene.folk_near_peak) | $($verdict -join ', ') |"
}
$lines += "", "Budget: an average of 60 fps with the slowest 1% of frames at 45 fps or better, under 4 GB of memory in use, and under 3.5 GB of video memory (a 4 GB card).",
    "If the GPU's time is near the whole frame's, the card is the limit; if it is well under, the CPU (scripts, physics) is.", ""
foreach ($r in $results) { $lines += "- $($r.mode): $($r.out)" }
$lines += Get-RoadmapLines $results
if ($Mode -eq "check") {
    $raid = $results | Where-Object { $_.mode -eq "raid-alone" } | Select-Object -First 1
    $top = @("", "## Playtest check", "")
    if ($raid -and $raid.ok) {
        $v = if (($raid.s.fps_avg -ge 60) -and ($raid.s.fps_1pct_low -ge 45)) { "PASSES" } else { "DOES NOT PASS" }
        $top += "- Raid gate (60 fps average, 45 at the 1% low), $Secs s: $v with $($raid.s.fps_avg) average and $($raid.s.fps_1pct_low) at the 1% low, $($raid.s.hitches_over_50ms) hitches over 50 ms, $($raid.s.scene.foes_peak) foes at most."
    } elseif ($raid) { $top += "- Raid: did not finish, see $($raid.out)\game.log" }
    else { $top += "- Raid: left out (-NoRaid)" }
    foreach ($pc in $pictures) {
        $state = if ($pc.done) { "finished" } else { "DID NOT FINISH" }
        $top += "- Pictures, $($pc.name): $state, $($pc.pics.Count) pictures, $($pc.errs.Count) script errors ($($pc.out))"
        foreach ($l in $pc.said) { $top += "    - $l" }
        foreach ($l in ($pc.errs | Select-Object -First 5)) { $top += "    - $l" }
    }
    $top += "", "Look at each picture for: bodies that fall limp and lie on the ground (not through it), blood where the rounds went in and out, black tar and yellow-green bile lying flat on the ground, the star's crater glowing at night, the nest a grown mound (not a ball), Saint Hesk's wall and gates built of stone with the gate open by day, and at night the gate shut with Knock at the gate on screen."
    $at = [Array]::FindIndex([string[]]$lines, [Predicate[string]]{ param($x) $x -like "| Scene*" })
    if ($at -lt 1) { $at = $lines.Count }
    $lines = $lines[0..($at - 1)] + $top + @("") + $(if ($at -lt $lines.Count) { $lines[$at..($lines.Count - 1)] } else { @() })
}
$lines | Set-Content $rep
Write-Host ""
Write-Host "Report: $rep"
if ($Mode -eq "check") {
    # One zip to send back: the report, every picture, and the logs and summaries (the raid's CSVs too, they are small)
    $zip = Join-Path $Root "out\playtest-check-$stamp.zip"
    $stage = Join-Path $Root "out\playtest-check-$stamp"
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Copy-Item $rep $stage
    foreach ($pc in $pictures) { Copy-Item $pc.out (Join-Path $stage $pc.name) -Recurse }
    foreach ($r in $results) { Copy-Item $r.out (Join-Path $stage $r.mode) -Recurse }
    Compress-Archive -Path "$stage\*" -DestinationPath $zip -Force
    Remove-Item $stage -Recurse -Force
    Write-Host ""
    Write-Host "Done. Drop this one file into the project thread: $zip"
    Write-Host "(or paste the report's text: $rep)"
    Start-Process explorer.exe "/select,`"$zip`"" -ErrorAction SilentlyContinue
} else {
Write-Host "Send the report and the out\ folders from this run (zipped) back to the project."
}
