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
}
RESTARTS = 50   # a crash in a "go" job starts it again, as run.bat does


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
                                     env={**os.environ, "PYTHONIOENCODING": "utf-8"}, creationflags=flags)

    def _watch(self):
        while True:
            p = self.proc
            code = p.wait()
            self.last_exit = code
            if self.stopping or not self.name.startswith("go") or code in (0, 130) or self.restarts >= RESTARTS:
                return
            self.restarts += 1
            with open(self.log, "a", encoding="utf-8") as f:
                f.write(f"\nThe renderer stopped unexpectedly (code {code}). Starting again in 10 s "
                        f"({self.restarts}/{RESTARTS}).\n")
            time.sleep(10)
            if self.stopping:
                return
            with self.lock:
                self._spawn()

    def stop(self) -> str:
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
            f.seek(max(0, size - 20000))
            text = f.read().decode("utf-8", "replace")
        # progress bars rewrite one line with \r: keep the last state of each
        lines = [ln.split("\r")[-1] for ln in text.split("\n")]
        return "\n".join(lines[-n:])


class App:
    def __init__(self, work: Path, manifest: Path):
        self.work, self.manifest = work, manifest
        self.job = Job(work, manifest)
        self._r = None
        self._r_at = 0.0
        self.prefs_path = work / "gui_prefs.json"

    def r(self, fresh=False):
        """A renderer for reading state (never for rendering: that is the job's)."""
        if fresh or self._r is None or time.time() - self._r_at > 3.0:
            ns = argparse.Namespace(manifest=str(self.manifest), work=str(self.work), stage=0, device="cpu",
                                    no_review=False)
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
    def status(self) -> dict:
        r = self.r()
        s = r.summary()
        s["job"] = {"running": self.job.running(), "name": self.job.name, "started": self.job.started,
                    "restarts": self.job.restarts, "last_exit": self.job.last_exit}
        s["log"] = self.job.tail()
        s["review_waiting"] = sum(x["designed"] for x in s["stages"] if x["stage"] == s["stage_now"])
        return s

    def voices(self, stage: int) -> list:
        r = self.r()
        out = []
        done = {}
        for vid, n in r.state.db.execute("select voice, count(*) from clips where status in ('done','check') "
                                          "and settings=? group by voice", (rv.SETTINGS,)):
            done[vid] = n
        total = {}
        for l in r.lines:
            total[l["voice"]] = total.get(l["voice"], 0) + 1
        for v in r.stage_voices(stage):
            vid = v["id"]
            s = r.state.voice(vid) or {}
            d = r.vdir(vid)
            cands = [f"voices/{vid}/candidate_{k}.wav" for k in range(1, 10) if (d / f"candidate_{k}.wav").exists()]
            befores = sorted(str(p.relative_to(self.work)).replace("\\", "/") for p in d.glob("ref_before_*.wav"))
            try:
                about = json.loads((d / "about.json").read_text(encoding="utf-8"))
            except Exception:
                about = {}
            out.append({"id": vid, "name": v["name"], "title": v.get("title", ""), "kind": v["kind"],
                        "description": v["description"], "edited": bool(v.get("edited")),
                        "state": r.voice_state(v), "chosen": s.get("chosen"),
                        "scores": json.loads(s.get("scores") or "[]"), "candidates": cands, "before": befores,
                        "ref": f"voices/{vid}/ref.wav" if r.ref(vid).exists() else "", "line": about.get("line", ""),
                        "done": done.get(vid, 0), "lines": total.get(vid, 0)})
        return out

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

    def upload_info(self) -> dict:
        up = self.work / "upload"
        zips = []
        for z in sorted(up.glob("brelm-voices-stage*.zip")) if up.exists() else []:
            zips.append({"name": z.name, "path": str(z), "mb": round(z.stat().st_size / 1e6, 1)})
        p = self.prefs()
        repo = p.get("repo", "")
        ok = bool(repo) and (Path(repo) / "project.godot").exists()
        return {"zips": zips, "repo": repo, "repo_ok": ok, "git": shutil.which("git") is not None,
                "branch": p.get("branch", "voices-stage1")}

    # ---------------------------------------------------------------- writes
    def act(self, what: str, d: dict) -> dict:
        r = self.r(fresh=True)
        if what == "start":
            if d.get("job") == "ab" and not (self.work / "ab" / "spec.json").exists():
                return {"error": "Choose the voices for the comparison first."}
            return {"error": self.job.start(d.get("job", ""))}
        if what == "stop":
            return {"error": self.job.stop()}
        if self.job.running() and what not in ("settings", "describe", "samples-spec", "ab-spec", "prefs"):
            return {"error": f"Stop '{self.job.name}' first: it is using the same files."}
        if what == "approve":
            r.approve(d["id"], int(d["n"]) if d.get("n") else None)
        elif what == "approve-all":
            for v in r.stage_voices(r.stage_now()):
                if r.voice_state(v) == "designed":
                    r.approve(v["id"])
        elif what == "redesign":
            r.redesign(d["id"])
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
        elif what == "uploaded":
            st = int(d["stage"])
            if not r.state.get(f"packed_{st}"):
                return {"error": f"Stage {st} has not been packed yet."}
            r.state.put(f"uploaded_{st}", time.time())
        elif what == "prefs":
            return {"prefs": self.save_prefs({k: d[k] for k in ("repo", "branch") if k in d})}
        elif what == "copy-to-repo":
            return self.copy_to_repo(int(d["stage"]))
        elif what == "git":
            return self.git(int(d["stage"]))
        else:
            return {"error": f"unknown action {what}"}
        self._r = None
        return {"error": ""}

    def copy_to_repo(self, st: int) -> dict:
        info = self.upload_info()
        if not info["repo_ok"]:
            return {"error": "Set the folder of your speeb-game copy first (the one with project.godot in it)."}
        z = self.work / "upload" / f"brelm-voices-stage{st}.zip"
        if not z.exists():
            return {"error": f"Pack stage {st} first."}
        dest = Path(info["repo"]) / "assets"
        n = 0
        with zipfile.ZipFile(z) as zf:
            for m in zf.namelist():
                if not m.startswith("voice/") or m.endswith("/") or ".." in m:
                    continue
                out = dest / m
                out.parent.mkdir(parents=True, exist_ok=True)
                with zf.open(m) as src, open(out, "wb") as f:
                    shutil.copyfileobj(src, f)
                n += 1
        return {"error": "", "note": f"Copied {n} files into {dest / 'voice'}."}

    def git(self, st: int) -> dict:
        info = self.upload_info()
        if not info["repo_ok"] or not info["git"]:
            return {"error": "Needs git installed and the folder of your speeb-game copy set."}
        repo, br = info["repo"], info["branch"] or f"voices-stage{st}"
        steps = [["git", "fetch", "origin", "main"], ["git", "checkout", "-B", br, "origin/main"],
                 ["git", "add", "assets/voice"], ["git", "commit", "-m", f"Voices: stage {st} recordings"],
                 ["git", "push", "-u", "origin", br]]
        out = []
        for s in steps:
            p = subprocess.run(s, cwd=repo, capture_output=True, text=True, encoding="utf-8", errors="replace")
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
            self.send_response(code)
            self.send_header("Content-Type", kind)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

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
                if u.path == "/api/status":
                    return self._json(app.status())
                if u.path == "/api/voices":
                    return self._json(app.voices(int(q.get("stage", ["1"])[0])))
                if u.path == "/api/checks":
                    return self._json(app.checks())
                if u.path == "/api/samples":
                    return self._json(app.samples())
                if u.path == "/api/ab":
                    return self._json(app.ab())
                if u.path == "/api/upload":
                    return self._json(app.upload_info())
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
