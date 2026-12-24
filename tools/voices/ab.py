"""A comparison: the same lines in a few voices, made several ways, to hear which settings sound most natural.

    python render_voices.py ab      reads work/ab/spec.json (the control page writes it) and fills work/ab/

spec.json: {"voices": [...], "lines": {"<voice>": ["...", ...]} (optional; else two of the voice's own),
            "ways": [{"label": "A", "steps": 10, "cfg": 2.0, "hifi": false, "fresh": false}, ...]}
"fresh" designs the voice anew at that way's steps (best of the candidates by the word check) and clones from that;
otherwise the voice's own reference is used (its approved one, or this comparison's design if it has none).
Every clip is kept as it is made, so a stop loses nothing; work/ab/result.json lists them for the page.
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path


def _h(*p) -> str:
    return hashlib.md5("\n".join(map(str, p)).encode("utf-8")).hexdigest()[:12]


class Compare:
    def __init__(self, r):
        self.r = r
        self.dir = r.work / "ab"
        self.spec = json.loads((self.dir / "spec.json").read_text(encoding="utf-8"))

    def _design(self, vid, steps, cfg, tag) -> tuple[Path, str]:
        import render_voices as rv
        v = self.r.voices[vid]
        line = self.r.design_line(vid)
        out = self.dir / vid / f"ref_{tag}.wav"
        if not out.exists():
            self.r.checkpoint()
            self.r.live("comparing", voice=vid, text=line, way=tag, designing=True)
            best = None
            for c in range(rv.CANDIDATES):
                x = rv.finish(self.r.eng.say(f"({v['description']}){line}", steps=steps, cfg=cfg), self.r.eng.sr)
                heard = self.r.eng.hear(x, self.r.eng.sr, rv.names(line))
                score = 1.0 if heard is None else rv.match(line, heard)
                if best is None or score > best[0]:
                    best = (score, x)
            rv.write_wav(out, best[1], self.r.eng.sr)
            print(f"  designed {vid} afresh ({tag})", flush=True)
        return out, line

    def make(self):
        import render_voices as rv
        rows = []
        for vid in self.spec["voices"]:
            if vid not in self.r.voices:
                print(f"! no voice {vid}")
                continue
            lines = self.spec.get("lines", {}).get(vid) or []
            if not lines:
                own = [l for l in self.r.lines if l["voice"] == vid and "<" not in l["text"]]
                styled = [l for l in own if l.get("style")][:1]
                plain = [l for l in own if not l.get("style") and 20 <= len(l["text"]) <= 90][:2 - len(styled)]
                lines = [{"text": l["text"], "style": l.get("style", "")} for l in styled + plain]
            lines = [l if isinstance(l, dict) else {"text": l, "style": ""} for l in lines]
            have = self.r.voice_state(self.r.voices[vid]) == "approved"
            base_ref = self.r.ref(vid) if have else None
            base_text = self.r.ref_text(vid) if have else None
            for w in self.spec["ways"]:
                steps, cfg, hifi = int(w.get("steps", rv.STEPS)), float(w.get("cfg", rv.CFG)), bool(w.get("hifi", rv.HIFI))
                if w.get("fresh") or base_ref is None:
                    ref, rtext = self._design(vid, steps, cfg, w["label"] if w.get("fresh") else "own")
                else:
                    ref, rtext = base_ref, base_text
                for l in lines:
                    out = self.dir / vid / f"{w['label']}_{_h(l['text'], steps, cfg, hifi, w.get('fresh'))}.wav"
                    score = None
                    if not out.exists():
                        self.r.checkpoint()
                        self.r.live("comparing", voice=vid, text=l["text"], way=w["label"])
                        said = f"({l['style']}){l['text']}" if l["style"] else l["text"]
                        x = rv.finish(self.r.eng.say(said, ref, None if (l["style"] or not hifi) else rtext,
                                                     steps=steps, cfg=cfg), self.r.eng.sr)
                        rv.write_wav(out, x, self.r.eng.sr)
                        heard = self.r.eng.hear(x, self.r.eng.sr, rv.names(l["text"]))
                        score = None if heard is None else round(rv.match(l["text"], heard), 2)
                        print(f"  {vid} · {w['label']} · {l['text'][:40]} · {score}", flush=True)
                    rows.append({"voice": vid, "way": w["label"], "text": l["text"], "style": l["style"],
                                 "file": str(out.relative_to(self.r.work)).replace("\\", "/"), "score": score,
                                 "ref": str(ref.relative_to(self.r.work)).replace("\\", "/")})
        old = {}
        try:
            old = {x["file"]: x.get("score") for x in json.loads((self.dir / "result.json").read_text(encoding="utf-8"))["rows"]}
        except Exception:
            pass
        for x in rows:
            if x["score"] is None:
                x["score"] = old.get(x["file"])
        (self.dir / "result.json").write_text(json.dumps({"spec": self.spec, "rows": rows}, ensure_ascii=False, indent=1),
                                              encoding="utf-8")
        print(f"\nThe comparison is ready: {len(rows)} clips. Open the control page's Compare tab to listen.")
