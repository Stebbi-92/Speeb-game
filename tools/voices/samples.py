"""The test pack: shouts, crowd beds, a spoken office, chants and last words, from samples.json.

    run.bat samples          render whatever is missing, then write work/samples/samples.html to listen
    run.bat samples again    throw the pack away and make it fresh (new voices for designed ones too)

Each spoken part is kept in work/samples/parts/ as soon as it is made, so a stop loses nothing.
A part's voice is the renderer's approved voice when it has one (work/voices/<id>/ref.wav); otherwise it is
designed once from its description and that design is used for its every part, so a voice stays itself.
Nothing here touches the renderer's progress: its state.db and out/ are only read.

Kinds of sample:
  sequence   the parts one after another, "gap" seconds apart
  crowd      the parts scattered over "length" seconds at random loudness ("gain_db"), panned left and right,
             with a second pass of each, shifted, so there are no holes; a crowd bed to loop
  chant      every voice says each of "lines" together, started on the same beat; the longest sets the beat
"""
from __future__ import annotations

import hashlib
import html
import json
import random
import shutil
from pathlib import Path

SR_OUT = 48000


def _h(*parts) -> str:
    return hashlib.md5("\n".join(parts).encode("utf-8")).hexdigest()[:16]


class Samples:
    def __init__(self, renderer, path: Path):
        self.r = renderer
        self.spec = json.loads(path.read_text(encoding="utf-8"))
        self.dir = renderer.work / "samples"
        self.parts = self.dir / "parts"
        self.own = self.spec.get("voices", {})

    # -- voices
    def description(self, vid: str) -> str:
        if vid in self.own:
            return self.own[vid]
        v = self.r.voices.get(vid)
        if not v or not v.get("description"):
            raise SystemExit(f"samples.json: no voice {vid!r} in the manifest and none of its own")
        return v["description"]

    def ref(self, vid: str) -> Path | None:
        """The approved voice, else this pack's own design of it (made on first use)."""
        if vid not in self.own and self.r.voice_state(self.r.voices[vid]) == "approved":
            return self.r.ref(vid)
        p = self.dir / "voices" / f"{vid}.wav"
        if not p.exists():
            from render_voices import finish, write_wav
            line = "Made it through another night. That's something, isn't it."
            wav = self.r.eng.say(f"({self.description(vid)}){line}")
            write_wav(p, finish(wav, self.r.eng.sr), self.r.eng.sr)
            print(f"  designed {vid}", flush=True)
        return p

    def part(self, vid: str, style: str, text: str):
        """One spoken piece, as float32 mono at the engine's rate; cached on disk."""
        import numpy as np
        import soundfile as sf
        from render_voices import finish, write_wav
        p = self.parts / f"{_h(vid, style, text)}.wav"
        if not p.exists():
            self.r.checkpoint()
            self.r.live("samples", voice=vid, text=text)
            ref = self.ref(vid)
            said = f"({style}){text}" if style else text
            write_wav(p, finish(self.r.eng.say(said, ref), self.r.eng.sr), self.r.eng.sr)
            print(f"  {vid}: {text}", flush=True)
        x, sr = sf.read(str(p), dtype="float32")
        return np.asarray(x, dtype=np.float32).reshape(-1), sr

    # -- mixing
    @staticmethod
    def _db(d: float) -> float:
        return 10 ** (d / 20)

    def sequence(self, s):
        import numpy as np
        out, sr = [], SR_OUT
        for p in s["parts"]:
            x, sr = self.part(p["voice"], p.get("style", ""), p["text"])
            out += [x, np.zeros(int(sr * s.get("gap", 0.8)), np.float32)]
        x = np.concatenate(out) if out else np.zeros(1, np.float32)
        return np.stack([x, x], 1), sr

    def crowd(self, s):
        import numpy as np
        rnd = random.Random(s["id"])
        pieces = [self.part(p["voice"], p.get("style", ""), p["text"]) for p in s["parts"]]
        sr = pieces[0][1]
        n = int(sr * s.get("length", 20))
        mix = np.zeros((n, 2), np.float32)
        lo, hi = s.get("gain_db", [-14, -4])
        for rep in range(2):
            for x, _ in pieces:
                start = rnd.randrange(0, max(1, n - len(x) // 2))
                g = self._db(rnd.uniform(lo, hi) - 3 * rep)
                pan = rnd.uniform(-0.8, 0.8)
                seg = x[: n - start] * g
                mix[start:start + len(seg), 0] += seg * (1 - pan) / 2 ** 0.5
                mix[start:start + len(seg), 1] += seg * (1 + pan) / 2 ** 0.5
        f = int(0.5 * sr)   # soft ends, so it can be looped
        ramp = np.linspace(0, 1, f, dtype=np.float32)[:, None]
        mix[:f] *= ramp
        mix[-f:] *= ramp[::-1]
        return mix, sr

    def chant(self, s):
        import numpy as np
        vs, sr, out = s["voices"], SR_OUT, []
        for line in s["lines"]:
            takes = [self.part(v, s.get("style", ""), line) for v in vs]
            sr = takes[0][1]
            beat = max(len(x) for x, _ in takes)
            seg = np.zeros((beat, 2), np.float32)
            for i, (x, _) in enumerate(takes):
                pan = (i - (len(vs) - 1) / 2) * 0.5
                y = x * self._db(-4)
                seg[: len(y), 0] += y * (1 - pan) / 2 ** 0.5
                seg[: len(y), 1] += y * (1 + pan) / 2 ** 0.5
            out += [seg, np.zeros((int(sr * s.get("gap", 0.5)), 2), np.float32)]
        return np.concatenate(out), sr

    # -- the pack
    def make(self, fresh=False):
        import numpy as np
        import soundfile as sf
        if fresh and self.dir.exists():
            shutil.rmtree(self.dir)
        self.parts.mkdir(parents=True, exist_ok=True)
        rows = []
        for s in self.spec["samples"]:
            print(f"{s['id']}: {s['title']}", flush=True)
            mix, sr = getattr(self, s["kind"])(s)
            peak = float(np.abs(mix).max()) or 1.0
            if peak > 0.89:
                mix = mix * (0.89 / peak)
            out = self.dir / f"{s['id']}.wav"
            sf.write(str(out), mix, sr, subtype="PCM_16")
            words = [p["text"] for p in s.get("parts", [])] or s.get("lines", [])
            rows.append((s, out.name, len(mix) / sr, words))
        page = self.dir / "samples.html"
        page.write_text(self._page(rows), encoding="utf-8")
        print(f"\nThe test pack is ready: {page}")
        return page

    @staticmethod
    def _page(rows) -> str:
        e = html.escape
        body = "".join(
            f"<section><h2>{e(s['title'])} <small>{secs:.0f} s</small></h2><audio controls preload=none src='{e(f)}'></audio>"
            f"<p class=note>{e(s.get('note', ''))}</p><ul>{''.join(f'<li>{e(w)}</li>' for w in words)}</ul></section>"
            for s, f, secs, words in rows)
        return ("<!doctype html><meta charset=utf-8><title>Brelm voices: test pack</title><style>"
                "body{font:15px system-ui;max-width:760px;margin:2em auto;background:#16130f;color:#eadfcc}"
                "section{border-top:1px solid #4a3f30;padding:.6em 0}audio{width:100%}small,.note{color:#a8977d}"
                "</style><h1>Brelm voices: test pack</h1>" + body)
