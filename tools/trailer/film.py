#!/usr/bin/env python3
"""Films the Brelm trailer in the game and splices it: picture, the game's own sound, the voices and the music.

Double-click "tools/trailer/Film the Brelm trailer.bat" on Windows, or:
  python tools/trailer/film.py [--draft] [--shots a,b] [--splice-only] [--res 1920x1080] [--root D:\\BrelmTrailer]

What it does, in order:
  1. gets Godot and ffmpeg into --root if they are not there (Windows), and imports the game once;
  2. runs the game with film=<shots> (tools/trailer/director.gd) through Godot's Movie Maker, which draws every
     frame in full however long it takes, with the sound that belongs to it. Shots are filmed a few to a run;
  3. keeps each finished shot as its own clip (clips/<shot>.mkv) and throws its thousands of pictures away;
  4. cuts the clips together by timeline.json, lays in the voices and the music, and writes Brelm-trailer.mp4.

A shot already filmed is kept until what makes it changes, or --again, or until it is named in --shots. Voices and music not there yet are
left out and named at the end, so a cut can be made at any time.
"""
import argparse, hashlib, json, os, re, shutil, subprocess, sys, threading, time, urllib.request, wave, zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
GAME = HERE.parent.parent
WIN = os.name == "nt"
FFMPEG_URL = "https://github.com/BtbN/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl.zip"
RATE = 48000


def say(*a):
    print(time.strftime("%H:%M:%S"), *a, flush=True)


def fetch(url, to):
    say("downloading", url)
    tmp = to.with_suffix(".part")
    with urllib.request.urlopen(url) as r, open(tmp, "wb") as f:
        shutil.copyfileobj(r, f, 1 << 20)
    tmp.replace(to)


def find_godot(args):
    if args.godot:
        return Path(args.godot)
    feat = re.search(r'config/features=PackedStringArray\("([0-9.]+)"', (GAME / "project.godot").read_text(encoding="utf-8"))
    ver = {"4.6": "4.6.3"}.get(feat.group(1), feat.group(1)) if feat else "4.6.3"
    for root in (args.root, Path("D:/BrelmBench")):
        exe = root / f"godot-{ver}" / f"Godot_v{ver}-stable_win64_console.exe"
        if exe.exists():
            return exe
    if not WIN:
        sys.exit("say where Godot is with --godot")
    exe = args.root / f"godot-{ver}" / f"Godot_v{ver}-stable_win64_console.exe"
    z = args.root / "godot.zip"
    fetch(f"https://github.com/godotengine/godot/releases/download/{ver}-stable/Godot_v{ver}-stable_win64.exe.zip", z)
    zipfile.ZipFile(z).extractall(exe.parent)
    z.unlink()
    return exe


def find_ffmpeg(args):
    got = args.ffmpeg or shutil.which("ffmpeg")
    if got:
        return str(got)
    exe = args.root / "ffmpeg" / "ffmpeg.exe"
    if not exe.exists():
        if not WIN:
            sys.exit("ffmpeg is needed")
        exe.parent.mkdir(parents=True, exist_ok=True)
        z = args.root / "ffmpeg.zip"
        fetch(FFMPEG_URL, z)
        with zipfile.ZipFile(z) as f:
            name = next(n for n in f.namelist() if n.endswith("bin/ffmpeg.exe"))
            exe.write_bytes(f.read(name))
        z.unlink()
    return str(exe)


def game_env(args, tag):
    env = dict(os.environ)
    home = args.root / "user" / tag           # never the player's own worlds and settings
    home.mkdir(parents=True, exist_ok=True)
    env["APPDATA" if WIN else "XDG_DATA_HOME"] = str(home)
    return env


def import_game(args):
    """The editor's own pass over the files: the first time, and again whenever any was added or changed."""
    seen = hashlib.sha1()
    for d, dirs, files in os.walk(GAME):
        dirs[:] = sorted(x for x in dirs if not x.startswith(".") and x not in ("tools", "docs", "dist"))
        for f in sorted(files):
            if not f.endswith((".uid", ".import", ".md")) and f != "override.cfg":
                seen.update(f"{Path(d, f).relative_to(GAME).as_posix()} {os.path.getsize(os.path.join(d, f))}\n".encode())
    mark = GAME / ".godot" / "trailer_import.txt"
    if mark.exists() and mark.read_text() == seen.hexdigest():
        return
    say("importing the game's files (the first time a few minutes, later only what is new)")
    subprocess.run([str(args.godot), "--headless", "--path", str(GAME), "--import"], env=game_env(args, "import"),
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if (GAME / ".godot" / "imported").exists():
        mark.write_text(seen.hexdigest())


def recipe(args, shot):
    """What a shot was made from, as a few letters: when they differ from the clip's, it is filmed again."""
    parts = re.split(r"(?m)^(?=func )", (HERE / "shots.gd").read_text(encoding="utf-8"))
    ids = {s["id"] for s in args.tl["shots"]}
    name = lambda t: (re.match(r"func (\w+)", t) or [0, ""])[1]
    code = [re.sub(r"(?m)^##.*$", "", t).strip() for t in parts if name(t) not in ids or name(t) == shot["id"]]
    code += [(HERE / f).read_text(encoding="utf-8") for f in ("hand.gd", "director.gd")]
    code += [(GAME / "scripts" / f).read_text(encoding="utf-8") for f in ("enemy.gd", "level.gd")]     # (the game's own that shows most in a fight)
    return hashlib.sha1("\n".join(code + [str(shot["len"]), str(args.tl["seed"]), str(args.size), str(args.skip)]).replace("\r", "").encode()).hexdigest()[:12]


def stale(args, shot):
    try:
        return json.loads((args.clips / f"{shot['id']}.json").read_text()).get("recipe") != recipe(args, shot)
    except (OSError, ValueError):
        return True


def film(args, shots, tag):
    """One run of the game over some shots; each is encoded and its pictures thrown away as soon as it is done."""
    run = args.out / ("run_" + tag)
    shutil.rmtree(run, ignore_errors=True)
    run.mkdir(parents=True)
    w, h = args.size
    cmd = [str(args.godot), "--path", str(GAME), "--write-movie", str(run / "f.png"), "--fixed-fps", "60", "--disable-vsync",
           "--windowed", *args.engine_args, "--", "level=12", f"seed={args.tl['seed']}",
           "film=" + ",".join(shots), "out=" + str(run), f"res={w}x{h}"]
    if args.skip > 1:
        cmd.append(f"skip={args.skip}")
    if args.draft:
        cmd.append("light=1")
    if args.wrap:
        cmd = args.wrap.split() + cmd
    log = open(run / "game.log", "w")
    proc = subprocess.Popen(cmd, env=game_env(args, tag), stdout=log, stderr=subprocess.STDOUT)
    done, swept = {}, 0

    def marks():
        try:
            return json.loads((run / "marks.json").read_text())
        except (OSError, ValueError):
            return {"shots": [], "done": False}

    def sweep():
        nonlocal swept
        m = marks()
        for s in m["shots"]:
            if s["id"] not in done:
                picture(args, run, s)
                done[s["id"]] = s
                say("filmed", s["id"])
        # The pictures between the shots are of no use; they go as soon as it is known that they are not in one
        sure = m.get("rolling", -1)
        upto = sure if sure >= 0 else m.get("frames", 0)
        for i in range(swept, upto):
            (run / f"f{i:08d}.png").unlink(missing_ok=True)
        swept = max(swept, upto)

    while proc.poll() is None:
        time.sleep(1.0)
        sweep()
    sweep()
    log.close()
    missing = [s for s in shots if s not in done]
    wav = run / "f.wav"
    if done and wav.exists():
        for s in done.values():
            sound(args, wav, s)
    for f in run.glob("f*.png"):
        f.unlink()
    wav.unlink(missing_ok=True)
    if missing:
        say("NOT FILMED:", ", ".join(missing), "- see", run / "game.log")
    return missing


def ff(args, *a):
    r = subprocess.run([args.ffmpeg, "-hide_banner", "-loglevel", "error", "-y", *map(str, a)], capture_output=True, text=True)
    if r.returncode:
        sys.exit("ffmpeg: " + r.stderr[-2000:])


def picture(args, run, s):
    n = s["to"] - s["from"]
    ff(args, "-framerate", 60, "-start_number", s["from"], "-i", run / "f%08d.png", "-frames:v", n,
       "-c:v", "libx264", "-preset", "veryfast", "-crf", 10 if not args.draft else 20, "-pix_fmt", "yuv444p" if not args.draft else "yuv420p",
       args.clips / f"{s['id']}.mkv")
    s = dict(s, recipe=recipe(args, next(x for x in args.tl["shots"] if x["id"] == s["id"])))
    (args.clips / f"{s['id']}.json").write_text(json.dumps(s, indent=1))


def sound(args, wav, s):
    """The game's sound of one shot, by frame: Godot writes the same length of sound for every frame it draws."""
    ff(args, "-ss", f"{s['from'] / 60:.5f}", "-t", f"{(s['to'] - s['from']) / 60:.5f}", "-i", wav, "-ac", 2, "-ar", RATE, args.clips / f"{s['id']}.wav")


# ------------------------------------------------------------------ the cut

def find_voice(args, v):
    if "file" in v:
        f = GAME / v["file"]
        return f if f.exists() else None
    for d in args.voices:
        for ext in (".wav", ".ogg"):
            f = d / (v["key"] + ext)
            if f.exists():
                return f
    return None


def level(args, f, want):
    """The gain (dB) that brings a shot's sound to a mean level: wind and steps are far below a gun in the game, as in life."""
    r = subprocess.run([args.ffmpeg, "-hide_banner", "-i", str(f), "-af", "volumedetect", "-f", "null", "-"], capture_output=True, text=True)
    mean, peak = (float(re.search(k + r"_volume: (-?[0-9.]+|-inf)", r.stderr).group(1)) for k in ("mean", "max"))
    return 0.0 if mean < -90 else round(max(-20.0, min(want - mean, -6.0 - peak, 28.0)), 1)


def splice(args):
    tl, left = args.tl, []
    total = float(tl["length"])
    w, h = args.size
    inp, chain, pics, game = [], [], [], []
    n = 0
    at = 0.0
    frames = 0
    for s in tl["shots"]:
        clip, meta = args.clips / f"{s['id']}.mkv", args.clips / f"{s['id']}.json"
        end = round((at + s["len"]) * 60)
        count = end - frames                 # whole frames, never drifting from the music
        if not clip.exists():
            left.append("shot " + s["id"])
            inp += ["-f", "lavfi", "-t", f"{count / 60:.5f}", "-i", f"color=black:s={w}x{h}:r=60"]
            chain.append(f"[{n}:v]format=yuv420p,setsar=1[v{n}]")
            pics.append(f"[v{n}]")
            n += 1
        else:
            m = json.loads(meta.read_text())
            skip = round(m["handle"] * 60)
            inp += ["-i", clip]
            chain.append(f"[{n}:v]trim=start_frame={skip}:end_frame={skip + count},setpts=PTS-STARTPTS,fps=60,scale={w}:{h}:flags=lanczos,format=yuv420p,setsar=1[v{n}]")
            pics.append(f"[v{n}]")
            n += 1
            snd = args.clips / f"{s['id']}.wav"
            if snd.exists() and s.get("gain", 0) > -60:
                # Each shot's sound starts a hair before its picture and runs on a little after, as an editor would lay it
                pre, post = float(s.get("pre", 0.04)), float(s.get("post", 0.12))
                pre = min(pre, at, m["handle"])
                post = min(post, m["handle"])
                inp += ["-i", snd]
                ln = s["len"] + pre + post
                gain = level(args, snd, s["level"]) if "level" in s else s.get("gain", 0)
                chain.append(f"[{n}:a]atrim={m['handle'] - pre:.4f}:{m['handle'] + s['len'] + post:.4f},asetpts=PTS-STARTPTS,"
                             f"volume={gain}dB,afade=t=in:d={max(pre, .01):.3f},afade=t=out:st={ln - post:.3f}:d={post:.3f},"
                             f"adelay={round((at - pre) * 1000)}:all=1[a{n}]")
                game.append(f"[a{n}]")
                n += 1
        frames = end
        at += s["len"]
    chain.append("".join(pics) + f"concat=n={len(pics)}:v=1:a=0[cut]")
    out_at = float(tl.get("fade_out", total))
    chain.append(f"[cut]fade=t=in:d=1.2,fade=t=out:st={out_at}:d=0.5[pic]" if out_at < total else "[cut]fade=t=in:d=1.2[pic]")

    fmt = f"aformat=sample_rates={RATE}:channel_layouts=stereo"
    voices = []
    for v in tl["voices"]:
        f = find_voice(args, v)
        if f is None:
            left.append("voice " + v["key"])
            continue
        inp += ["-i", f]
        # A close, dry voice set a little into the land: the low rumble out, evened, and the faintest air behind it
        # (the quiet before its first word is taken off, so "at" is when it is heard)
        chain.append(f"[{n}:a]{fmt},silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.03,highpass=f=75,acompressor=threshold=-22dB:ratio=3:attack=8:release=140,loudnorm=I=-17:TP=-2:LRA=7,"
                     f"aresample={RATE},aecho=0.9:0.5:38|71|113:0.10|0.07|0.045,volume={v.get('gain', 0) + 4}dB,alimiter=limit=0.8:level=false,adelay={round(v['at'] * 1000)}:all=1[a{n}]")
        voices.append(f"[a{n}]")
        n += 1
    silence = f"anullsrc=r={RATE}:cl=stereo,atrim=0:{total}"
    def bus(parts, name):
        chain.append(f"{silence}[z{name}]")
        chain.append("".join([f"[z{name}]", *parts]) + f"amix=inputs={len(parts) + 1}:normalize=0:duration=first[{name}]")
    bus(game, "game")
    bus(voices, "voice")
    chain.append("[voice]asplit=3[voice0][duck1][duck2]")
    mus = tl.get("music")
    # (The song is the author's own and is not in the repository: put it beside the film, or say where with --music)
    song = next((f for f in [Path(args.music) if args.music else None, args.root / mus["file"], args.root / "music" / mus["file"],
                             HERE / "music" / mus["file"]] if f and f.exists()), None)
    if song and song.exists():
        inp += ["-i", song]
        # "hush": [[from, to, how loud]]: the song steps back for what someone in the game itself says
        hush = "*".join(f"(1-{1 - lo}*clip((t-{a - 0.3:.2f})/0.3,0,1)*clip(({b + 0.5:.2f}-t)/0.5,0,1))" for a, b, lo in mus.get("hush", []))
        hush = f",volume='{hush}':eval=frame" if hush else ""
        chain.append(f"[{n}:a]{fmt},volume={mus.get('gain', 0)}dB{hush},atrim=0:{total},apad=whole_dur={total}[song]")
        n += 1
    else:
        left.append("the music")
        chain.append(f"{silence}[song]")
    chain.append("[song][duck1]sidechaincompress=threshold=0.02:ratio=4:attack=60:release=450[song1]")
    chain.append("[game][duck2]sidechaincompress=threshold=0.02:ratio=2.5:attack=40:release=350[game1]")
    chain.append(f"[song1][game1][voice0]amix=inputs=3:normalize=0,atrim=0:{total},alimiter=limit=0.89:level=false:attack=3:release=80[mix]")
    (args.out / "graph.txt").write_text(";\n".join(chain))

    raw = args.out / "mix.wav"
    ff(args, *inp, "-filter_complex", ";".join(chain), "-map", "[mix]", "-ar", RATE, raw,
       "-map", "[pic]", "-c:v", "libx264", "-preset", "slow" if not args.draft else "veryfast", "-crf", 16 if not args.draft else 24,
       "-r", 60, "-t", total, args.out / "picture.mp4")
    # To the loudness that the video sites play at (-14 LUFS), by one even gain and no pumping
    r = subprocess.run([args.ffmpeg, "-hide_banner", "-i", str(raw), "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True)
    loud = float(re.findall(r"I:\s+(-?[0-9.]+) LUFS", r.stderr)[-1])
    gain = max(-12.0, min(12.0, -14.0 - loud))
    final = args.out / ("Brelm-trailer-draft.mp4" if args.draft else "Brelm-trailer.mp4")
    ff(args, "-i", args.out / "picture.mp4", "-i", raw, "-map", "0:v", "-map", "1:a", "-c:v", "copy",
       "-af", f"volume={gain:.2f}dB,alimiter=limit=0.89:level=false", "-ar", RATE, "-c:a", "aac", "-b:a", "320k", "-movflags", "+faststart", final)
    say(f"the mix was {loud:.1f} LUFS, brought to -14")
    say("written:", final)
    if left:
        say("not in it yet:", "; ".join(left))
    return final


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", type=Path, default=Path("D:/BrelmTrailer") if WIN and Path("D:/").exists() else Path.home() / "BrelmTrailer")
    ap.add_argument("--out", type=Path)
    ap.add_argument("--godot"); ap.add_argument("--ffmpeg")
    ap.add_argument("--res", default="")
    ap.add_argument("--draft", action="store_true", help="small, rough and quick, to see that it all works")
    ap.add_argument("--skip", type=int, default=0, help="draw only every so many frames (drafts)")
    ap.add_argument("--shots", default="", help="film only these (the rest are kept as they are)")
    ap.add_argument("--again", action="store_true", help="film every shot anew")
    ap.add_argument("--splice-only", action="store_true")
    ap.add_argument("--film-only", action="store_true")
    ap.add_argument("--per-run", type=int, default=6, help="shots to one start of the game")
    ap.add_argument("--jobs", type=int, default=1, help="games at once (about 4 GB of memory each)")
    ap.add_argument("--voices", type=Path, action="append", default=[], help="where the Voices app keeps work/trailer")
    ap.add_argument("--music", default="")
    ap.add_argument("--wrap", default="", help=argparse.SUPPRESS)
    ap.add_argument("--engine-args", default="", help=argparse.SUPPRESS)
    args = ap.parse_args()
    args.out = args.out or args.root / ("draft" if args.draft else "film")
    args.clips = args.out / "clips"
    args.clips.mkdir(parents=True, exist_ok=True)
    args.size = tuple(int(x) for x in (args.res or ("640x360" if args.draft else "1920x1080")).split("x"))
    args.skip = args.skip or (4 if args.draft else 1)
    args.engine_args = args.engine_args.split()
    args.tl = json.loads((HERE / "timeline.json").read_text(encoding="utf-8"))
    args.voices += [HERE / "voices", GAME / "tools/voices/work/trailer", args.root / "voices", Path("D:/BrelmVoices/work/trailer")]
    args.ffmpeg = find_ffmpeg(args)
    if not args.splice_only:
        args.godot = find_godot(args)
        import_game(args)
        want = [s["id"] for s in args.tl["shots"]]
        if args.shots:
            want = [s for s in args.shots.split(",") if s]
        elif not args.again:
            want = [s["id"] for s in args.tl["shots"] if stale(args, s) or not (args.clips / f"{s['id']}.wav").exists()]
        runs = [want[i:i + args.per_run] for i in range(0, len(want), args.per_run)]
        gate = threading.Semaphore(args.jobs)
        bad = []
        def one(i, r):
            with gate:
                say("filming", ", ".join(r))
                bad.extend(film(args, r, str(i)))
        # Movie Maker films at the project's own window size, whatever it is asked for: this says another, while it runs
        over = GAME / "override.cfg"
        over.write_text("[display]\nwindow/size/viewport_width=%d\nwindow/size/viewport_height=%d\n" % args.size)
        ts = [threading.Thread(target=one, args=(i, r)) for i, r in enumerate(runs)]
        try:
            [t.start() for t in ts]
            [t.join() for t in ts]
        finally:
            over.unlink(missing_ok=True)
        if bad:
            say("these shots did not come out:", ", ".join(bad))
    if not args.film_only:
        splice(args)


if __name__ == "__main__":
    main()
