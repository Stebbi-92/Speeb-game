#!/usr/bin/env python3
"""Brelm's voice renderer. Works through manifest.json and records every line in its speaker's own voice
with VoxCPM2, saving its progress after every clip so it can be stopped and started at any time.

    python render_voices.py            the next thing to do (the same as "go"); run.bat does this
    python render_voices.py status     where it stands: per stage, voices and lines, done and left, time left

How it goes:
  1. Stage 1 first (the people the player hears most, and everyone with a talk window).
  2. Each voice is designed from its written description: three candidates, the clearest picked.
     New voices wait for approval (review.html shows them). "approve-all" takes the picks;
     "approve <voice> <n>" takes candidate n instead; "redesign <voice>" makes three new ones.
  3. Every line of every approved voice is rendered by cloning that voice, checked by a speech recogniser
     and retaken if the words come out wrong. Lines that never pass are kept but listed for a listen.
  4. When a stage is done it is packed into upload/brelm-voices-stage<N>.zip. Upload it, then run
     "uploaded <N>"; only then does the next stage start.
  Voices still waiting for voice facts in the manifest are skipped until a newer manifest has them.

Other commands: design, render, review, pack, uploaded <N>, recheck, approve-all, approve, redesign,
                samples (the test pack in samples.json; see samples.py), ab (a comparison; see ab.py).
    The control page: python gui.py (or gui.bat) shows all of this in a browser.
Options: --manifest PATH (default: manifest.json beside this file), --work DIR (default: work beside it),
         --stage N (work on that stage now, ignoring the order), --device cuda|cpu,
         --no-review (keep every voice's automatic pick without waiting for approval).
         --no-wait (end when only voices waiting for approval are left; by default it waits for your picks).
"""
from __future__ import annotations

import argparse
import difflib
import html
import json
import os
import re
import shutil
import sqlite3
import sys
import time
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
CANDIDATES = 3          # voice designs per voice
TRIALS = 2              # more of their own lines each candidate says, for choosing between them (a shout where they have one)
TAKES = 3               # attempts per line before it is kept for a listen
PASS = 0.90             # how closely the recogniser's words must match the line
TARGET_DBFS = -20.0     # loudness every clip is brought to (RMS)
# How lines are made (Stefan's pick "E" from the listening test, Dec 24): 25 diffusion steps, and Hi-Fi cloning
# (the voice's reference clip together with its exact words) for plain lines. A line with a style note (a shout,
# "urgent") uses reference-only cloning instead: Hi-Fi copies the reference's calm delivery and lost the words.
# A clip made with other settings is made again; voices approved before the change are kept.
STEPS = int(os.environ.get("BRELM_STEPS", "25"))
CFG = 2.0               # guidance: how hard the model holds to the description and voice (1.0 to 3.0)
HIFI = True             # Hi-Fi cloning for plain lines
SETTINGS = f"steps{STEPS}-hifi"
# The control page (gui.py) writes work/settings.json; its values win over the ones above.
EDITABLE = {"steps": ("STEPS", int), "cfg": ("CFG", float), "hifi": ("HIFI", bool), "candidates": ("CANDIDATES", int),
            "trials": ("TRIALS", int), "takes": ("TAKES", int), "pass": ("PASS", float)}


def settings_name() -> str:
    """The name clips are stamped with; a clip with another name is recorded again."""
    return f"steps{STEPS}" + ("" if CFG == 2.0 else f"-cfg{CFG:g}") + ("-hifi" if HIFI else "-ref")


def load_settings(work: Path) -> dict:
    global SETTINGS
    for name, v in DEFAULTS.items():   # a setting taken out of the file goes back to its default
        globals()[name] = v
    p = work / "settings.json"
    try:
        d = json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}
    except Exception:
        d = {}
    for k, (name, kind) in EDITABLE.items():
        if k in d:
            globals()[name] = kind(d[k])
    SETTINGS = settings_name()
    return current_settings()


DEFAULTS = {name: globals()[name] for name, _ in EDITABLE.values()}

# Jobs that record one group of lines ahead of the rest of their stage (go --focus NAME; a button on the
# control page). Only the voices that speak those lines are designed, only those lines recorded, and the
# job ends when they are done; nothing is packed. A plain go then carries on with everything else.
FOCUS = {
    "wounded": ("Wound and fear lines: hurt townsfolk, bandits and the Unlit",
                lambda l: l["voice"].startswith("road.")
                or any(str(t).split(" ")[0] in ("wounded", "unlit", "bandit") for t in l.get("tags", []))),
}

# Running for days (see README, "Long runs"):
LINE_ERRORS = 3         # errors (not crashes) on one line before it is set aside as failed
RELOAD_AFTER = 4        # lines in a row that error before the model is loaded afresh
RECYCLE_AFTER = int(os.environ.get("BRELM_RECYCLE", "400"))    # lines made before the process hands over to a fresh one (exit RECYCLE), to keep memory clean
HANG_SECS = int(os.environ.get("BRELM_HANG_SECS", str(20 * 60)))    # no progress for this long: the process ends itself (exit HUNG) and is started again
MIN_FREE_GB = 1.5       # less free disk than this pauses it until there is room
EXIT_RECYCLE, EXIT_HUNG = 75, 76   # run.bat and the control page start it again at once on these


def keep_awake(on: bool):
    """Windows: don't let the PC sleep while it works (the screen may still turn off)."""
    if os.name != "nt":
        return
    try:
        import ctypes
        ctypes.windll.kernel32.SetThreadExecutionState(0x80000000 | (0x00000001 if on else 0))
    except Exception:
        pass


def current_settings() -> dict:
    return {k: globals()[name] for k, (name, kind) in EDITABLE.items()} | {"name": SETTINGS}


# ---------------------------------------------------------------------------------------------- state
class State:
    """Everything the renderer knows, in one SQLite file, written after every step."""

    def __init__(self, path: Path):
        path.parent.mkdir(parents=True, exist_ok=True)
        self.db = sqlite3.connect(path, timeout=30, check_same_thread=False)   # the control page serialises its use
        # The control page reads while the renderer writes: WAL lets both go on without "database is locked"
        try:
            self.db.execute("pragma journal_mode=wal")
            self.db.execute("pragma busy_timeout=30000")
        except sqlite3.DatabaseError:
            pass
        self.db.executescript("""
        create table if not exists voices (id text primary key, desc text, status text, chosen int,
            scores text, approved_desc text, updated real);
        create table if not exists clips (id text primary key, voice text, stage int, status text, score real,
            takes int, secs real, render_secs real, path text, heard text, updated real);
        create table if not exists meta (k text primary key, v text);
        """)
        cols = [r[1] for r in self.db.execute("pragma table_info(clips)")]
        if "settings" not in cols:   # older state: its clips were made at 10 steps, reference-only
            self.db.execute("alter table clips add column settings text default 'steps10'")
        self.db.commit()

    def get(self, k, default=None):
        r = self.db.execute("select v from meta where k=?", (k,)).fetchone()
        return r[0] if r else default

    def put(self, k, v):
        self.db.execute("insert or replace into meta values (?,?)", (k, str(v)))
        self.db.commit()

    def voice(self, vid):
        r = self.db.execute("select id, desc, status, chosen, scores, approved_desc from voices where id=?", (vid,)).fetchone()
        return dict(zip(["id", "desc", "status", "chosen", "scores", "approved_desc"], r)) if r else None

    def set_voice(self, vid, **kw):
        cur = self.voice(vid) or {"id": vid, "desc": "", "status": "", "chosen": 0, "scores": "[]", "approved_desc": ""}
        cur.update(kw)
        self.db.execute("insert or replace into voices values (?,?,?,?,?,?,?)",
                        (vid, cur["desc"], cur["status"], cur["chosen"], cur["scores"], cur["approved_desc"], time.time()))
        self.db.commit()

    def clip(self, cid):
        r = self.db.execute("select status, score, takes, path, settings from clips where id=?", (cid,)).fetchone()
        return dict(zip(["status", "score", "takes", "path", "settings"], r)) if r else None

    def set_clip(self, cid, voice, stage, status, score, takes, secs, render_secs, path, heard):
        self.db.execute("insert or replace into clips (id, voice, stage, status, score, takes, secs, render_secs, path, "
                        "heard, updated, settings) values (?,?,?,?,?,?,?,?,?,?,?,?)",
                        (cid, voice, stage, status, score, takes, secs, render_secs, path, heard, time.time(), SETTINGS))
        self.db.commit()

    def avg_render_secs(self):
        r = self.db.execute("select avg(render_secs) from (select render_secs from clips where render_secs > 0 "
                            "and settings=? order by updated desc limit 200)", (SETTINGS,)).fetchone()
        return r[0] or 11.0   # about what a line takes at 25 steps on an RTX 3070


# ---------------------------------------------------------------------------------------------- text check
ONES = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen " \
       "seventeen eighteen nineteen".split()
TENS = "_ _ twenty thirty forty fifty sixty seventy eighty ninety".split()


def num_words(n: int) -> str:
    if n < 20:
        return ONES[n]
    if n < 100:
        return TENS[n // 10] + ("" if n % 10 == 0 else " " + ONES[n % 10])
    if n < 1000:
        return ONES[n // 100] + " hundred" + ("" if n % 100 == 0 else " and " + num_words(n % 100))
    if n < 1_000_000:
        return num_words(n // 1000) + " thousand" + ("" if n % 1000 == 0 else " " + num_words(n % 1000))
    return str(n)


NEGATIVES = {"not", "no", "never", "nothing", "nobody", "none", "don't", "won't", "can't", "isn't", "ain't",
             "didn't", "doesn't", "wasn't", "aren't", "couldn't", "shouldn't", "wouldn't", "nor"}


def words(s: str) -> list[str]:
    s = s.lower().replace("’", "'").replace("-", " ")
    s = re.sub(r"\d+", lambda m: " " + num_words(int(m.group())) + " ", s)
    s = re.sub(r"[^a-z' ]+", " ", s)
    return [w.strip("'") for w in s.split() if w.strip("'")]


def _key(w: str) -> str:
    """The recogniser writes "week's" as "weeks" and "Wall's" as "Wall": compare words without it."""
    w = w.removesuffix("'s")
    return w[:-1] if len(w) > 3 and w.endswith("s") and not w.endswith("ss") else w


def names(text: str) -> str:
    """Capitalised words that don't start a sentence: Brelm's names, given to the recogniser as hints."""
    out = []
    for m in re.finditer(r"(?<![.!?]\s)(?<!^)\b([A-Z][a-z’']+)", text.strip()):
        out.append(m.group(1).replace("’", "'"))
    return " ".join(dict.fromkeys(out))


def match(said: str, heard: str) -> float:
    a, b = words(said), words(heard)
    if not a:
        return 1.0
    score = difflib.SequenceMatcher(None, [_key(w) for w in a], [_key(w) for w in b]).ratio()
    # A dropped or added "not" turns the line around, however small the difference looks
    if sorted(w for w in a if w in NEGATIVES) != sorted(w for w in b if w in NEGATIVES):
        score = min(score, 0.5)
    return score


# ---------------------------------------------------------------------------------------------- audio
def finish(wav, sr):
    """Trim silence, bring to a common loudness, soft edges. Dry and mono: the game places it in the world."""
    import numpy as np
    x = np.asarray(wav, dtype=np.float32).reshape(-1)
    if x.size == 0:
        return x
    env = np.abs(x)
    gate = 10 ** (-45 / 20) * max(env.max(), 1e-6)
    idx = np.nonzero(env > gate)[0]
    if idx.size:
        pad = int(0.06 * sr)
        x = x[max(0, idx[0] - pad): idx[-1] + pad]
    rms = float(np.sqrt(np.mean(x ** 2))) or 1e-6
    x = x * (10 ** (TARGET_DBFS / 20) / rms)
    peak = float(np.abs(x).max()) or 1.0
    if peak > 0.89:
        x = x * (0.89 / peak)
    f = min(int(0.01 * sr), x.size // 2)
    if f > 0:
        ramp = np.linspace(0.0, 1.0, f, dtype=np.float32)
        x[:f] *= ramp
        x[-f:] *= ramp[::-1]
    return x


def write_ogg(path: Path, x, sr):
    import soundfile as sf
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp.ogg")
    # In blocks of a second: libsndfile 1.2.2's Vorbis writer overflows its stack on one call of 15 s or more
    # (it killed the run on Windows with 0xC00000FD on every long quest paragraph)
    with sf.SoundFile(str(tmp), "w", sr, 1, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(x), sr):
            f.write(x[i:i + sr])
    os.replace(tmp, path)


def write_wav(path: Path, x, sr):
    import soundfile as sf
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp.wav")
    sf.write(str(tmp), x, sr, subtype="PCM_16")
    os.replace(tmp, path)


# ---------------------------------------------------------------------------------------------- engines
class Engines:
    """VoxCPM2 and the speech recogniser, loaded on first use."""

    def __init__(self, device: str | None, cache: Path):
        self.device, self.cache = device, cache
        self._tts = self._asr = None
        self.asr_kind = None

    fake = bool(os.environ.get("BRELM_VOICE_FAKE"))   # tests: a tone instead of a voice, the words heard back as said

    @property
    def tts(self):
        if self._tts is None and self.fake:
            class _F:
                class tts_model:
                    sample_rate = 48000
            self._tts = _F()
        if self._tts is None:
            print("Loading VoxCPM2 …", flush=True)
            from voxcpm import VoxCPM
            self._tts = VoxCPM.from_pretrained("openbmb/VoxCPM2", load_denoiser=False, optimize=False,
                                               cache_dir=str(self.cache), device=self.device)
        return self._tts

    @property
    def sr(self) -> int:
        return int(self.tts.tts_model.sample_rate)

    def say(self, text: str, ref: Path | None = None, ref_text: str | None = None, steps: int | None = None,
            cfg: float | None = None):
        """Speech for these words: designed from a description in the text, or cloned from ref; with ref_text (the
        reference's exact words) as Hi-Fi cloning."""
        kw = {"reference_wav_path": str(ref)} if ref else {}
        if ref and ref_text:
            kw.update(prompt_wav_path=str(ref), prompt_text=ref_text)
        if self.fake:
            import numpy as np
            import random
            time.sleep(float(os.environ.get("BRELM_VOICE_FAKE_DELAY", "0")))
            if random.random() < float(os.environ.get("BRELM_VOICE_FAKE_ERR", "0")):
                raise RuntimeError("stand-in model error")
            if os.environ.get("BRELM_VOICE_FAKE_HANG") and random.random() < 0.05:
                time.sleep(10_000)
            self._said = re.sub(r"^\([^)]*\)", "", text)
            n = int(48000 * (0.4 + 0.33 * len(words(self._said))))
            return (0.2 * np.sin(np.arange(n) * 2 * np.pi * 180 / 48000)).astype(np.float32)
        return self.tts.generate(text=text, cfg_value=CFG if cfg is None else cfg,
                                 inference_timesteps=STEPS if steps is None else steps, **kw)

    def hear(self, wav, sr, hint: str = "") -> str | None:
        """What a listener hears, or None if no recogniser is installed (then every take passes)."""
        import numpy as np
        if self.fake:
            return self._said
        if self._asr is None and self.asr_kind is None:
            try:
                from faster_whisper import WhisperModel
                # On the CPU by default: on an 8 GB card beside VoxCPM2 it slows every line down
                dev = os.environ.get("BRELM_ASR_DEVICE", "cpu")
                self._asr = WhisperModel("small.en", device=dev, compute_type="float16" if dev == "cuda" else "int8",
                                         download_root=str(self.cache / "whisper"))
                self.asr_kind = "faster"
            except Exception:
                try:
                    import whisper
                    self._asr = whisper.load_model("small.en", download_root=str(self.cache / "whisper"))
                    self.asr_kind = "openai"
                except Exception:
                    self.asr_kind = "none"
                    print("! No speech recogniser installed (pip install faster-whisper): takes are not checked.")
        if self.asr_kind == "none":
            return None
        x = np.asarray(wav, dtype=np.float32).reshape(-1)
        if sr != 16000:   # for the recogniser only
            try:
                from math import gcd
                from scipy.signal import resample_poly
                g = gcd(16000, sr)
                x = resample_poly(x, 16000 // g, sr // g).astype(np.float32)
            except ImportError:
                n = int(len(x) * 16000 / sr)
                x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x).astype(np.float32)
        if self.asr_kind == "faster":
            segs, _ = self._asr.transcribe(x, language="en", beam_size=5, hotwords=hint or None)
            return " ".join(s.text for s in segs).strip()
        return self._asr.transcribe(x, language="en", fp16=False)["text"].strip()


# ---------------------------------------------------------------------------------------------- the work
class Renderer:
    def __init__(self, args):
        # --trailer: the trailer's own voice and lines (trailer.json), never the game's: recorded into the same
        # work folder, but never packed, never counted in a stage, and each kept take also written as
        # work/trailer/<key>.wav (48 kHz mono, dry) for the trailer's film script
        self.trailer = bool(getattr(args, "trailer", False))
        self.manifest_path = Path(args.manifest) if not self.trailer else HERE / "trailer.json"
        self.m = json.loads(self.manifest_path.read_text(encoding="utf-8"))
        if self.trailer:
            self._trailer_fill(Path(args.manifest))
        self._m_mtime = self.manifest_path.stat().st_mtime
        self.work = Path(args.work)
        load_settings(self.work)
        self.state = State(self.work / "state.db")
        self.eng = Engines(args.device, Path(os.environ.get("BRELM_VOICE_CACHE", self.work / "cache")))
        self.load_descriptions()
        self.lines = self.m["lines"]
        self.forced_stage = args.stage
        self.auto_approve = args.no_review
        self.no_wait = getattr(args, "no_wait", False)
        self.focus = getattr(args, "focus", "") or ""
        if self.focus and self.focus not in FOCUS:
            sys.exit(f"Unknown focus '{self.focus}' (there is: {', '.join(FOCUS)})")

    def _trailer_fill(self, game_manifest: Path):
        """trailer.json has only voices and lines: the rest comes from the game's manifest."""
        try:
            g = json.loads(game_manifest.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            g = {}
        self.m.setdefault("clip_id", g.get("clip_id", "md5(voice + newline + text)[:16]"))
        self.m.setdefault("voice_of_person", {})
        self.m["stages"] = {str(s): "The trailer" for s in {int(v["stage"]) for v in self.m["voices"]}}

    def trailer_dir(self) -> Path:
        return self.work / "trailer"

    def trailer_keep(self, l, x, sr):
        """A new take of a trailer line: kept in work/trailer/takes/, and made the one in use
        (work/trailer/<key>.wav, 48 kHz mono)."""
        import numpy as np
        if sr != 48000:
            n = int(round(len(x) * 48000 / sr))
            x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x).astype(np.float32)
        key = l.get("key") or l["id"]
        take = self.trailer_dir() / "takes" / f"{key}_{time.strftime('%Y%m%d_%H%M%S')}.wav"
        write_wav(take, x, 48000)
        shutil.copyfile(take, self.trailer_dir() / f"{key}.wav")

    def load_descriptions(self):
        """The manifest's voices, with the descriptions changed on the control page (work/descriptions.json) in
        place of theirs. Read again between rounds of work, so a change made while it runs is designed that run.
        A newer manifest (new lines from GitHub, put in by the control page) is read again here too: its new
        voices are designed and its new lines recorded in the same run, without a restart."""
        try:
            mt = self.manifest_path.stat().st_mtime
            if mt != getattr(self, "_m_mtime", mt) and not self.trailer:
                m = json.loads(self.manifest_path.read_text(encoding="utf-8"))
                self.m, self.lines, self._m_mtime = m, m["lines"], mt
                print(f"New lines: the manifest now has {len(m['voices'])} voices and {len(m['lines'])} lines.", flush=True)
        except (OSError, ValueError, KeyError):
            pass   # half written or unreadable: keep the one in hand and look again next round
        self.voices = {v["id"]: v for v in self.m["voices"]}
        try:
            for vid, d in json.loads((self.work / "descriptions.json").read_text(encoding="utf-8")).items():
                if vid in self.voices and d.strip():
                    self.voices[vid] = {**self.voices[vid], "description": d.strip(), "edited": True}
        except (FileNotFoundError, ValueError):
            pass

    # -- talking to the control page (gui.py): work/live.json says what it is doing, work/control.json asks it to
    #    pause, carry on or stop. Both are read and written between clips, so it works however it was started.
    def live(self, phase: str, **kw):
        self._live = {"pid": os.getpid(), "phase": phase, "at": time.time(), "settings": SETTINGS, **kw}
        self._write_live()

    def _write_live(self):
        if not getattr(self, "_live", None):
            return
        self._live["beat"] = time.time()
        p = self.work / "live.json"
        tmp = p.with_suffix(".tmp")
        try:
            tmp.write_text(json.dumps(self._live, ensure_ascii=False), encoding="utf-8")
            os.replace(tmp, p)
        except OSError:
            pass   # the page reading it at that instant on Windows: the next beat writes it

    def heartbeat(self):
        """A beat every few seconds while a long line is being made, so the page knows it is alive."""
        import threading

        def beat():
            while True:
                time.sleep(4)
                self._write_live()
                at = (getattr(self, "_live", None) or {}).get("at", time.time())
                if time.time() - at > HANG_SECS and self._live.get("phase") in ("recording", "designing", "comparing", "samples"):
                    msg = f"No progress for {HANG_SECS // 60} minutes on {self._live.get('voice')}: {self._live.get('text', '')[:60]}"
                    self._log_error(msg)
                    print(f"\n! {msg}. Ending this run so it can start fresh.", flush=True)
                    self.live("hung", was=self._live.get("phase"))
                    os._exit(EXIT_HUNG)   # current_line stays set: the next run counts it like a crash
        threading.Thread(target=beat, daemon=True).start()

    def _log_error(self, msg: str):
        try:
            with open(self.work / "errors.log", "a", encoding="utf-8") as f:
                f.write(f"--- {time.strftime('%Y-%m-%d %H:%M:%S')}\n{msg}\n")
        except OSError:
            pass

    def wait_for_disk(self):
        while True:
            try:
                free = shutil.disk_usage(self.work).free / 1e9
            except OSError:
                return
            if free >= MIN_FREE_GB:
                return
            print(f"! Only {free:.1f} GB free on the disk. Waiting for room (free some space; it carries on by itself).", flush=True)
            self.live("paused", reason=f"disk nearly full ({free:.1f} GB free)")
            for _ in range(30):
                time.sleep(1)
                self.checkpoint()

    def recover(self, e: Exception):
        """After an error inside the model: free the graphics memory; reload the model if it keeps happening."""
        import gc
        import traceback
        self._log_error("".join(traceback.format_exception(type(e), e, e.__traceback__)))
        oom = "out of memory" in str(e).lower()
        self._errors_in_a_row = getattr(self, "_errors_in_a_row", 0) + 1
        try:
            import torch
            gc.collect()
            if torch.cuda.is_available():
                torch.cuda.empty_cache()
        except Exception:
            pass
        if self._errors_in_a_row >= RELOAD_AFTER:
            print("! Several lines in a row failed: loading the model afresh.", flush=True)
            self.eng._tts = None
            gc.collect()
            self._errors_in_a_row = 0
            self._reloads = getattr(self, "_reloads", 0) + 1
            if self._reloads >= 3:   # reloading didn't help: a fresh process will
                self._log_error("Three reloads did not help; ending the run so it starts fresh.")
                raise SystemExit(EXIT_RECYCLE)
        time.sleep(10 if oom else 3)

    def control(self) -> dict:
        try:
            return json.loads((self.work / "control.json").read_text(encoding="utf-8"))
        except Exception:
            return {}

    def checkpoint(self):
        """Between clips: wait while paused; stop if asked (progress is already saved)."""
        c = self.control()
        if c.get("pause") and not c.get("stop"):
            was = dict(getattr(self, "_live", {}) or {})
            print("Paused from the control page. Resume there to carry on.", flush=True)
            self.live("paused", was=was.get("phase", ""), **{k: was[k] for k in ("stage", "n", "total", "voice", "text") if k in was})
            while True:
                time.sleep(1)
                c = self.control()
                if c.get("stop") or not c.get("pause"):
                    break
            if not c.get("stop"):
                print("Resumed.", flush=True)
                self._live.update(was)
                self._live["phase"] = was.get("phase", "working")
        if c.get("stop"):
            c["stop"] = False
            c["pause"] = False
            (self.work / "control.json").write_text(json.dumps(c), encoding="utf-8")
            raise KeyboardInterrupt

    # -- where things live
    def vdir(self, vid):
        return self.work / "voices" / vid

    def ref(self, vid):
        return self.vdir(vid) / "ref.wav"

    def ref_text(self, vid) -> str | None:
        """The exact words of a voice's reference clip (its design line), for Hi-Fi cloning."""
        try:
            return json.loads((self.vdir(vid) / "about.json").read_text(encoding="utf-8"))["line"] or None
        except Exception:
            return None

    def clip_path(self, line):
        return self.work / "out" / "voice" / line["voice"] / f"{line['id']}.ogg"

    # -- stage logic
    def stages(self):
        return sorted({int(v["stage"]) for v in self.voices.values()})

    def stage_now(self) -> int:
        if self.forced_stage:
            return self.forced_stage
        if self.focus:   # a group's lines can be in any stage: the first one with some it can do
            return next((st for st in self.stages() if self.has_work(st)), self.stages()[-1])
        for st in self.stages():
            if not (self.state.get(f"uploaded_{st}") or self.state.get(f"packed_{st}")) or self.has_work(st):
                return st
        return self.stages()[-1]

    def has_work(self, st) -> bool:
        """Work a stage that was packed or uploaded is taken up again for, before any later stage: a voice to
        design, or a line an approved voice can record. A voice waiting for a pick holds nothing up: its lines
        are recorded when it is picked, and the run goes on to the next stage meanwhile."""
        ok = self.approved()
        return (any(self.voice_state(v) == "new" for v in self.stage_voices(st))
                or any(l["voice"] in ok for l in self._todo(self.stage_lines(st))))

    def needs_work(self, st) -> bool:
        """Lines that could be recorded and are not: new lines, a re-approved voice, facts that arrived late.
        An uploaded stage with such lines is taken up again, before any later stage, and packed again."""
        ok = {v["id"] for v in self.voices.values() if self.voice_state(v) != "waiting"}   # a line can be a later stage's than its voice
        return any(l["voice"] in ok for l in self._todo(self.stage_lines(st)))

    def in_focus(self, l) -> bool:
        return not self.focus or FOCUS[self.focus][1](l)

    def stage_lines(self, st):
        return [l for l in self.lines if int(l["stage"]) == st and self.in_focus(l)]

    def stage_voices(self, st):
        if self.focus:   # only the voices that speak the focus's lines, whatever stage they are
            who = {l["voice"] for l in self.lines if int(l["stage"]) == st and self.in_focus(l)}
            return [v for v in self.voices.values() if v["id"] in who]
        return [v for v in self.voices.values() if int(v["stage"]) == st]

    def voice_state(self, v):
        """waiting (no facts yet) · new · designed (awaiting approval) · approved"""
        if not v["description"]:
            return "waiting"
        s = self.state.voice(v["id"])
        if not s or not self.ref(v["id"]).exists():
            return "new"
        if s["status"] == "approved":
            return "approved"
        if s["desc"] != v["description"]:
            return "new"   # the description changed before it was approved: design again
        return "designed"

    # -- design
    def design_line(self, vid):
        """A line of their own, of a good length, so the design hears how they actually talk."""
        own = [l["text"] for l in self.lines if l["voice"] == vid and "<" not in l["text"]]
        good = [t for t in own if 40 <= len(t) <= 110] or own or ["Made it through. Another one."]
        return good[0]

    def trial_lines(self, vid, design_text) -> list:
        """What each candidate says besides its design line, so a choice is made on how they really talk: a
        styled line (a shout, a plea) where they have one, since that is where voices part ways most, then plain
        lines of another length than the design line."""
        own = [l for l in self.lines if l["voice"] == vid and "<" not in l["text"] and l["text"] != design_text
               and 12 <= len(l["text"]) <= 160]
        out, seen = [], set()
        styled = [l for l in own if l.get("style")]
        plain = sorted((l for l in own if not l.get("style")), key=lambda l: -abs(len(l["text"]) - len(design_text)))
        for l in styled[:1] + plain:
            if len(out) >= TRIALS:
                break
            if l["text"] not in seen:
                seen.add(l["text"])
                out.append({"text": l["text"], "style": l.get("style", "")})
        return out

    def make_trials(self, vid, stage, n=0, total=0) -> list:
        """Each candidate says the trial lines in its own cloned voice, the way its lines would be recorded:
        work/voices/<voice>/candidate_<c>_trial_<k>.wav. A trial that errors is left out, never the voice."""
        d = self.vdir(vid)
        about_p = d / "about.json"
        about = json.loads(about_p.read_text(encoding="utf-8"))
        trials = self.trial_lines(vid, about["line"])
        cands = sorted(int(p.stem.split("_")[1]) for p in d.glob("candidate_*.wav") if p.stem.count("_") == 1)
        for c in cands:
            for k, t in enumerate(trials, 1):
                out = d / f"candidate_{c}_trial_{k}.wav"
                if out.exists():
                    continue
                self.checkpoint()
                self.live("designing", stage=stage, n=n, total=total, voice=vid, text=t["text"],
                          take=c, takes=len(cands), trial=k)
                text = f"({t['style']}){t['text']}" if t["style"] else t["text"]
                hifi = None if (t["style"] or not HIFI) else about["line"]
                try:
                    write_wav(out, finish(self.eng.say(text, d / f"candidate_{c}.wav", hifi), self.eng.sr), self.eng.sr)
                except (KeyboardInterrupt, SystemExit):
                    raise
                except Exception as e:
                    print(f"  ! error on a trial line of {vid}: {type(e).__name__}: {str(e)[:120]}", flush=True)
                    self.recover(e)
        about["trials"] = trials
        about_p.write_text(json.dumps(about, ensure_ascii=False, indent=1), encoding="utf-8")
        return trials

    def _needs_trials(self, v) -> bool:
        if TRIALS <= 0 or self.voice_state(v) != "designed":
            return False
        try:
            about = json.loads((self.vdir(v["id"]) / "about.json").read_text(encoding="utf-8"))
        except Exception:
            return False
        return "trials" not in about and about.get("picked") != "adopted"

    def design(self, st):
        # Voices designed before trial lines existed get theirs first, so every voice waiting for you has them
        late = [v for v in self.stage_voices(st) if self._needs_trials(v)]
        for i, v in enumerate(late, 1):
            print(f"  trial lines for {v['id']} ({i}/{len(late)})", flush=True)
            self.make_trials(v["id"], st, i, len(late))
        todo = [v for v in self.stage_voices(st) if self.voice_state(v) == "new"]
        if not todo:
            return
        print(f"Designing {len(todo)} voice(s) for stage {st}.", flush=True)
        for i, v in enumerate(todo, 1):
            vid, text = v["id"], self.design_line(v["id"])
            d = self.vdir(vid)
            scores = []
            failed = False
            for c in range(1, CANDIDATES + 1):
                self.checkpoint()
                self.live("designing", stage=st, n=i, total=len(todo), voice=vid, text=text, take=c, takes=CANDIDATES)
                for attempt in range(3):
                    try:
                        wav = self.eng.say(f"({v['description']}){text}")
                        break
                    except (KeyboardInterrupt, SystemExit):
                        raise
                    except Exception as e:
                        print(f"  ! error designing {vid}: {type(e).__name__}: {str(e)[:120]}", flush=True)
                        self.recover(e)
                else:
                    failed = True
                    break
                x = finish(wav, self.eng.sr)
                write_wav(d / f"candidate_{c}.wav", x, self.eng.sr)
                heard = self.eng.hear(x, self.eng.sr, names(text))
                scores.append(1.0 if heard is None else round(match(text, heard), 3))
            if failed:
                self._log_error(f"Designing {vid} failed three times; skipped this run (its description may need a look).")
                print(f"  [{i}/{len(todo)}] {vid}: skipped after errors (see errors.log); tried again next run", flush=True)
                continue
            best = max(range(CANDIDATES), key=lambda k: scores[k]) + 1
            shutil.copyfile(d / f"candidate_{best}.wav", self.ref(vid))
            (d / "about.json").write_text(json.dumps({"voice": vid, "name": v["name"], "description": v["description"],
                                                      "line": text, "scores": scores, "picked": best},
                                                     ensure_ascii=False, indent=1), encoding="utf-8")
            if TRIALS > 0:
                self.make_trials(vid, st, i, len(todo))
            self.state.set_voice(vid, desc=v["description"], status="designed", chosen=best, scores=json.dumps(scores))
            print(f"  [{i}/{len(todo)}] {vid}: picked candidate {best} {scores}; waiting for you", flush=True)

    def wait_for_picks(self, st, wait=True) -> bool:
        """With nothing else to do but voices waiting for approval, it waits for them (pause and stop still
        work) instead of ending, so a pick made on the control page is recorded straight away. True: there is
        work again (a voice approved, or one to design). False: nothing is waiting, or this run should not wait."""
        said = False
        while True:
            self.load_descriptions()
            vs = self.stage_voices(st)
            states = [self.voice_state(v) for v in vs]
            if "new" in states:
                return True
            if self.approved() & {l["voice"] for l in self._todo(self.stage_lines(st))}:
                return True
            if any(self.has_work(s) for s in self.stages() if s < st):   # picked in an earlier stage
                return True
            waiting = states.count("designed")
            if not waiting or self.no_wait or not wait:
                return False
            if not said:
                print(f"\nWaiting for you: {waiting} voice(s) to approve. Their lines are recorded as soon as "
                      f"you pick (Stop ends the wait).", flush=True)
                said = True
            self.live("waiting", stage=st, waiting=waiting)
            for _ in range(10):
                self.checkpoint()
                time.sleep(1)

    def approve(self, vid, n=None):
        s = self.state.voice(vid)
        if not s:
            sys.exit(f"{vid} has not been designed yet.")
        n = n or s["chosen"]
        src = self.vdir(vid) / f"candidate_{n}.wav"
        if not src.exists():
            sys.exit(f"{src} does not exist.")
        if n != s["chosen"] or not self.ref(vid).exists():
            shutil.copyfile(src, self.ref(vid))
            # A new reference voice: anything already rendered in the old one is redone
            self.state.db.execute("delete from clips where voice=?", (vid,))
            self.state.db.commit()
        self.state.set_voice(vid, status="approved", chosen=n, approved_desc=self.voices[vid]["description"])
        print(f"Approved {vid} (candidate {n}).")

    def adopt(self, vid, wav: Path, line: str):
        """Takes a clip (a comparison's fresh design) as this voice's approved voice; its lines are made again."""
        d = self.vdir(vid)
        d.mkdir(parents=True, exist_ok=True)
        if self.ref(vid).exists():
            shutil.copyfile(self.ref(vid), d / f"ref_before_{int(time.time())}.wav")
        shutil.copyfile(wav, self.ref(vid))
        about = {"voice": vid, "name": self.voices[vid]["name"], "description": self.voices[vid]["description"],
                 "line": line, "scores": [], "picked": "adopted", "from": str(wav)}
        (d / "about.json").write_text(json.dumps(about, ensure_ascii=False, indent=1), encoding="utf-8")
        self.state.db.execute("delete from clips where voice=?", (vid,))
        self.state.db.commit()
        self.state.set_voice(vid, desc=self.voices[vid]["description"], status="approved", chosen=0,
                             approved_desc=self.voices[vid]["description"])

    def summary(self) -> dict:
        """Where it all stands, for the control page (the same numbers status prints)."""
        out = {"stage_now": self.stage_now(), "settings": current_settings(), "stages": [], "lines": len(self.lines)}
        done_all = 0
        done_ids = self.clip_sets()[0]
        for st in self.stages():
            vs = self.stage_voices(st)
            counts = {k: 0 for k in ("approved", "designed", "new", "waiting")}
            for v in vs:
                counts[self.voice_state(v)] += 1
            lines = self.stage_lines(st)
            done = sum(1 for l in lines if l["id"] in done_ids)
            done_all += done
            q = lambda sql, *a: self.state.db.execute(sql, a).fetchone()[0]
            out["stages"].append({
                "stage": st, "about": self.m["stages"].get(str(st), ""), "voices": len(vs), **counts,
                "lines": len(lines), "done": done,
                "check": q("select count(*) from clips where stage=? and status='check' and settings=?", st, SETTINGS),
                "failed": q("select count(*) from clips where stage=? and status='failed'", st),
                "older": q("select count(*) from clips where stage=? and status in ('done','check') and settings!=?", st, SETTINGS),
                "packed": bool(self.state.get(f"packed_{st}")), "uploaded": bool(self.state.get(f"uploaded_{st}")),
                "secs_left": (len(lines) - done) * self.state.avg_render_secs()})
        out["done"] = done_all
        out["current_line"] = self.state.get("current_line", "")
        return out

    def redesign(self, vid):
        self.state.db.execute("delete from voices where id=?", (vid,))
        self.state.db.execute("delete from clips where voice=?", (vid,))
        self.state.db.commit()
        if self.ref(vid).exists():
            self.ref(vid).unlink()
        for p in self.vdir(vid).glob("candidate_*_trial_*.wav"):   # the old candidates' trials
            p.unlink(missing_ok=True)
        print(f"{vid} will get new candidates (designed next, even in a run that is going).")

    def review_page(self, st):
        vs = [v for v in self.stage_voices(st) if self.voice_state(v) == "designed"]
        page = self.work / "review.html"
        rows = []
        for v in vs:
            s = self.state.voice(v["id"])
            scores = json.loads(s["scores"] or "[]")
            about = json.loads((self.vdir(v["id"]) / "about.json").read_text(encoding="utf-8"))
            cands = "".join(
                f"<div class='c{' pick' if k == s['chosen'] else ''}'><b>{k}</b>{' (picked)' if k == s['chosen'] else ''}"
                f" <small>{scores[k - 1] if k <= len(scores) else ''}</small><br>"
                f"<audio controls preload=none src='voices/{html.escape(v['id'])}/candidate_{k}.wav'></audio></div>"
                for k in range(1, CANDIDATES + 1))
            rows.append(f"<section><h2>{html.escape(v['name'])} <small>{html.escape(v['id'])}</small></h2>"
                        f"<p>{html.escape(v['description'])}</p><p class=l>“{html.escape(about['line'])}”</p>{cands}"
                        f"<code>python render_voices.py approve {html.escape(v['id'])} N</code></section>")
        page.write_text(
            "<!doctype html><meta charset=utf-8><title>Brelm voices to approve</title><style>"
            "body{font:15px/1.5 system-ui;background:#16130f;color:#e8dfcf;max-width:960px;margin:2em auto;padding:0 1em}"
            "section{border-top:1px solid #3a332a;padding:1em 0}h2{margin:0}small{color:#9a8f7e}.l{font-style:italic}"
            ".c{display:inline-block;margin:.3em 1em .3em 0}.pick b{color:#e6b450}code{color:#9a8f7e}</style>"
            f"<h1>Stage {st}: {len(vs)} voices to approve</h1><p>Listen, then run <code>python render_voices.py "
            "approve-all</code> to keep every pick, or <code>approve &lt;voice&gt; N</code> to choose another "
            "candidate, or <code>redesign &lt;voice&gt;</code> for three new ones.</p>" + "".join(rows),
            encoding="utf-8")
        return page, len(vs)

    # -- render
    def approved(self) -> set:
        return {v["id"] for v in self.voices.values() if self.voice_state(v) == "approved"}

    def render(self, st):
        """Records the stage's lines in approved voices. A voice approved on the control page while this runs is
        taken up within a minute: the pass ends and a new one starts with that voice's lines in it."""
        return self._render_pass(st)[0]

    def _render_pass(self, st):
        lines = self.stage_lines(st)
        ready = self.approved()
        looked = time.time()
        self._crash_check(st)
        todo = [l for l in lines if l["voice"] in ready and not self._done(l) and not self._failed(l)]
        if not todo:
            return 0, False
        total = len(lines)
        done0 = sum(1 for l in lines if self._done(l))
        _ = self.eng.sr   # load the model before the first line's clock starts
        print(f"Rendering {len(todo)} line(s) of stage {st}. Ctrl+C stops it safely; progress is kept.", flush=True)
        self.wait_for_disk()
        for i, l in enumerate(todo, 1):
            self.state.put("current_line", l["id"])   # if the process dies on this line, the next run knows
            t0 = time.time()
            text = f"({l['style']}){l['text']}" if l.get("style") else l["text"]
            hifi = None if (l.get("style") or not HIFI) else self.ref_text(l["voice"])
            best = None
            errs = int(self.state.get(f"errors_{l['id']}", "0"))
            for take in range(1, TAKES + 1):
                self.checkpoint()
                if errs >= LINE_ERRORS:
                    break
                self.live("recording", stage=st, n=done0 + i - 1, total=total, todo_left=len(todo) - i + 1,
                          voice=l["voice"], text=l["text"], take=take, takes=TAKES,
                          secs_left=(len(todo) - i + 1) * self.state.avg_render_secs())
                try:
                    x = finish(self.eng.say(text, self.ref(l["voice"]), hifi), self.eng.sr)
                except (KeyboardInterrupt, SystemExit):
                    raise
                except Exception as e:   # an error in the model, not a crash: note it, recover, try again
                    errs += 1
                    self.state.put(f"errors_{l['id']}", errs)
                    print(f"  ! error on {l['voice']} (try {take}): {type(e).__name__}: {str(e)[:120]}", flush=True)
                    self.recover(e)
                    continue
                self._errors_in_a_row = 0
                secs = len(x) / self.eng.sr
                heard = self.eng.hear(x, self.eng.sr, names(l["text"]))
                score = 1.0 if heard is None else match(l["text"], heard)
                # Speech far too fast or too slow for its words is a bad take whatever was heard
                per_word = secs / max(1, len(words(l["text"])))
                if not 0.15 <= per_word <= 1.4:
                    score *= 0.5
                if best is None or score > best[0]:
                    best = (score, x, secs, heard or "", take)
                if score >= PASS:
                    break
            if best is None:   # every try errored
                if errs >= LINE_ERRORS:
                    self.state.set_clip(l["id"], l["voice"], st, "failed", 0.0, 0, 0.0, 0.0, "",
                                        f"errored {errs} times (see errors.log)")
                    print(f"  Set aside after {errs} errors; 'retry-failed' tries it again.", flush=True)
                continue
            score, x, secs, heard, takes = best
            path = self.clip_path(l)
            write_ogg(path, x, self.eng.sr)
            if self.trailer:
                self.trailer_keep(l, x, self.eng.sr)
            status = "done" if score >= PASS else "check"
            self.state.set_clip(l["id"], l["voice"], st, status, round(score, 3), takes, round(secs, 2),
                                round(time.time() - t0, 2), str(path.relative_to(self.work)), heard)
            n = done0 + i
            left = (len(todo) - i) * self.state.avg_render_secs()
            flag = "" if status == "done" else "  ← listen"
            print(f"  [stage {st}] {n}/{total} ({100 * n // total}%) · {l['voice']} · {score:.2f} · "
                  f"about {fmt_time(left)} left{flag}", flush=True)
            self._made = getattr(self, "_made", 0) + 1
            if self._made >= RECYCLE_AFTER and i < len(todo):
                self.state.put("current_line", "")
                print(f"\n{self._made} lines made: handing over to a fresh process to keep memory clean.", flush=True)
                self.live("recycling")
                raise SystemExit(EXIT_RECYCLE)
            self.wait_for_disk()
            if time.time() - looked > 60:
                looked = time.time()
                self.load_descriptions()   # a description changed on the control page makes that voice new
                if self.approved() - ready or any(self.voice_state(v) == "new" for v in self.stage_voices(st)):
                    print("  Voices approved or sent back on the control page: taking them up.", flush=True)
                    self.state.put("current_line", "")
                    return i, False   # back to go(), which designs the new ones and starts a fresh pass
        self.state.put("current_line", "")
        return len(todo), False

    def _crash_check(self, st):
        """A line the last run died on (a hard crash leaves no message) is counted; after three it is set aside
        as failed, so one bad line can never stop the whole stage. 'retry-failed' gives them another go."""
        cid = self.state.get("current_line", "")
        if not cid:
            return
        n = int(self.state.get(f"crashes_{cid}", "0")) + 1
        self.state.put(f"crashes_{cid}", n)
        self.state.put("current_line", "")
        l = next((x for x in self.lines if x["id"] == cid), None)
        print(f"! The last run stopped while recording {l['voice'] + ': ' + l['text'][:60] if l else cid} "
              f"(time {n} on this line).", flush=True)
        if n >= 3 and l:
            self.state.set_clip(cid, l["voice"], st, "failed", 0.0, 0, 0.0, 0.0, "", "crashed the renderer 3 times")
            print("  Set aside as failed after three crashes; 'retry-failed' tries it again.", flush=True)

    def clip_sets(self):
        """(done, failed): the ids of the clips recorded with the current settings, and of those set aside, in one
        query. For counting and deciding over thousands of lines at once, where a query and a file check per line
        took seconds; rebuilt only when the clips table changes. Recording itself still checks each file."""
        ver = self.state.db.execute("select count(*), max(updated) from clips").fetchone()
        if ver != getattr(self, "_clip_ver", None):
            done, failed = set(), set()
            for cid, status, settings in self.state.db.execute("select id, status, settings from clips"):
                if status in ("done", "check") and settings == SETTINGS:
                    done.add(cid)
                elif status == "failed":
                    failed.add(cid)
            self._clip_sets, self._clip_ver = (done, failed), ver
        return self._clip_sets

    def _todo(self, lines):
        """The lines not recorded and not set aside."""
        done, failed = self.clip_sets()
        return [l for l in lines if l["id"] not in done and l["id"] not in failed]

    def _failed(self, l):
        c = self.state.clip(l["id"])
        return bool(c and c["status"] == "failed")

    def _done(self, l):
        c = self.state.clip(l["id"])
        return bool(c and c["status"] in ("done", "check") and c["settings"] == SETTINGS and (self.work / c["path"]).exists())

    # -- pack and upload
    def pack(self, st):
        lines = [l for l in self.stage_lines(st) if self._done(l)]
        up = self.work / "upload"
        up.mkdir(parents=True, exist_ok=True)
        # A focus group (go --focus) is packed on its own, ahead of its stage: brelm-voices-<focus>.zip, with no
        # change to the stage's packed or uploaded marks, so the stage is still packed whole when it is done
        name = self.focus or f"stage{st}"
        zpath = up / f"brelm-voices-{name}.zip"
        index = {"format": 1, "stage": st, "focus": self.focus, "clip_id": self.m["clip_id"],
                 "voice_of_person": self.m["voice_of_person"],
                 "clips": {l["id"]: f"{l['voice']}/{l['id']}.ogg" for l in lines}}
        tmp = zpath.with_suffix(".tmp")
        with zipfile.ZipFile(tmp, "w", zipfile.ZIP_STORED) as z:   # ogg is already compressed
            for l in lines:
                z.write(self.clip_path(l), f"voice/{l['voice']}/{l['id']}.ogg")
            z.writestr(f"voice/index_{name}.json", json.dumps(index, ensure_ascii=False, indent=1))
        os.replace(tmp, zpath)
        if self.focus:
            print(f"Packed {FOCUS[self.focus][0]}: {len(lines)} clips, {zpath.stat().st_size / 1e6:.0f} MB → {zpath}")
            return zpath
        self.state.put(f"packed_{st}", time.time())
        self.state.db.execute("delete from meta where k=?", (f"uploaded_{st}",))   # this pack is not uploaded yet
        self.state.db.commit()
        mb = zpath.stat().st_size / 1e6
        print(f"Packed stage {st}: {len(lines)} clips, {mb:.0f} MB → {zpath}")
        return zpath

    # -- reports
    def report(self):
        st_now = self.stage_now()
        print(f"Manifest: {self.manifest_path}  ·  work folder: {self.work}")
        all_lines = len(self.lines)
        all_done = 0
        for st in self.stages():
            vs = self.stage_voices(st)
            counts = {k: 0 for k in ("approved", "designed", "new", "waiting")}
            for v in vs:
                counts[self.voice_state(v)] += 1
            lines = self.stage_lines(st)
            done = sum(1 for l in lines if self._done(l))
            check = self.state.db.execute("select count(*) from clips where stage=? and status='check' and settings=?",
                                          (st, SETTINGS)).fetchone()[0]
            older = self.state.db.execute("select count(*) from clips where stage=? and status in ('done','check') "
                                          "and settings!=?", (st, SETTINGS)).fetchone()[0]
            failed = self.state.db.execute("select count(*) from clips where stage=? and status='failed'", (st,)).fetchone()[0]
            all_done += done
            up = self.state.get(f"uploaded_{st}")
            tag = ("uploaded, but has new work" if self.needs_work(st) else "uploaded") if up else ("packed, waiting for upload" if self.state.get(f"packed_{st}") else
                                         ("working on it" if st == st_now else "waiting for the stage before"))
            print(f"\nStage {st}: {self.m['stages'].get(str(st), '')}  [{tag}]")
            print(f"  voices: {len(vs)} — {counts['approved']} approved, {counts['designed']} waiting for approval, "
                  f"{counts['new']} to design, {counts['waiting']} waiting for voice facts")
            print(f"  lines:  {done}/{len(lines)} recorded ({100 * done // max(1, len(lines))}%), {check} to listen to"
                  + (f", {failed} set aside after crashes" if failed else ""))
            if older:
                print(f"  {older} recorded with the old settings: made again with {SETTINGS} as the run goes")
            if len(lines) > done:
                print(f"  time left: about {fmt_time((len(lines) - done) * self.state.avg_render_secs())}")
            changed = [v["id"] for v in vs if self.voice_state(v) == "approved" and
                       (self.state.voice(v["id"]) or {}).get("approved_desc") not in ("", v["description"])]
            if changed:
                print(f"  voice facts changed since approval ({len(changed)}): " + ", ".join(changed[:12])
                      + (" …" if len(changed) > 12 else "") + "  → 'redesign <voice>' to redo one in its new voice")
            waiting = [v["id"] for v in vs if not v["description"]]
            if waiting:
                print("  waiting for voice facts: " + ", ".join(waiting[:12]) + (" …" if len(waiting) > 12 else ""))
        print(f"\nAll together: {all_done}/{all_lines} lines recorded ({100 * all_done // max(1, all_lines)}%).")

    def check_list(self):
        rows = self.state.db.execute("select id, voice, score, heard from clips where status='check' order by voice").fetchall()
        by_id = {l["id"]: l for l in self.lines}
        out = self.work / "to_listen.txt"
        with out.open("w", encoding="utf-8") as f:
            for cid, vid, score, heard in rows:
                l = by_id.get(cid)
                if l:
                    f.write(f"{vid}/{cid}.ogg  {score:.2f}\n  line:  {l['text']}\n  heard: {heard}\n\n")
        return out, len(rows)

    # -- the whole loop
    def go(self):
        st = self.stage_now()
        if self.state.get(f"uploaded_{st}") and not self.needs_work(st) and not self.forced_stage and not self.trailer:
            print("Every stage is uploaded. Nothing left to do. (A newer manifest adds work; run again then.)")
            return
        while True:
            self.load_descriptions()
            st = self.stage_now()   # new lines for a stage already uploaded are taken up first
            self.design(st)
            if self.auto_approve:
                for v in self.stage_voices(st):
                    if self.voice_state(v) == "designed":
                        self.approve(v["id"])
            page, n = self.review_page(st)
            if n:
                print(f"\n{n} voice(s) are waiting for your approval: the Approve tab of the control page "
                      f"(gui.bat), or {page}. Approved voices are recorded meanwhile.", flush=True)
            self.render(st)
            # Waits for picks only where there is nothing to go on to: a "record these first" group and every
            # stage but the last go on to the rest, and come back for a voice when it is picked
            if not self.wait_for_picks(st, wait=not self.focus and st == self.stages()[-1]):
                break
        lines = self.stage_lines(st)
        left = self._todo(lines)
        failed_ids = self.clip_sets()[1]
        nf = sum(1 for l in lines if l["id"] in failed_ids)
        if nf:
            print(f"{nf} line(s) crashed the renderer three times and are set aside ('retry-failed' tries them again).")
        cl, nc = self.check_list()
        if nc:
            print(f"{nc} clip(s) never matched their words perfectly; they are listed in {cl}.")
        if self.trailer:   # never packed: each take is in work/trailer already
            print(f"\nTrailer lines: {len(lines) - len(left)} of {len(lines)} recorded, in {self.trailer_dir()}.", flush=True)
            return
        if self.focus:
            print(f"\n{FOCUS[self.focus][0]}: {len(lines) - len(left)} of {len(lines)} recorded"
                  + (f", {len(left)} held by voices not approved yet" if left else "")
                  + (". Carrying on with the rest." if not self.no_wait else "."), flush=True)
            if self.no_wait:
                return
            if any(self.has_work(s) for s in self.stages() if s != st):   # the group's lines in another stage
                return self.go()
            self.focus = ""
            return self.go()
        if st != self.stages()[-1]:
            if left:
                print(f"\nStage {st}: {len(left)} line(s) held by voices not approved or without voice facts yet; "
                      f"they are recorded when they can be.")
            if len(left) < len(lines):
                self.pack(st)
            else:
                self.state.put(f"packed_{st}", time.time())
            print(f"Carrying on with stage {self.stage_now()}.", flush=True)
            return self.go()
        if left:
            blocked = {self.voice_state(self.voices[l['voice']]) for l in left}
            why = {"designed": "voices waiting for approval", "waiting": "voices still waiting for voice facts",
                   "new": "voices still to design"}
            print(f"\nStage {st}: {len(left)} line(s) not recorded yet, held by "
                  + " and ".join(why[b] for b in blocked if b in why) + ".")
            if blocked <= {"waiting"}:
                print("The stage can be packed and uploaded now without them: 'python render_voices.py pack'.")
            return
        z = self.pack(st)
        print(f"\nStage {st} is complete. Upload {z}, then run 'python render_voices.py uploaded {st}' "
              f"and start again for the next stage.")


def fmt_time(s: float) -> str:
    s = int(s)
    return f"{s // 3600}h {s % 3600 // 60:02d}m" if s >= 3600 else f"{s // 60}m {s % 60:02d}s"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", nargs="?", default="go")
    ap.add_argument("args", nargs="*")
    ap.add_argument("--manifest", default=str(HERE / "manifest.json"))
    ap.add_argument("--work", default=str(HERE / "work"))
    ap.add_argument("--stage", type=int, default=0)
    ap.add_argument("--device", default=None)
    ap.add_argument("--no-review", action="store_true", help="keep each voice's automatic pick without asking")
    ap.add_argument("--trailer", action="store_true", help="the trailer's own voice and lines (trailer.json) instead")
    ap.add_argument("--focus", default="", help="record one group of lines first: " + ", ".join(FOCUS))
    ap.add_argument("--no-wait", action="store_true", help="end when only voices waiting for approval are left, instead of waiting for them")
    a = ap.parse_args(argv)
    # A crash in the GPU code kills the process without a word: write where it was to work/crash.log
    try:
        import faulthandler
        Path(a.work).mkdir(parents=True, exist_ok=True)
        faulthandler.enable(open(Path(a.work) / "crash.log", "a", encoding="utf-8"), all_threads=False)
    except Exception:
        pass
    for f in (sys.stdout, sys.stderr):   # a cp1252 console or log file must not stop the run over an arrow
        try:
            f.reconfigure(errors="replace")
        except Exception:
            pass
    r = Renderer(a)
    c = a.command
    busy = c in ("go", "design", "render", "samples", "ab")
    if busy:
        ctl = r.control()
        if ctl.get("stop"):   # a stop left over from before this start
            (r.work / "control.json").write_text(json.dumps({**ctl, "stop": False}), encoding="utf-8")
        r.live("starting", command=c)
        r.heartbeat()
        keep_awake(True)
    try:
        if c == "go":
            r.go()
        elif c == "status":
            r.report()
        elif c == "design":
            r.design(r.stage_now())
            print(f"Review page: {r.review_page(r.stage_now())[0]}")
        elif c == "review":
            print(r.review_page(r.stage_now())[0])
        elif c == "approve-all":
            for v in r.stage_voices(r.stage_now()):
                if r.voice_state(v) == "designed":
                    r.approve(v["id"])
        elif c == "approve":
            r.approve(a.args[0], int(a.args[1]) if len(a.args) > 1 else None)
        elif c == "redesign":
            r.redesign(a.args[0])
        elif c == "render":
            r.render(r.stage_now())
        elif c == "retry-failed":
            r.state.db.execute("delete from clips where status='failed'")
            r.state.db.execute("delete from meta where k like 'crashes_%' or k like 'errors_%'")
            r.state.db.commit()
            print("Failed lines will be tried again on the next run.")
        elif c == "recheck":
            print("%s (%d)" % r.check_list())
        elif c == "pack":
            r.pack(r.stage_now())
        elif c == "samples":   # the test pack (samples.json): shouts, crowds, chants, last words
            from samples import Samples
            spec = r.work / "samples.json" if (r.work / "samples.json").exists() else HERE / "samples.json"
            Samples(r, spec).make(fresh=bool(a.args and a.args[0] == "again"))
        elif c == "ab":        # a comparison of settings on a few voices (work/ab/spec.json, made by the control page)
            from ab import Compare
            Compare(r).make()
        elif c == "uploaded":
            st = int(a.args[0])
            if not r.state.get(f"packed_{st}"):
                sys.exit(f"Stage {st} has not been packed yet.")
            r.state.put(f"uploaded_{st}", time.time())
            print(f"Stage {st} marked as uploaded. The next run starts stage {r.stage_now()}.")
        else:
            ap.print_help()
            return 2
    except SystemExit:
        raise
    except Exception as e:   # anything else: written down, and the run ends so run.bat or the page starts it again
        import traceback
        r._log_error("".join(traceback.format_exception(type(e), e, e.__traceback__)))
        print(f"\n! {type(e).__name__}: {e}\n  (written to {r.work / 'errors.log'}; it starts again by itself)", flush=True)
        if busy:
            r.live("crashed", command=c, error=f"{type(e).__name__}: {e}")
        return 1
    except KeyboardInterrupt:
        r.state.put("current_line", "")   # stopped on purpose: not a crash on that line
        if busy:
            r.live("stopped", command=c)
        print("\nStopped. Everything recorded so far is saved; run again to carry on.")
        return 130
    if busy:
        r.live("finished", command=c)
    return 0


if __name__ == "__main__":
    sys.exit(main())
