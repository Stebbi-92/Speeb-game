#!/usr/bin/env python3
"""The control page for Brelm's voice renderer: live progress, start and stop, voices, settings, comparisons,
sample packs and the upload to GitHub, in a browser.

    python gui.py            (or double-click gui.bat) opens http://127.0.0.1:8765 in your browser

It runs the renderer itself (render_voices.py) as a separate program, one job at a time because they all need
the graphics card. Closing the page does not stop a job; the Stop button, or closing this window, does.
Only this computer can open the page (it listens on 127.0.0.1).
"""
from __future__ import annotations

import argparse
import json
import mimetypes
import re
import os
import shutil
import subprocess
import sys
import threading
import time
import webbrowser
import zipfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlparse

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import render_voices as rv  # noqa: E402

PY = os.environ.get("BRELM_PY") or sys.executable
JOBS = {   # what the page can start: the renderer's own commands
    "go": ["go"], "go-no-review": ["go", "--no-review"], "samples": ["samples"], "samples-again": ["samples", "again"],
    "ab": ["ab"], "retry-failed": ["retry-failed"], "recheck": ["recheck"],
    **{f"focus-{k}": ["go", "--focus", k] for k in rv.FOCUS},   # a group of lines ahead of the rest
    "trailer": ["go", "--trailer"],   # the trailer's narrator and lines (trailer.json): designs, waits for the pick, records, stops
}


class Job:
    """The one program running on the graphics card, and its log."""

    def __init__(self, work: Path, manifest: Path):
        self.work, self.manifest = work, manifest
        self.proc: subprocess.Popen | None = None
        self.name = ""
        self.started = 0.0
        self.restarts = 0
        self.stopping = False
        self.last_exit = None
        self.log = work / "gui.log"
        self.lock = threading.Lock()

    def running(self) -> bool:
        return self.proc is not None and self.proc.poll() is None

    def start(self, name: str) -> str:
        with self.lock:
            if self.running():
                return f"'{self.name}' is still running. Stop it first."
            if name not in JOBS:
                return f"unknown job {name}"
            self.name, self.started, self.restarts, self.stopping = name, time.time(), 0, False
            self.control(stop=False, pause=False)
            self._spawn()
            threading.Thread(target=self._watch, daemon=True).start()
            return ""

    def _spawn(self):
        args = [PY, "-u", str(HERE / "render_voices.py"), *JOBS[self.name], "--work", str(self.work),
                "--manifest", str(self.manifest)]
        f = open(self.log, "a", encoding="utf-8", errors="replace")
        f.write(f"\n=== {time.strftime('%H:%M:%S')} {self.name} ===\n")
        f.flush()
        flags = subprocess.CREATE_NEW_PROCESS_GROUP if os.name == "nt" else 0
        self.proc = subprocess.Popen(args, cwd=str(HERE), stdout=f, stderr=subprocess.STDOUT,
                                     env={**os.environ, "PYTHONIOENCODING": "utf-8", "TQDM_DISABLE": "1"},
                                     creationflags=flags)   # the model's own progress bars would bury the log

    def _watch(self):
        """Keeps a recording job going for days: a fresh start after a hand-over or a hang at once, after a crash in
        10 s, and if crashes come thick (5 in half an hour) it waits 5 minutes first. Only Stop ends it."""
        crashes: list[float] = []
        while True:
            p = self.proc
            code = p.wait()
            self.last_exit = code
            # (any job that runs "go" is a recording job: Start's, and each "record these first" one)
            if self.stopping or JOBS.get(self.name, [""])[0] != "go" or code in (0, 130, -1073741510):
                return
            self.restarts += 1
            if code in (rv.EXIT_RECYCLE, rv.EXIT_HUNG):
                wait, why = 2, "handing over to a fresh process" if code == rv.EXIT_RECYCLE else "it hung"
            else:
                crashes = [t for t in crashes if time.time() - t < 1800] + [time.time()]
                wait = 300 if len(crashes) >= 5 else 10
                why = f"it stopped unexpectedly (code {code})"
            self._rotate()
            with open(self.log, "a", encoding="utf-8") as f:
                f.write(f"\n{time.strftime('%H:%M:%S')} Starting again in {wait} s: {why}. (restart {self.restarts})\n")
            for _ in range(wait):
                time.sleep(1)
                if self.stopping:
                    return
            with self.lock:
                self._spawn()

    def _rotate(self):
        """The log is kept under about 20 MB: the older half goes to gui.log.1."""
        try:
            if self.log.stat().st_size > 20e6:
                os.replace(self.log, self.log.with_suffix(".log.1"))
        except OSError:
            pass

    def control(self, **kw):
        p = self.work / "control.json"
        try:
            cur = json.loads(p.read_text(encoding="utf-8"))
        except Exception:
            cur = {}
        cur.update(kw, at=time.time())
        p.write_text(json.dumps(cur), encoding="utf-8")

    def stop_soft(self):
        """Asks the renderer to stop after the clip it is on (however it was started)."""
        self.stopping = True
        self.control(stop=True, pause=False)

    def stop(self) -> str:
        """Stops this page's job now (the clip it was on is made again next time)."""
        with self.lock:
            self.stopping = True
            if not self.running():
                return ""
            p = self.proc
            try:
                if os.name == "nt":
                    p.send_signal(__import__("signal").CTRL_BREAK_EVENT)
                else:
                    p.terminate()
                p.wait(20)
            except Exception:
                p.kill()
            # Stopped on purpose, not crashed: the line it was on must not count against it
            try:
                st = rv.State(self.work / "state.db")
                st.put("current_line", "")
            except Exception:
                pass
            return ""

    def tail(self, n=60) -> str:
        if not self.log.exists():
            return ""
        with open(self.log, "rb") as f:
            f.seek(0, 2)
            size = f.tell()
            f.seek(max(0, size - 400000))
            text = f.read().decode("utf-8", "replace")
        # Progress bars (the model's, from a run started elsewhere) rewrite one line with \r: keep the last state
        # of each, and leave out lines that are only a bar, so the renderer's own messages stay in view
        bar = re.compile(r"^\s*\d+%\|.*\|\s*\d+/\d+")
        # (Windows writes \r\n: the \r that ends a line is not a rewrite, or every line would come out blank)
        lines = [ln.rstrip("\r").split("\r")[-1] for ln in text.split("\n")]
        lines = [ln for ln in lines if not bar.match(ln)]
        return "\n".join(lines[-n:])


class App:
    def __init__(self, work: Path, manifest: Path):
        self.work, self.manifest = work, manifest
        self.job = Job(work, manifest)
        self._r = None
        self._r_at = 0.0
        self._status, self._status_at = None, 0.0
        self.lock = threading.RLock()   # requests come on threads of their own; the renderer below is shared
        self.prefs_path = work / "gui_prefs.json"

    def r(self, fresh=False):
        """A renderer for reading state (never for rendering: that is the job's)."""
        if fresh or self._r is None or time.time() - self._r_at > 15.0:
            ns = argparse.Namespace(manifest=str(self.manifest), work=str(self.work), stage=0, device="cpu",
                                    no_review=False, no_wait=False)
            self._r = rv.Renderer(ns)
            self._r_at = time.time()
        return self._r

    def prefs(self) -> dict:
        try:
            return json.loads(self.prefs_path.read_text(encoding="utf-8"))
        except Exception:
            return {}

    def save_prefs(self, d):
        p = self.prefs() | d
        self.prefs_path.write_text(json.dumps(p, indent=1), encoding="utf-8")
        return p

    # ---------------------------------------------------------------- reads
    def live(self) -> dict:
        """What the renderer says it is doing (work/live.json), and whether it is alive: it beats every 4 s."""
        try:
            d = json.loads((self.work / "live.json").read_text(encoding="utf-8"))
        except Exception:
            return {"alive": False, "phase": "idle"}
        d["alive"] = d.get("phase") not in ("stopped", "finished") and time.time() - float(d.get("beat", 0)) < 20
        d["ours"] = self.job.running() and self.job.proc is not None and d.get("pid") == self.job.proc.pid
        try:
            c = json.loads((self.work / "control.json").read_text(encoding="utf-8"))
        except Exception:
            c = {}
        d["pause_asked"], d["stop_asked"] = bool(c.get("pause")), bool(c.get("stop"))
        return d

    def status(self) -> dict:
        """Computed at most every 3 seconds; every request in between gets the same answer (the page asks every
        couple of seconds, and the job's own log and state are what change). Actions clear it."""
        if self._status and time.time() - self._status_at < 3.0:
            return self._status
        t0 = time.time()
        self._status = self._status_now()
        self._status_at = time.time()
        self._status["took"] = round(self._status_at - t0, 2)
        return self._status

    def _status_now(self) -> dict:
        r = self.r()
        s = r.summary()
        s["live"] = self.live()
        s["job"] = {"running": self.job.running(), "name": self.job.name, "started": self.job.started,
                    "restarts": self.job.restarts, "last_exit": self.job.last_exit,
                    "outside": s["live"]["alive"] and not self.job.running()}
        s["log"] = self.job.tail()
        s["review_waiting"] = sum(x["designed"] for x in s["stages"] if x["stage"] == s["stage_now"])
        # Each focus group: how far its lines are, and what holds them (voices to design or to pick)
        s["focus"] = []
        done_ids = r.clip_sets()[0]
        for k, (about, pick) in rv.FOCUS.items():
            ls = [l for l in r.lines if pick(l)]
            if not ls:
                continue
            states = {}
            for vid in {l["voice"] for l in ls}:
                st = r.voice_state(r.voices[vid]) if vid in r.voices else "waiting"
                states[st] = states.get(st, 0) + 1
            s["focus"].append({"key": k, "about": about, "lines": len(ls), "done": sum(1 for l in ls if l["id"] in done_ids),
                               "voices": states})
        s["review_waiting"] = max(s["review_waiting"], sum(f["voices"].get("designed", 0) for f in s["focus"]))
        return s

    def tr(self):
        """A renderer for the trailer's voice and lines (trailer.json), for reading and for picks."""
        if not (HERE / "trailer.json").exists():
            return None
        ns = argparse.Namespace(manifest=str(self.manifest), work=str(self.work), stage=0, device="cpu",
                                no_review=False, no_wait=False, trailer=True)
        return rv.Renderer(ns)

    def trailer(self) -> dict:
        """The Trailer tab: the narrator (as on Approve) and each line with its takes, the one in use first."""
        t = self.tr()
        if not t:
            return {"error": "", "none": True}
        voices = [self.voices(0, only=v, r=t) for v in t.voices.values()]
        d = t.trailer_dir()
        lines = []
        for l in t.lines:
            key = l.get("key") or l["id"]
            cur = d / f"{key}.wav"
            takes = sorted((d / "takes").glob(f"{key}_*.wav"), reverse=True) if (d / "takes").exists() else []
            use = cur.read_bytes() if cur.exists() else b""
            c = t.state.clip(l["id"])
            lines.append({"id": l["id"], "key": key, "voice": l["voice"], "text": l["text"], "style": l.get("style", ""),
                          "at": l.get("at", ""), "status": c["status"] if c else "",
                          "file": f"trailer/{key}.wav" if cur.exists() else "",
                          "takes": [{"name": p.name, "file": f"trailer/takes/{p.name}",
                                     "in_use": bool(use) and p.stat().st_size == len(use) and p.read_bytes() == use}
                                    for p in takes]})
        live = self.live()
        return {"error": "", "voices": voices, "lines": lines, "folder": str(d),
                "running": self.job.running() and self.job.name == "trailer", "live": live}

    def voice(self, vid: str) -> dict:
        """One voice, as voices() gives it: what the Approve tab shows, without loading the whole stage."""
        r = self.r()
        v = r.voices.get(vid)
        if not v:
            return {"error": f"no voice {vid}"}
        return self.voices(0, only=v)

    def voices(self, stage: int, only=None, r=None) -> list:
        r = r or self.r()
        out = []
        done = {}
        for vid, n in r.state.db.execute("select voice, count(*) from clips where status in ('done','check') "
                                          "and settings=? group by voice", (rv.SETTINGS,)):
            done[vid] = n
        total = {}
        for l in r.lines:
            total[l["voice"]] = total.get(l["voice"], 0) + 1
        notes = self.notes()
        for v in [only] if only else r.stage_voices(stage):
            vid = v["id"]
            s = r.state.voice(vid) or {}
            d = r.vdir(vid)
            cands = [f"voices/{vid}/candidate_{k}.wav" for k in range(1, 10) if (d / f"candidate_{k}.wav").exists()]
            befores = sorted(str(p.relative_to(self.work)).replace("\\", "/") for p in d.glob("ref_before_*.wav"))
            try:
                about = json.loads((d / "about.json").read_text(encoding="utf-8"))
            except Exception:
                about = {}
            trials = [{"text": t["text"], "style": t.get("style", ""),
                       "files": [f"voices/{vid}/candidate_{k}_trial_{j}.wav" if (d / f"candidate_{k}_trial_{j}.wav").exists()
                                 else "" for k in range(1, len(cands) + 1)]}
                      for j, t in enumerate(about.get("trials", []), 1)]
            out.append({"id": vid, "name": v["name"], "title": v.get("title", ""), "kind": v["kind"],
                        "town": v.get("town", ""), "stage": int(v["stage"]), "trials": trials,
                        "notes": notes.get(vid, []),
                        "description": v["description"], "edited": bool(v.get("edited")),
                        "state": r.voice_state(v), "chosen": s.get("chosen"),
                        "scores": json.loads(s.get("scores") or "[]"), "candidates": cands, "before": befores,
                        "ref": f"voices/{vid}/ref.wav" if r.ref(vid).exists() else "",
                        # approved under an older description (the bible's facts changed since): kept, but worth a listen
                        "changed": s.get("status") == "approved" and bool(s.get("approved_desc"))
                                   and s.get("approved_desc") != v["description"], "line": about.get("line", ""),
                        "done": done.get(vid, 0), "lines": total.get(vid, 0)})
        return out[0] if only else out

    def notes(self) -> dict:
        """What was said about voices sent back (work/feedback.json): voice -> [{at, why, note, description}]."""
        try:
            return json.loads((self.work / "feedback.json").read_text(encoding="utf-8"))
        except Exception:
            return {}

    def queue(self) -> dict:
        """The approval round: every voice waiting for a pick, the current stage's first, and how far it has come."""
        r = self.r()
        now = r.stage_now()
        counts = {k: 0 for k in ("approved", "designed", "new", "waiting")}
        per = {}
        ids = []
        for st in r.stages():
            c = {k: 0 for k in counts}
            for v in r.stage_voices(st):
                k = r.voice_state(v)
                c[k] += 1
                counts[k] += 1
                if k == "designed":
                    ids.append((st != now, st, v.get("town", ""), v["name"], v["id"]))
            per[st] = c
        one = rv.CANDIDATES * (1 + rv.TRIALS) * r.state.avg_render_secs()   # seconds to design one voice
        live = self.live()
        return {"stage_now": now, "counts": counts, "stages": per, "ids": [x[-1] for x in sorted(ids)],
                "design_secs_left": per.get(now, {}).get("new", 0) * one,
                "designing": live.get("voice", "") if live.get("alive") and live.get("phase") == "designing" else "",
                "waiting_run": bool(live.get("alive") and live.get("phase") == "waiting")}

    def checks(self) -> list:
        r = self.r()
        rows = r.state.db.execute("select id, voice, score, path, heard from clips where status='check' and settings=? "
                                  "order by voice", (rv.SETTINGS,)).fetchall()
        text = {l["id"]: l["text"] for l in r.lines}
        return [{"id": i, "voice": v, "score": s, "file": p.replace("\\", "/"), "heard": h, "text": text.get(i, "")}
                for i, v, s, p, h in rows]

    def samples(self) -> dict:
        d = self.work / "samples"
        spec = self.work / "samples.json" if (self.work / "samples.json").exists() else HERE / "samples.json"
        made = sorted(p.name for p in d.glob("*.wav")) if d.exists() else []
        return {"spec": spec.read_text(encoding="utf-8"), "edited": spec.parent == self.work,
                "made": [f"samples/{m}" for m in made]}

    def ab(self) -> dict:
        d = self.work / "ab"
        res = {}
        try:
            res = json.loads((d / "result.json").read_text(encoding="utf-8"))
        except Exception:
            pass
        try:
            spec = json.loads((d / "spec.json").read_text(encoding="utf-8"))
        except Exception:
            spec = {"voices": [], "ways": [
                {"label": "A", "steps": 10, "cfg": 2.0, "hifi": False, "fresh": False},
                {"label": "B", "steps": 25, "cfg": 2.0, "hifi": False, "fresh": False},
                {"label": "C", "steps": 25, "cfg": 1.5, "hifi": False, "fresh": False},
                {"label": "D", "steps": 25, "cfg": 2.0, "hifi": True, "fresh": False},
                {"label": "E", "steps": 25, "cfg": 2.0, "hifi": True, "fresh": True}]}
        return {"spec": spec, "rows": res.get("rows", [])}

    @staticmethod
    def git_exe() -> str:
        """git, from PATH or where Windows installs usually put it (Git for Windows, GitHub Desktop's own copy),
        since a git that GitHub Desktop brought along is often not on PATH."""
        found = shutil.which("git")
        if found:
            return found
        local = os.environ.get("LOCALAPPDATA", "")
        guesses = [Path(os.environ.get(k, "")) / "Git" / "cmd" / "git.exe" for k in ("ProgramFiles", "ProgramFiles(x86)", "ProgramW6432")]
        guesses += [Path(local) / "Programs" / "Git" / "cmd" / "git.exe"]
        guesses += sorted(Path(local).glob("GitHubDesktop/app-*/resources/app/git/cmd/git.exe"), reverse=True) if local else []
        return next((str(g) for g in guesses if str(g) not in ("", ".") and g.is_file()), "")

    @staticmethod
    def find_repo(given: str) -> str:
        """The game folder from what was typed: quotes and spaces trimmed, and the folder with project.godot found
        if a folder inside it, or the one holding it, was given."""
        t = (given or "").strip().strip('"').strip("'").strip()
        if not t:
            return ""
        p = Path(t)
        for c in [p, *p.parents]:
            if (c / "project.godot").is_file():
                return str(c)
        if p.is_dir():
            for c in sorted(p.iterdir()):
                if c.is_dir() and (c / "project.godot").is_file():
                    return str(c)
        return ""

    def need_git(self, info) -> str:
        """Why git can't be used, in words, or "" when it can."""
        if not info["git"]:
            return ("git isn't found on this computer. Install Git for Windows (git-scm.com), or GitHub Desktop, "
                    "then restart this page.")
        if not info["repo_ok"]:
            return (f"No project.godot in {info['repo'] or 'the game folder'}: set the folder of your speeb-game "
                    f"copy on the Upload tab (the one with project.godot in it) and press Save.")
        if not info.get("repo_git"):
            return (f"{info['repo']} is a copy of the game without git (downloaded as a zip, or copied), so it "
                    f"can't fetch from GitHub. Set a folder you cloned with git on the Upload tab instead.")
        return ""

    def upload_info(self) -> dict:
        up = self.work / "upload"
        zips = []
        for z in sorted(up.glob("brelm-voices-stage*.zip")) if up.exists() else []:
            zips.append({"name": z.name, "path": str(z), "mb": round(z.stat().st_size / 1e6, 1)})
        p = self.prefs()
        given = p.get("repo", "")
        repo = self.find_repo(given) or given
        ok = bool(repo) and (Path(repo) / "project.godot").is_file()
        return {"zips": zips, "repo": repo, "repo_ok": ok, "git": self.git_exe(),
                "repo_git": ok and (Path(repo) / ".git").exists(),
                "branch": p.get("branch", "voices-stage1")}

    # ---------------------------------------------------------------- writes
    def act(self, what: str, d: dict) -> dict:
        self._status = None   # the next status shows what this did
        # A pick, an undo or a listen only touches the database, which is read live: no need to load the whole
        # manifest again for it (that took a second or more each time, and picks come quickly)
        r = self.r(fresh=what not in ("approve", "unapprove", "heard", "send-back", "skip"))
        if str(d.get("id", "")).startswith("trailer.") or what.startswith("trailer-"):
            r = self.tr()   # the trailer's narrator: the same database and folders, its own list of lines
            if what == "trailer-retake":   # another take of one line; the rest stay as they are
                l = next((x for x in r.lines if x.get("key") == d.get("key")), None)
                if not l:
                    return {"error": f"no trailer line {d.get('key')}"}
                r.state.db.execute("delete from clips where id=?", (l["id"],))
                r.state.db.commit()
                r.clip_path(l).unlink(missing_ok=True)
                if self.job.running():
                    return {"error": "", "note": "Another take is recorded " + ("in a moment." if self.job.name == "trailer"
                            else "when you next press Record the trailer voice (another job is running now).")}
                err = "The renderer is running from run_renderer.bat: stop it first." if self.live()["alive"] else self.job.start("trailer")
                return {"error": err, "note": "" if err else "Recording another take (the model loads first, about a minute)."}
            if what == "trailer-keep":   # an earlier take back in use
                src = r.trailer_dir() / "takes" / Path(str(d.get("take", ""))).name
                key = Path(str(d.get("key", ""))).name
                if not src.is_file() or not src.name.startswith(key + "_"):
                    return {"error": "That take isn't there."}
                shutil.copyfile(src, r.trailer_dir() / f"{key}.wav")
                return {"error": "", "note": f"{key}: that take is in use."}
        busy_outside = self.live()["alive"] and not self.job.running()
        if what == "start":
            if busy_outside:
                return {"error": "The renderer is already running (started from run_renderer.bat). Stop it first."}
            if d.get("job") == "ab" and not (self.work / "ab" / "spec.json").exists():
                return {"error": "Choose the voices for the comparison first."}
            return {"error": self.job.start(d.get("job", ""))}
        if what == "pause":
            self.job.control(pause=True)
            return {"error": "", "note": "Pausing after the clip it is on."}
        if what == "resume":
            self.job.control(pause=False)
            return {"error": "", "note": "Carrying on."}
        if what == "stop":
            self.job.stop_soft()
            return {"error": "", "note": "Stopping after the clip it is on. Nothing is lost."}
        if what == "stop-now":
            if not self.job.running():
                return {"error": "Only a job started from this page can be stopped at once. Close its window instead."}
            return {"error": self.job.stop()}
        running = self.job.running() or busy_outside
        # Picks for voices that wait for one are safe while it runs: none of their lines are recorded yet, and the
        # renderer takes them up within a minute. Changing a voice that is already recording still needs a stop.
        live_ok = ("settings", "describe", "samples-spec", "ab-spec", "prefs", "get-lines")
        if running and what in ("approve", "redesign", "send-back", "unapprove") and d.get("id") in r.voices:
            lv = self.live()
            if lv.get("alive") and lv.get("voice") == d["id"] and lv.get("phase") in ("designing", "recording"):
                return {"error": "The renderer is on that voice right now. Give it a moment."}
            if what == "unapprove" or r.voice_state(r.voices[d["id"]]) in ("designed", "new"):
                live_ok = live_ok + (what,)
        if running and what not in live_ok:
            return {"error": f"Stop '{self.job.name}' first: it is using the same files."}
        if what == "approve":
            r.approve(d["id"], int(d["n"]) if d.get("n") else None)
        elif what == "approve-all":
            for v in r.stage_voices(r.stage_now()):
                if r.voice_state(v) == "designed":
                    r.approve(v["id"])
        elif what == "redesign":
            r.redesign(d["id"])
        elif what == "send-back":   # none of the candidates will do: new ones, from a description that says why
            vid = d["id"]
            why = [str(w) for w in d.get("why", [])][:10]
            desc = (d.get("description") or "").strip()
            p = self.work / "descriptions.json"
            cur = json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}
            if desc and desc != r.voices[vid]["description"]:
                cur[vid] = desc
                p.write_text(json.dumps(cur, ensure_ascii=False, indent=1), encoding="utf-8")
            notes = self.notes()
            notes.setdefault(vid, []).append({"at": time.time(), "why": why, "note": str(d.get("note", ""))[:500],
                                              "description": desc or r.voices[vid]["description"]})
            (self.work / "feedback.json").write_text(json.dumps(notes, ensure_ascii=False, indent=1), encoding="utf-8")
            r.redesign(vid)
            self._r = None
            return {"error": "", "note": "Sent back: new candidates are designed next."}
        elif what == "unapprove":   # undo a pick from the approval round, before any line is recorded in it
            vid = d["id"]
            s = r.state.voice(vid)
            n = r.state.db.execute("select count(*) from clips where voice=? and status in ('done','check')", (vid,)).fetchone()[0]
            if not s or s["status"] != "approved":
                return {"error": "That voice isn't approved."}
            if n:
                return {"error": f"{n} of its lines are recorded already. Pick another candidate on the Voices tab instead (with the renderer stopped)."}
            r.state.set_voice(vid, status="designed")
        elif what == "adopt":
            src = (self.work / d["file"]).resolve()
            if self.work.resolve() not in src.parents:
                return {"error": "not a file of the work folder"}
            r.adopt(d["id"], src, d.get("line") or r.design_line(d["id"]))
        elif what == "restore":
            src = (self.work / d["file"]).resolve()
            if self.work.resolve() not in src.parents:
                return {"error": "not a file of the work folder"}
            r.adopt(d["id"], src, d.get("line") or r.design_line(d["id"]))
        elif what == "describe":
            p = self.work / "descriptions.json"
            cur = json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}
            text = (d.get("description") or "").strip()
            if text:
                cur[d["id"]] = text
            else:
                cur.pop(d["id"], None)   # back to the manifest's
            p.write_text(json.dumps(cur, ensure_ascii=False, indent=1), encoding="utf-8")
        elif what == "settings":
            p = self.work / "settings.json"
            cur = json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}
            for k, (name, kind) in rv.EDITABLE.items():
                if k in d and d[k] not in ("", None):
                    cur[k] = kind(d[k]) if kind is not bool else bool(d[k])
            p.write_text(json.dumps(cur, indent=1), encoding="utf-8")
            return {"settings": rv.load_settings(self.work), "note": "Saved. A running job picks it up when it next starts."}
        elif what == "settings-reset":
            (self.work / "settings.json").unlink(missing_ok=True)
        elif what == "samples-spec":
            text = d.get("spec", "")
            if not text.strip():
                (self.work / "samples.json").unlink(missing_ok=True)
            else:
                try:
                    json.loads(text)
                except ValueError as e:
                    return {"error": f"That isn't valid JSON: {e}"}
                (self.work / "samples.json").write_text(text, encoding="utf-8")
        elif what == "ab-spec":
            (self.work / "ab").mkdir(parents=True, exist_ok=True)
            (self.work / "ab" / "spec.json").write_text(json.dumps(d["spec"], ensure_ascii=False, indent=1), encoding="utf-8")
        elif what == "ab-clear":
            shutil.rmtree(self.work / "ab", ignore_errors=True)
        elif what == "use-way":
            w = d["way"]
            return self.act("settings", {"steps": w.get("steps"), "cfg": w.get("cfg"), "hifi": bool(w.get("hifi"))})
        elif what == "pack":
            r.pack(int(d["stage"]))
        elif what == "pack-focus":   # a "record these first" group, packed on its own for a release
            k = d.get("focus", "")
            if k not in rv.FOCUS:
                return {"error": f"unknown group {k}"}
            r.focus = k
            try:
                z = r.pack(r.stage_now())
            finally:
                r.focus = ""
            self._r = None
            return {"error": "", "note": f"Packed: {z.name} in the upload folder."}
        elif what == "uploaded":
            st = int(d["stage"])
            if not r.state.get(f"packed_{st}"):
                return {"error": f"Stage {st} has not been packed yet."}
            r.state.put(f"uploaded_{st}", time.time())
        elif what == "reset":
            return self.reset(d.get("kind", ""), int(d.get("stage") or 0))
        elif what == "prefs":
            return {"prefs": self.save_prefs({k: d[k] for k in ("repo", "branch") if k in d})}
        elif what == "copy-to-repo":
            return self.copy_to_repo(int(d["stage"]))
        elif what == "get-lines":
            return self.get_lines()
        elif what == "git":
            return self.git(int(d["stage"]))
        else:
            return {"error": f"unknown action {what}"}
        self._r = None
        return {"error": ""}

    def reset(self, kind: str, st: int) -> dict:
        """retry: try the set-aside lines again. lines: record a stage's lines again (voices kept).
        all: a stage from scratch (its voices designed again too). Nothing is deleted outright: what a reset
        replaces is moved to work/reset-<time>/."""
        r = self.r(fresh=True)
        db = r.state.db
        if kind == "retry":
            db.execute("delete from clips where status='failed'")
            db.execute("delete from meta where k like 'crashes_%' or k like 'errors_%'")
            db.commit()
            return {"error": "", "note": "Lines set aside after crashes will be tried again."}
        if kind not in ("lines", "all") or st not in r.stages():
            return {"error": "unknown reset"}
        keep = self.work / f"reset-{time.strftime('%Y%m%d-%H%M%S')}"
        vids = [v["id"] for v in r.stage_voices(st)]
        moved = 0
        for vid in vids:
            src = self.work / "out" / "voice" / vid
            if src.exists():
                (keep / "out").mkdir(parents=True, exist_ok=True)
                shutil.move(str(src), str(keep / "out" / vid))
                moved += 1
        db.execute("delete from clips where stage=?", (st,))
        for k in (f"packed_{st}", f"uploaded_{st}"):
            db.execute("delete from meta where k=?", (k,))
        if kind == "all":
            for vid in vids:
                src = r.vdir(vid)
                if src.exists():
                    (keep / "voices").mkdir(parents=True, exist_ok=True)
                    shutil.move(str(src), str(keep / "voices" / vid))
                db.execute("delete from voices where id=?", (vid,))
        db.commit()
        self._r = None
        what = "lines and voices" if kind == "all" else "lines"
        return {"error": "", "note": f"Stage {st} starts over ({what}). The old files are kept in {keep.name}."}

    def copy_to_repo(self, st: int) -> dict:
        info = self.upload_info()
        if not info["repo_ok"]:
            return {"error": "Set the folder of your speeb-game copy first (the one with project.godot in it)."}
        z = self.work / "upload" / f"brelm-voices-stage{st}.zip"
        if not z.exists():
            return {"error": f"Pack stage {st} first."}
        dest = Path(info["repo"]) / "assets"
        n = 0
        # Lines whose words changed or went away leave recordings nobody plays: take those out of the voices
        # this manifest knows (git keeps them, and the game only ever asks for current lines)
        r = self.r()
        current = {(l["voice"], l["id"]) for l in r.lines}
        gone = 0
        for vid in r.voices:
            d = dest / "voice" / vid
            for f in d.glob("*.ogg") if d.is_dir() else []:
                if (vid, f.stem) not in current:
                    f.unlink()
                    Path(str(f) + ".import").unlink(missing_ok=True)
                    gone += 1
        with zipfile.ZipFile(z) as zf:
            for m in zf.namelist():
                if not m.startswith("voice/") or m.endswith("/") or ".." in m:
                    continue
                out = dest / m
                out.parent.mkdir(parents=True, exist_ok=True)
                with zf.open(m) as src, open(out, "wb") as f:
                    shutil.copyfileobj(src, f)
                n += 1
        return {"error": "", "note": f"Copied {n} files into {dest / 'voice'}."
                + (f" Took out {gone} recording(s) of lines that changed or went away." if gone else "")}

    def get_lines(self) -> dict:
        """New lines from GitHub: the manifest on main, from your speeb-game copy's origin (git fetch, which
        changes none of your files there). The old manifest is kept in work/manifests/. A running renderer reads
        the new one at its next round, so new voices are designed and new lines recorded without a restart."""
        info = self.upload_info()
        if self.need_git(info):
            return {"error": self.need_git(info)}
        repo = info["repo"]
        run = lambda *a: subprocess.run([info["git"], *a], cwd=repo, capture_output=True, text=True, encoding="utf-8",
                                        errors="replace")
        p = run("fetch", "origin", "main")
        if p.returncode:
            return {"error": "git fetch failed: " + (p.stderr or p.stdout)[-400:]}
        p = run("show", "origin/main:tools/voices/manifest.json")
        if p.returncode:
            return {"error": "No manifest on main: " + p.stderr[-300:]}
        try:
            new = json.loads(p.stdout)
            assert new.get("format") == 1 and new["voices"] and new["lines"]
        except Exception as e:
            return {"error": f"The manifest on main doesn't read right ({type(e).__name__}); nothing changed."}
        old = json.loads(self.manifest.read_text(encoding="utf-8"))
        ov, nv = {v["id"] for v in old["voices"]}, {v["id"] for v in new["voices"]}
        ol, nl = {l["id"] for l in old["lines"]}, {l["id"] for l in new["lines"]}
        od = {v["id"]: v["description"] for v in old["voices"]}
        facts = sum(1 for v in new["voices"] if v["id"] in od and od[v["id"]] != v["description"])
        summary = {"voices_new": len(nv - ov), "voices_gone": len(ov - nv), "lines_new": len(nl - ol),
                   "lines_gone": len(ol - nl), "descriptions_changed": facts}
        # The renderer's own files on main, when they differ from these: worth updating once nothing runs
        code = []
        for f in ("render_voices.py", "gui.py", "gui.html", "ab.py", "samples.py", "trailer.json"):
            q = run("show", f"origin/main:tools/voices/{f}")
            if q.returncode == 0 and (HERE / f).exists() and \
                    q.stdout.replace("\r\n", "\n") != (HERE / f).read_text(encoding="utf-8").replace("\r\n", "\n"):
                code.append(f)
        if not any(summary.values()):
            return {"error": "", "summary": summary, "code": code, "note": "No new lines: this is the same as main's."}
        keep = self.work / "manifests"
        keep.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(self.manifest, keep / f"manifest_{time.strftime('%Y%m%d_%H%M%S')}.json")
        tmp = self.manifest.with_suffix(".tmp")
        tmp.write_text(p.stdout, encoding="utf-8")
        os.replace(tmp, self.manifest)
        self._r = None
        return {"error": "", "summary": summary, "code": code,
                "note": f"New lines in: {summary['lines_new']} new, {summary['lines_gone']} gone, "
                        f"{summary['voices_new']} new voice(s). Recorded as the run goes."}

    def git(self, st: int) -> dict:
        info = self.upload_info()
        if self.need_git(info):
            return {"error": self.need_git(info)}
        repo, br = info["repo"], info["branch"] or f"voices-stage{st}"
        steps = [["git", "fetch", "origin", "main"], ["git", "checkout", "-B", br, "origin/main"],
                 ["git", "add", "assets/voice"], ["git", "commit", "-m", f"Voices: stage {st} recordings"],
                 ["git", "push", "-u", "origin", br]]
        out = []
        for s in steps:
            p = subprocess.run([info["git"], *s[1:]], cwd=repo, capture_output=True, text=True, encoding="utf-8", errors="replace")
            out.append(f"$ {' '.join(s)}\n{p.stdout}{p.stderr}".rstrip())
            if p.returncode != 0:
                return {"error": f"'{' '.join(s)}' failed; see below.", "out": "\n\n".join(out)}
        return {"error": "", "out": "\n\n".join(out),
                "note": f"Pushed to branch {br}. Open a pull request for it on GitHub, or tell Claude in the thread."}


def make_handler(app: App):
    page = (HERE / "gui.html").read_bytes()

    class H(BaseHTTPRequestHandler):
        def log_message(self, *a):
            pass

        def _local(self) -> bool:
            host = (self.headers.get("Host") or "").split(":")[0]
            origin = self.headers.get("Origin") or ""
            return host in ("127.0.0.1", "localhost") and (not origin or "//127.0.0.1" in origin or "//localhost" in origin)

        def _send(self, code, body: bytes, kind="application/json"):
            try:
                self.send_response(code)
                self.send_header("Content-Type", kind)
                self.send_header("Content-Length", str(len(body)))
                self.send_header("Cache-Control", "no-store")
                self.end_headers()
                self.wfile.write(body)
            except ConnectionError:   # the browser hung up first (a reload, a closed tab, a skipped clip): nothing to tell
                self.close_connection = True

        def _json(self, obj, code=200):
            self._send(code, json.dumps(obj, ensure_ascii=False).encode("utf-8"))

        def do_GET(self):
            if not self._local():
                return self._send(403, b"forbidden", "text/plain")
            u = urlparse(self.path)
            q = parse_qs(u.query)
            try:
                if u.path == "/":
                    return self._send(200, page, "text/html; charset=utf-8")
                api = {"/api/status": app.status, "/api/queue": app.queue, "/api/checks": app.checks,
                       "/api/samples": app.samples, "/api/ab": app.ab, "/api/upload": app.upload_info,
                       "/api/voices": lambda: app.voices(int(q.get("stage", ["1"])[0])),
                       "/api/voice": lambda: app.voice(q.get("id", [""])[0]), "/api/trailer": app.trailer}
                if u.path in api:
                    with app.lock:   # one request at a time uses the shared renderer and its database
                        return self._json(api[u.path]())
                if u.path.startswith("/work/"):
                    f = (app.work / unquote(u.path[6:])).resolve()
                    if app.work.resolve() not in f.parents or not f.is_file():
                        return self._send(404, b"not found", "text/plain")
                    return self._send(200, f.read_bytes(), mimetypes.guess_type(f.name)[0] or "application/octet-stream")
            except Exception as e:
                return self._json({"error": f"{type(e).__name__}: {e}"}, 500)
            self._send(404, b"not found", "text/plain")

        def do_POST(self):
            if not self._local():
                return self._send(403, b"forbidden", "text/plain")
            u = urlparse(self.path)
            if not u.path.startswith("/api/act/"):
                return self._send(404, b"not found", "text/plain")
            n = int(self.headers.get("Content-Length") or 0)
            try:
                d = json.loads(self.rfile.read(n) or b"{}")
                with app.lock:
                    return self._json(app.act(u.path[9:], d))
            except SystemExit as e:
                return self._json({"error": str(e)})
            except Exception as e:
                return self._json({"error": f"{type(e).__name__}: {e}"}, 500)

    return H


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--manifest", default=str(HERE / "manifest.json"))
    ap.add_argument("--work", default=str(HERE / "work"))
    ap.add_argument("--no-browser", action="store_true")
    a = ap.parse_args(argv)
    work = Path(a.work)
    work.mkdir(parents=True, exist_ok=True)
    app = App(work, Path(a.manifest))
    srv = ThreadingHTTPServer(("127.0.0.1", a.port), make_handler(app))
    url = f"http://127.0.0.1:{a.port}/"
    print(f"Brelm voices control page: {url}\nKeep this window open while you use it. Closing it stops any job it started.")
    if not a.no_browser:
        threading.Timer(0.8, lambda: webbrowser.open(url)).start()
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        app.job.stop()


if __name__ == "__main__":
    main()
