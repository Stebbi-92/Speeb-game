#!/usr/bin/env python3
"""Builds tools/voices/manifest.json: every line that should be spoken, who speaks it, the voice facts
each voice is designed from, and the stage it is rendered in.

Sources (all in this repo, read fresh every run):
  docs/bible/13b-town-voices.md   the town lines: each town's named people, roll folk and shared town lines
  docs/bible/day-books/*.md       the Voice facts tables: age, gender, body, living, temper, "sets them apart"
  docs/bible/13-voices-and-barks.md  the shared barks by role, hour, weather and so on
  world/places.gd                 the talk window's lines (greet, about, rumours) of the named people
  docs/bible/16-road-lines.md     the wounded (section 12): the bandits' and the Unlit's voices and what they cry
  docs/bible/13c-wound-lines.md   the wounded: each person's own lines, two for each kind of wound
  world/quests.gd                 the quest dialogue: the beacon road and the stories
  world/spared.gd                 what a Hearthless who was spared says when he is met again
  world/*.gd (TALK)               the talk window's other answers: services, road-ledger ends, the Post, festivals

Run it again whenever any of those change; the renderer only renders what is new or changed.
Standard library only, so it runs anywhere:  python tools/voices/export_lines.py
"""
from __future__ import annotations

import hashlib
import json
import re
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent / "manifest.json"

# The 13b "## Town" headings (and, in the far lands, "### Town" headings) to the game's settlement keys.
TOWNS = {
    "cinderwick": "cinderwick", "the lantern well": "lanternwell", "saint hesk’s crossing": "hesk",
    "the quiet kiln": "kiln", "mourner’s rest": "mourners", "gallowmere": "gallowmere",
    "saltreach": "saltreach", "ember hollow": "emberhollow", "last light": "lastlight",
    "hearthholm": "hearthholm", "rimefold": "rimefold", "the hanging town": "hanging", "shadewell": "shadewell",
    "stillwater": "stillwater", "hornring": "hornring", "lens camp": "lenscamp", "hatch post": "hatchpost",
    "the near isles": "isles",
}
# 13b "##" sections whose "###" headings are towns rather than kinds of people
MULTI_TOWN = {"the far reaches", "the far shores"}
# Day book files to the town (or towns) they describe; within a file, "**Town.**" paragraphs switch town
DAYBOOK_TOWN = {
    "00": "cinderwick", "01": "lanternwell", "02": "hesk", "03": "kiln", "04": "mourners", "05": "gallowmere",
    "06": None, "07": None,
}

# Stage 1: the people the player hears most (13b, "The 20 people the player meets most"), plus everyone
# with a talk window in the game (world/places.gd PEOPLE). Everyone and everything else is stage 2.
MOST_MET = {
    "cinderwick": ["Maud", "Pim", "Tobin", "Wren", "Jessa Coldpan", "Abram", "Joss"],
    "lanternwell": ["Benedek", "Sister Agna", "Old Dov", "Mara Tull"],
    "hesk": ["Marro", "Margery", "Orla", "Iska"],
    "kiln": ["Old Hal", "Ysolde"],
    "mourners": ["Ione"],
    "gallowmere": ["Corvin", "Hester"],
}

# People of the road, who are in no town's day book: their voices, written from the bible (Lives, Chronicle,
# Art bible) until a Voice facts table has them. A table entry, when there is one, wins.
ROAD_VOICES = {
    "round.hob": "An old man in his seventies, a wandering pedlar, lean and road-worn, a pack frame of beads on his back. "
                 "A worn, warm, slightly hoarse voice, slow and unhurried; a dry, patient pedlar's patter, grief kept quiet under plain words.",
}

# A line's tags to how it is said. Anything not listed is read plainly.
STYLE = {
    "raid": "urgent, loud, frightened", "raid-held": "relieved, worn out", "raid-lost": "numb with grief",
    "worst": "tense, low, afraid", "hard": "wary", "night": "quiet, low, tired", "dawn": "sleepy, calm",
    "death": "quiet, grieving", "festival": "cheerful", "rain": "raised over the rain", "storm": "shouting over wind",
    "ash": "muffled, coughing slightly", "cast-out": "cold, unwelcoming", "keeper": "warm, grateful",
    "kin": "warm, familiar", "trusted": "friendly", "Unsafe": "tense", "seventh": "tense, quiet, grim",
    "Lantern Night": "solemn", "Restraint": "solemn, quiet",
    # The cries said on the moment (Voices and barks, 13. Reactions in town); not the "after" ones
    "A raid at the wall": "shouting urgently, out of breath", "A shot inside the walls": "shouting in alarm, frightened",
    "A pilgrim with a gun drawn in town": "sharp and wary",
    # The wounded (Voices and barks 20, Road lines 12). Stefan, 26 December: spoken with anxiety and fear.
    "wounded leg": "crying out in pain, panicking, voice shaking",
    "wounded bleed": "terrified, frantic, voice trembling, breathing fast",
    "wounded chest": "gasping for air, in pain, frightened, weak and breathless",
    "wounded arm": "in sharp pain, panicking, breath hissing",
    "wounded belly": "groaning in pain, frightened, strained and trembling",
    "wounded head": "dazed, confused, frightened, voice unsteady",
    "wounded plea": "desperate, pleading, frightened, close to tears",
    "wounded treated": "anxious, in pain, breathing fast, voice shaking",
    "wounded after": "shaken, trembling, anxious relief, out of breath",
    "wounded fading": "very weak, frightened, faint and trembling, fading",
    "wounded witness": "shouting in panic, horrified, frightened",
    "unlit leg": "soft, almost a whisper, in pain, hiding fear",
    "unlit bleed": "soft, almost a whisper, trembling, fear under calm words",
    "unlit chest": "whispering, gasping, breathless, fear under calm words",
    "unlit arm": "soft, almost a whisper, in pain, voice trembling",
    "unlit belly": "soft, strained with pain, frightened",
    "unlit head": "soft, dazed, uneasy, almost a whisper",
    "unlit plea": "whispering, lonely, afraid, voice trembling",
    "unlit after": "soft, shaken, uncertain, trembling",
    "unlit fading": "fading whisper, frightened, very weak",
    "unlit witness": "soft, anxious, almost a whisper",
    # One of the Hearthless who was bound and let go, met again some days on (world/spared.gd): no fear of dying now
    "bandit spared": "quiet, low and tired, wary, plain and sincere",
}
WOUND_CHAPTER = "20. The wounded"
WOUND_SHARE = 3   # how many shared lines of each kind of wound a townsperson's voice may be dealt one from
CALM_AFTER = {"A raid at the wall", "A shot inside the walls"}   # "(after, …)" in these is said once it is over


def slug(s: str) -> str:
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "_", s).strip("_")


def key(s: str) -> str:
    return re.sub(r"\s+", " ", s.replace("★", "").replace("'", "’").strip().lower())


def clip_id(voice: str, text: str) -> str:
    """The same id the game computes to find a line's recording: md5 of "<voice>\\n<text>", first 16 hex."""
    return hashlib.md5(f"{voice}\n{text}".encode("utf-8")).hexdigest()[:16]


LINE = re.compile(r"^- (?:\(([^)]*)\)\s*)?“(.+)”\s*$")


def parse_line(s: str):
    m = LINE.match(s.strip())
    if not m:
        return None
    tags = [t.strip() for t in (m.group(1) or "").split(",") if t.strip()]
    return tags, m.group(2).strip()


def split_names(head: str) -> tuple[list[str], str]:
    """'**★ Norbert, the Guild’s debt-collector**' -> (['Norbert'], 'the Guild’s debt-collector');
    '**Wynn and Ada, porters’ children**' -> (['Wynn', 'Ada'], ...)."""
    h = head.strip().strip("*").replace("★", "").strip()
    names, _, title = h.partition(", ")
    parts = re.split(r",\s*|\s+and\s+|\s*&\s*", names)
    return [p.strip() for p in parts if p.strip()], title.strip()


# ---------------------------------------------------------------------------------------------- day books
def read_facts() -> dict[str, dict[str, dict]]:
    """town -> name key -> facts row (plus the town's speech line)."""
    facts: dict[str, dict[str, dict]] = {}
    for f in sorted((ROOT / "docs/bible/day-books").glob("*.md")):
        town = DAYBOOK_TOWN.get(f.name[:2])
        towns = [town] if town else []
        lines = f.read_text(encoding="utf-8").splitlines()
        in_vf, speech, cols = False, "", []
        for ln in lines:
            if re.match(r"^#{2,3} Voice facts", ln):
                in_vf = True
                continue
            if not in_vf:
                continue
            if re.match(r"^#{1,3} ", ln):
                in_vf = False
                continue
            m = re.match(r"^\*\*(.+?)\.\*\*\s*(.*)", ln)
            if m and not ln.startswith("|"):
                # "**Hearthholm (the Frostmark).**", "**Lens Camp and Hatch Post.**"
                names = re.split(r"\s+and\s+", re.sub(r"\s*\(.*\)$", "", m.group(1)))
                ts = [TOWNS[key(x)] for x in names if key(x) in TOWNS]
                if ts:
                    towns, speech = ts, m.group(2).strip()
                continue
            if ln.startswith("|"):
                cells = [c.strip() for c in ln.strip().strip("|").split("|")]
                if cells and cells[0] == "Name":
                    cols = [slug(c) for c in cells]
                    continue
                if set("".join(cells)) <= set("-: ") or not cols or not towns:
                    continue
                row = dict(zip(cols, cells))
                row["town_speech"] = speech
                for t in towns:
                    facts.setdefault(t, {})[key(row["name"])] = row
            elif ln.strip() and not speech and not ln.startswith("**"):
                # the lead paragraph of a single-town file: the town's speech and what the place does to throats
                sm = re.search(r"speech is ([^.(]+)", ln)
                speech = sm.group(1).strip() if sm else " "
    return facts


def find_facts(facts: dict, town: str, name: str) -> dict | None:
    pool = facts.get(town, {})
    k = key(name)
    if k in pool:
        return pool[k]
    words = set(k.split())
    for fk, row in pool.items():   # "Captain Varro" vs "Varro", "Old Hal" vs "Hal"
        fw = set(fk.split())
        if fw <= words or words <= fw:
            return row
    if town != "*":   # someone the day books list under another place (the near isles' dwellings)
        hits = [r for t in facts for fk, r in facts[t].items() if fk == k]
        if len(hits) == 1:
            return hits[0]
    return None


def describe(row: dict, extra: str = "") -> str:
    """The voice design prompt, written from a person's voice facts."""
    age = row.get("age", "").strip()
    gender = row.get("gender", "").strip().lower()
    who = f"A {gender} of {age}" if age and gender else (f"A {gender}" if gender else "A person")
    speech = re.split(r"(?<=[.;])\s", row.get("town_speech", "").strip())[0].rstrip(";.")
    speech = f"Speaks the way their town does: {speech[0].lower() + speech[1:]}" if 0 < len(speech) <= 120 else ""
    bits = [who + ".", row.get("build_and_body", ""), row.get("temper", ""), row.get("sets_them_apart", ""), speech, extra]
    s = " ".join(b.strip().rstrip(".") + "." for b in bits if b and b.strip())
    return re.sub(r"\s+", " ", s).replace("..", ".")


# ---------------------------------------------------------------------------------------------- town voices
def read_town_voices(facts: dict):
    voices: dict[str, dict] = {}
    lines: list[dict] = []
    src = ROOT / "docs/bible/13b-town-voices.md"
    town = section = None
    group: list[str] = []
    group_voice_lines: dict[str, str] = {}
    multi = False
    for n, ln in enumerate(src.read_text(encoding="utf-8").splitlines(), 1):
        if ln.startswith("## "):
            h = key(ln[3:])
            multi = h in MULTI_TOWN
            town = None if multi else TOWNS.get(h)
            section, group = None, []
            continue
        if ln.startswith("### "):
            h = key(ln[4:])
            if multi and h == "crowd voices":
                section = h   # the crowd heading names its town: "**Saltreach digger, man**"
            elif multi:
                town, section = TOWNS.get(h), "town"
            else:
                section = h
            group = []
            continue
        if town is None:
            continue
        if ln.startswith("**") and ln.rstrip().endswith("**"):
            names, title = split_names(ln)
            if section == "crowd voices":
                h = key(ln.strip("* "))
                if multi:
                    town = next((t for n_, t in sorted(TOWNS.items(), key=lambda x: -len(x[0]))
                                 if h.startswith(n_) or h.startswith(n_.removeprefix("the "))), town)
                vid = f"{town}.crowd.{slug(ln.strip('* '))}"
                voices[vid] = {"id": vid, "town": town, "name": ln.strip("* "), "kind": "crowd", "title": "",
                               "description": "", "says": [], "src": f"13b:{n}"}
                group = [vid]
                continue
            group = []
            for nm in names:
                vid = f"{town}.{slug(nm)}"
                row = find_facts(facts, town, nm)
                kind = "roll" if section and "roll" in section else "named"
                voices.setdefault(vid, {"id": vid, "town": town, "name": nm, "title": title, "kind": kind,
                                        "facts": row, "description": describe(row) if row else "",
                                        "says": [], "src": f"13b:{n}"})
                group.append(vid)
            continue
        m = re.match(r"^Voice(?: \(([^)]+)\))?:\s*(.+)", ln.strip())
        if m and group:
            who = m.group(1)
            for vid in group:
                v = voices[vid]
                if who is None or slug(who) == vid.split(".")[-1] or len(group) == 1:
                    # The written voice entry leads; the day book facts fill in what it leaves out
                    # The written voice entry is the description; the day book facts are only the fallback
                    v["description"] = m.group(2).strip()
            continue
        m = re.match(r"^Says:\s*(.+)", ln.strip())
        if m and group and voices[group[0]]["kind"] == "crowd":
            voices[group[0]]["says"] = [s.strip() for s in m.group(1).split(",") if s.strip()]
            continue
        p = parse_line(ln)
        if not p:
            continue
        tags, text = p
        if not group:   # a town's own line (the camp, the city, the town): said by its crowd voices
            lines.append({"pool": f"town:{town}", "text": text, "tags": tags, "src": f"13b:{n}"})
            continue
        speaker = group[0]
        if len(group) > 1 and tags:   # '(Wynn, dusk) "…"'
            for vid in group:
                if slug(tags[0]) == vid.split(".")[-1]:
                    speaker, tags = vid, tags[1:]
                    break
        lines.append({"voice": speaker, "text": text, "tags": tags, "src": f"13b:{n}"})
    return voices, lines


# ---------------------------------------------------------------------------------------------- shared barks
def read_barks():
    out = []
    src = ROOT / "docs/bible/13-voices-and-barks.md"
    chapter = group = ""
    for n, ln in enumerate(src.read_text(encoding="utf-8").splitlines(), 1):
        if ln.startswith("## "):
            chapter, group = ln[3:].strip(), ""
            continue
        if ln.startswith("**") and ln.rstrip().endswith("**"):
            group = ln.strip("* ").strip()
            continue
        p = parse_line(ln)
        if p:
            tags, text = p
            out.append({"pool": "barks", "text": text, "tags": tags, "group": group, "chapter": chapter,
                        "src": f"13:{n}"})
    return out


# ---------------------------------------------------------------------------------------------- talk window
def read_wounded():
    """Road lines 12: the bandits' and the Unlit's voices, and what each says when hurt."""
    voices, lines, on = {}, [], False
    src = ROOT / "docs/bible/16-road-lines.md"
    for n, ln in enumerate(src.read_text(encoding="utf-8").splitlines(), 1):
        if ln.startswith("## "):
            on = ln[3:].strip() == "12. The wounded"
            continue
        if not on:
            continue
        m = re.match(r"^- \*\*(Bandit|Unlit) (\d+)\.\*\* Voice: (.+)", ln)
        if m:
            vid = f"road.{m.group(1).lower()}_{m.group(2)}"
            voices[vid] = {"id": vid, "town": "road", "name": f"{m.group(1)} {m.group(2)}", "title": "", "kind": "wounded",
                           "facts": {}, "description": m.group(3).strip(), "says": [], "src": f"16:{n}"}
            continue
        p = parse_line(ln)
        if p and p[0]:
            lines.append({"text": p[1], "tags": p[0], "src": f"16:{n}"})
    # Each line is dealt to one voice of its band, so no two bandits say the same thing
    dealt, turn = [], {}
    for l in lines:
        band = "road.unlit_" if l["tags"][0].startswith("unlit") else "road.bandit_"
        mine = [vid for vid in voices if vid.startswith(band)]
        if mine:
            i = turn.get(band, 0)
            turn[band] = i + 1
            dealt.append({"voice": mine[i % len(mine)], **l})
    return voices, dealt


def read_own_wounds(voices: dict) -> list[dict]:
    """Wound lines (13c): what each person says when hurt that nobody else says, under the voice's name."""
    out, vid = [], ""
    by_name = {v["name"]: v["id"] for v in voices.values() if v["kind"] in ("crowd", "wounded")}
    said: dict[str, int] = {}
    src = ROOT / "docs/bible/13c-wound-lines.md"
    for n, ln in enumerate(src.read_text(encoding="utf-8").splitlines(), 1):
        m = re.match(r"^\*\*(.+)\*\*$", ln.strip())
        if m:
            if m.group(1) not in by_name:
                sys.exit(f"13c:{n}: no voice is called {m.group(1)}")
            vid = by_name[m.group(1)]
            continue
        p = parse_line(ln)
        if p and p[0] and vid:
            if p[1] in said:
                sys.exit(f"13c:{n}: line {said[p[1]]} already says “{p[1]}”")
            said[p[1]] = n
            out.append({"voice": vid, "text": p[1], "tags": p[0], "src": f"13c:{n}"})
    return out


def wound_share(vids: list[str], lines: list[dict]) -> list[dict]:
    """The shared lines of the wounded, dealt out to one town's voices: at most one of each kind for a voice, and
    never the same one for two of them. A voice only gets a line from the WOUND_SHARE it was first given on
    26 December, which it may already have recorded."""
    kinds: dict[str, list[dict]] = {}
    for l in lines:
        kinds.setdefault(l["tags"][0], []).append(l)
    out = []
    for ls in kinds.values():
        wants = {vid: sorted(ls, key=lambda l: clip_id(vid, l["text"]))[:WOUND_SHARE] for vid in vids}
        holder: dict[str, str] = {}

        def deal(vid: str, tried: set) -> bool:
            for l in wants[vid]:
                if l["text"] in tried:
                    continue
                tried.add(l["text"])
                if l["text"] not in holder or deal(holder[l["text"]], tried):
                    holder[l["text"]] = vid
                    return True
            return False

        for vid in vids:
            deal(vid, set())
        out += [{**{k: l[k] for k in ("text", "tags", "src")}, "voice": holder[l["text"]]}
                for l in ls if l["text"] in holder]
    return out


def read_spared(voices: dict) -> list[dict]:
    """world/spared.gd WORDS: what a Hearthless who was spared says when he is met again, in the words the game says
    (a clip's id is made from them). Any of the men of the road may be the one (Enemy.wound_voice)."""
    w = _gd_literal((ROOT / "world/spared.gd").read_text(encoding="utf-8"), "WORDS")
    texts = [w["hail"], *w["say"], w["come_in"]]
    return [{"voice": f"road.bandit_{i}", "text": para, "tags": ["bandit spared"], "src": "spared.gd"}
            for i in range(1, 5) if f"road.bandit_{i}" in voices for t in texts for para in pieces(t)]


def write_wounded(voices, out_lines):
    """assets/voice/wounded.json: for each voice, what it cries for each kind of wound (leg, bleed, chest, arm,
    belly, head, plea, treated, after, fading, witness)."""
    out = {}
    for l in out_lines:
        k = next((t.split(" ", 1)[1] for t in l["tags"] if re.match(r"^(wounded|unlit) [a-z]+$", t)), "")
        if k:
            out.setdefault(l["voice"], {}).setdefault(k, []).append(l["text"])
    path = ROOT / "assets/voice/wounded.json"
    path.write_text(json.dumps(out, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
    print(f"the wounded: {sum(len(x) for v in out.values() for x in v.values())} lines in {len(out)} voices")


def read_people():
    """world/places.gd PEOPLE: id, name, town and the talk window's lines. <dir:…> becomes each compass word."""
    s = (ROOT / "world/places.gd").read_text(encoding="utf-8")
    i = s.index("const PEOPLE := {")
    j = s.index("\n}\n", i)
    body = s[i:j]
    people = {}
    for m in re.finditer(r'^\t"(\w+)": \{\n(.*?)^\t\},?$', body, re.S | re.M):
        pid, blk = m.group(1), m.group(2)
        g = lambda k: (re.search(rf'"{k}": "((?:[^"\\]|\\.)*)"', blk) or [None, ""])[1]
        rumors = []
        rm = re.search(r'"rumors": \[(.*?)\]', blk, re.S)
        if rm:
            rumors = re.findall(r'"((?:[^"\\]|\\.)*)"', rm.group(1))
        people[pid] = {"name": g("name"), "title": g("title"), "at": g("at"), "role": g("role"),
                       "city": bool(re.search(r'"city": true', blk)),
                       "lines": [x for x in [g("greet"), g("about")] if x] + rumors}
    return people


# The Voices and barks chapters whose untagged lines any townsperson may say ("Says: … any")
ANY_CHAPTERS = {"2. Greetings by standing", "3. By hour", "4. By weather", "6. What happened lately",
                "9. By the land’s danger", "10. More weather", "11. The calendar: seasons, days, feasts",
                "13. Reactions in town", "16. More of what happened lately"}
TOWN_CHAPTER = "7. Town lines"   # its groups are towns: their lines go to that town's crowd voices

def read_quests():
    """world/quests.gd: what the people say in the beacon road (MAIN) and the stories (STORIES): each story's
    pitch by its giver, and each talk step's answer by its speaker. The pilgrim's own lines ("ask") are not
    spoken. A long answer is recorded paragraph by paragraph, the way the talk window shows it; a paragraph the
    game fills in at play ({…} or %s) keeps the murmur."""
    s = (ROOT / "world/quests.gd").read_text(encoding="utf-8")
    out = []
    for key_ in ("say", "last"):   # "last": what a giver says when the last of several things is brought
        for m in re.finditer(r'"who": "(\w+)"((?:(?!\{"t":).)*?)"' + key_ + r'": "((?:[^"\\]|\\.)*)"', s, re.S):
            out.append((m.group(1), m.group(3), "quest"))
    for m in re.finditer(r'"giver": "(\w+)"(?:(?!"giver").)*?"pitch": "((?:[^"\\]|\\.)*)"', s, re.S):
        out.append((m.group(1), m.group(2), "pitch"))
    lines = []
    for pid, raw, kind in out:
        text = raw.replace('\\"', '"')
        for para in text.split("\\n\\n"):
            para = para.replace("\\n", " ").strip()
            if para and not re.search(r"\{[^}]*\}|%[sd]", para):
                lines.append((pid, para, kind))
    return lines


# ---------------------------------------------------------------------------------------------- the found
# The lost one of a town's "Finding <name>" work (world/lost_soul.gd, bible Road lines 11, approved Dec 24): one voice
# for each way of being lost, since any of twelve names may be any of them. The bible gives an age range and no sex;
# each voice is fixed to one, written from the bible's "Voice:" line.
LOST_VOICES = {
    "hurt": "A 32-year-old man, a scavenger, worn out and in pain after two nights in a hole with a swollen ankle; "
            "the breath short and catching; relief breaking through the pain.",
    "hiding": "A 24-year-old woman, a scavenger, whispering at first, jumpy and quick, hoarse from two nights of keeping silent.",
    "lost": "A 41-year-old man, a scavenger, dry-throated from the dust, talking too much and too fast from relief.",
    "waiting": "A 20-year-old woman, a scavenger, flat and tired, the hope dropping out of her voice on the first line.",
}


def _gd_literal(src: str, name: str):
    """A GDScript const of plain strings, lists and dicts, read as Python."""
    import ast
    i = src.index(f"const {name} := ")
    j = i + len(f"const {name} := ")
    depth, k = 0, j
    while True:
        ch = src[k]
        if ch == '"':
            k += 1
            while src[k] != '"':
                k += 2 if src[k] == "\\" else 1
        elif ch in "[{":
            depth += 1
        elif ch in "]}":
            depth -= 1
            if depth == 0:
                break
        k += 1
    return ast.literal_eval(src[j:k + 1])


def pieces(text: str) -> list[str]:
    """As WVoices.pieces: the paragraphs a line is recorded in."""
    out = []
    for p in text.split("\n\n"):
        p = p.replace("\n", " ").strip()
        if p.startswith("(") and p.endswith(")"):
            continue
        if len(p) >= 2 and p[0] == '"' and p[-1] == '"':
            p = p[1:-1].strip()
        if p:
            out.append(p)
    return out


def lost_fill(t: str, f: dict) -> str:
    """As WLost.fill."""
    for k, v in f.items():
        t = t.replace("{%s}" % k, v)
    d = f.get("dir", "")
    if d:
        up = d[0].upper() + d[1:]
        t = t.replace(". " + d, ". " + up).replace("\n" + d, "\n" + up)
    return t[:1].upper() + t[1:] if t else t


def read_lost(people) -> list[tuple[str, str, int]]:
    """(sort, piece, stage) for every way the found can speak: each paragraph with its fill-ins put in, for every
    giver (and their town), every direction and every friend's name it can take."""
    src = (ROOT / "world/lost_soul.gd").read_text(encoding="utf-8")
    words, home_all = _gd_literal(src, "WORDS"), _gd_literal(src, "HOME_ALL")
    qs = (ROOT / "world/quests.gd").read_text(encoding="utf-8")
    names = _gd_literal(qs, "LOST")
    pl = (ROOT / "world/places.gd").read_text(encoding="utf-8")
    i = pl.index("const SETTLEMENTS := {")
    towns = {}
    for m in re.finditer(r'^\t"(\w+)": \{\n\t\t"name": "([^"]+)"', pl[i:pl.index("\n}\n", i)], re.M):
        towns[m.group(1)] = m.group(2)
    givers = sorted({(p["name"], towns[p["at"]]) for p in people.values() if p["at"] in towns})
    out = []
    for sort, w in words.items():
        texts = [w["hail"], *[b[0] for b in w["beats"]], w.get("bind", ""), w["bye"], *w["home"], *home_all]
        for t in texts:
            for para in pieces(t):
                keys = set(re.findall(r"\{(\w+)\}", para))
                fills = [{}]
                if "giver" in keys or "town" in keys:
                    fills = [{"giver": g, "town": tn} for g, tn in givers]
                if "dir" in keys:
                    fills = [{**f, "dir": d} for f in fills for d in COMPASS]
                if "other" in keys:
                    fills = [{**f, "other": n} for f in fills for n in names]
                # One fill-in is a few dozen clips; a giver and a friend together are hundreds: those wait for stage 2
                stage = 2 if len(keys) > 1 and "other" in keys else 1
                for f in fills:
                    out.append((sort, lost_fill(para, f), stage))
    return out


def read_elder_word(people) -> list[tuple[str, str]]:
    """(person id, piece): what the one who speaks for each town says of its safety (world/elder_word.gd SAY), as
    WElderWord.speaker picks them: SPEAKS_FOR, else the town's elder, else its warden, else its first named person."""
    src = (ROOT / "world/elder_word.gd").read_text(encoding="utf-8")
    say, speaks_for = _gd_literal(src, "SAY"), _gd_literal(src, "SPEAKS_FOR")
    pl = (ROOT / "world/places.gd").read_text(encoding="utf-8")
    i = pl.index("const SETTLEMENTS := {")
    towns = re.findall(r'^\t"(\w+)": \{\n\t\t"name": ', pl[i:pl.index("\n}\n", i)], re.M)
    out = []
    for k in towns:
        pid = speaks_for.get(k)
        if not pid:
            here = [q for q, p in people.items() if p["at"] == k]
            pick = [q for q in here if people[q]["role"] == "elder"] or [q for q in here if people[q]["role"] == "warden"] or here
            pid = pick[0] if pick else None
        if pid:
            out += [(pid, t) for t in say.values()]
    return out


def read_walk_ons() -> list[tuple[str, str]]:
    """Walk-on lines of the isle folk (world/isle_folk.gd WALK_ON): (person id, line)."""
    src = (ROOT / "world/isle_folk.gd").read_text(encoding="utf-8")
    return [(pid, v[0]) for pid, v in _gd_literal(src, "WALK_ON").items()]


# ---------------------------------------------------------------------------------------------- the talk window
# What the talk-window people answer besides their greeting, their about, their rumours and the tales: the town's
# services (the healer, the smith, the coffer, the stable), the road ledger's ends (world/bands.gd ENDS and the bands
# of their own files), the Guild Post, the festivals, the wanted notices and the rebuilding. Each entry: the file, a
# const (its strings) or a function (the strings and consts it returns), who says it, and how it is voiced:
#   "quoted": the words in quotation marks only. A paragraph with none is narration and is left out, and a paragraph
#             with narration round its quotes is recorded as those words (WVoices.said, as the game speaks them).
#   "whole":  every paragraph as it stands (the speaker's own words, in or out of quotation marks).
#   "parts":  as "whole", for an answer the function puts together (+): each paragraph of its own words, the rest
#             coming from a const with an entry of its own.
# Who: "pid:a,b" (those people), "role:a,b" (everyone with one of those roles), "city" (the Crossing's quarters),
# "croft" (the Keeper's Croft), "festival" (each town's festival keeper), "coffer", "care" (as WTowns.talk_options
# offers them), "tales" (everyone who speaks in a tale or gives one), "any" (everyone with a talk window in a settlement).
# A line the game fills in at play ({…}, %s) where it is spoken keeps the murmur, as the quests' do.
TALK = [
    ("towns.gd", "REFUSALS", "city", "quoted"),
    ("low_brines.gd", "SAY_SHUT", "croft", "quoted"),
    ("towns.gd", "archive", "role:archivist", "quoted"),
    ("towns.gd", "captain", "role:captain", "quoted"),
    ("towns.gd", "pit_ask", "role:pitmaster", "quoted"),
    ("towns.gd", "care", "care", "quoted"),
    ("towns.gd", "tend", "role:healer", "quoted"),
    ("falls.gd", "treat", "role:healer", "quoted"),
    ("towns.gd", "coffer", "coffer", "quoted"),
    ("towns.gd", "stable", "role:elder", "quoted"),
    ("bands.gd", "SPOKEN", "role:elder,captain,warden", "quoted"),
    ("bands.gd", "ENDS", "who", "whole"),          # each end's "reply", by its "who"
    ("ninth_bands.gd", "SAY_THORA", "pid:thora", "quoted"),
    ("ninth_bands.gd", "SAY_ENNIS", "pid:ennis", "quoted"),
    ("ninth_bands.gd", "SAY_IDRIS", "pid:idris", "quoted"),
    ("ninth_bands.gd", "SAY_BAIR", "pid:bair", "quoted"),
    ("ninth_bands.gd", "SAY_ILEANA", "pid:ileana", "quoted"),
    ("low_brines.gd", "SAY_NELL", "pid:nell", "quoted"),
    ("low_brines.gd", "SAY_SOLVEIG", "pid:solveig", "quoted"),
    ("lampless.gd", "SAY_BENEDEK_TURN", "pid:benedek", "quoted"),
    ("lampless.gd", "SAY_APPRENTICE", "pid:benedek", "quoted"),
    ("dark_sailers.gd", "SAY_CORRA", "pid:corra", "quoted"),
    ("post.gd", "order", "pid:orla", "quoted"),
    ("post.gd", "SAY_ORDER", "pid:orla", "quoted"),   # (order() puts these together with the ride's narration)
    ("post.gd", "SAY_LATE", "pid:orla", "quoted"),
    ("post.gd", "SAY_EARLY", "pid:orla", "quoted"),
    ("afterward.gd", "_tell", "pid:brynja", "parts"),
    ("afterward.gd", "LINES", "pid:brynja", "whole"),  # the verse of each find she is shown, with what she says of it
    ("post.gd", "where", "pid:orla", "quoted"),
    ("city_life.gd", "board_text", "pid:hesk_marro", "quoted"),
    ("city_life.gd", "sell", "pid:hesk_marro", "quoted"),
    ("city_life.gd", "buy_far", "pid:hesk_marro", "quoted"),
    ("city_life.gd", "house_talk", "pid:hesk_marro", "quoted"),
    ("city_life.gd", "stand_talk", "pid:hesk_marro", "quoted"),
    ("city_life.gd", "card_text", "pid:crispin", "quoted"),
    ("city_life.gd", "bet_card", "pid:crispin", "quoted"),
    ("city_life.gd", "collect_card", "pid:crispin", "quoted"),
    ("city_life.gd", "back_me", "pid:crispin", "quoted"),
    ("city_life.gd", "board_dagny", "pid:dagny", "quoted"),
    ("city_life.gd", "claim_great", "pid:dagny", "quoted"),
    ("city_life.gd", "fill_pelts", "pid:dagny", "quoted"),
    ("city_life.gd", "sell_trophy", "pid:dagny", "quoted"),
    ("city_life.gd", "grille_text", "pid:percival", "quoted"),
    ("city_life.gd", "buy_percival", "pid:percival", "quoted"),
    ("city_life.gd", "toll_talk", "pid:corrigan", "quoted"),
    ("festivals.gd", "say_naming", "festival", "whole"),
    ("festivals.gd", "naming_words", "festival", "whole"),
    ("festivals.gd", "say_run", "festival", "whole"),
    ("festivals.gd", "say_lantern", "festival", "whole"),
    ("festivals.gd", "say_feast", "festival", "whole"),
    ("wanted.gd", "say_claim", "any", "whole"),
    ("wanted.gd", "say_take", "any", "whole"),
    ("afterward.gd", "_help", "any", "whole"),
    ("afterward.gd", "STAGES", "any", "whole"),    # each stage's "say", when it is brought
    ("afterward.gd", "SHORE_STAGE", "any", "whole"),
    ("quests.gd", "LOST_SAY", "tales", "whole"),
    ("quests.gd", "RIDDLE", "pid:ione", "quoted"),
    ("quests.gd", "RIDDLE_WRONG", "pid:ione", "quoted"),
    ("quests.gd", "RIDDLE_RIGHT", "pid:ione", "quoted"),
]
# Fields of a const's dicts that are spoken (the others are the pilgrim's asks, names and notes)
TALK_FIELDS = {"ENDS": "reply", "STAGES": "say", "SHORE_STAGE": "say"}
GD_STR = r'"((?:[^"\\]|\\.)*)"'


def _gd_unescape(s: str) -> str:
    return s.replace("\\n", "\n").replace('\\"', '"').replace("\\t", "\t").replace("\\\\", "\\")


def _gd_statement(src: str, start: int) -> str:
    """The text of the statement from start to the end of its line, with any brackets it opens closed."""
    depth, k = 0, start
    while k < len(src):
        ch = src[k]
        if ch == '"':
            k += 1
            while src[k] != '"':
                k += 2 if src[k] == "\\" else 1
        elif ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        elif ch == "\n" and depth <= 0 and not src[k - 1] == "\\":
            break
        k += 1
    return src[start:k]


def _gd_const(src: str, name: str) -> str | None:
    m = re.search(rf"^const {name}(?:\s*:\s*\w+)? := ", src, re.M)
    return _gd_statement(src, m.end()) if m else None


def _gd_strings(const: str) -> list[str]:
    """The strings of a const: a dict's values (not its keys), or every string of anything else."""
    if const.lstrip().startswith("{"):
        return [v for _k, v in re.findall(GD_STR + r"\s*:\s*" + GD_STR, const)]
    return re.findall(GD_STR, const)


def _gd_func(src: str, name: str) -> str | None:
    m = re.search(rf"^(?:static )?func {name}\(", src, re.M)
    if not m:
        return None
    a = src.index("\n", m.end()) + 1
    n = re.search(r"^\S", src[a:], re.M)
    return src[a: a + n.start()] if n else src[a:]


def quoted_words(s: str) -> str:
    """As WVoices.quoted_words: the words inside a paragraph's quotation marks, one after another."""
    parts = s.split('"')
    spans = [parts[i].strip() for i in range(1, len(parts) - 1, 2)]   # (an odd quotation mark is left out)
    spans = [x[:-1] + "." if x.endswith(",") else x for x in spans if x]
    return " ".join(spans)


def said(text: str) -> list[tuple[str, str, bool]]:
    """As WVoices.said: each piece of a line, the words in its quotation marks (when it has narration round them),
    and whether it is narration (a paragraph with no quotation marks, in a line that has some)."""
    quoted = text.count('"') >= 2
    out = []
    for p in text.split("\n\n"):
        s = p.replace("\n", " ").strip()
        if s.startswith("(") and s.endswith(")"):
            continue
        raw = s
        if len(s) >= 2 and s[0] == '"' and s[-1] == '"':
            s = s[1:-1].strip()
        if not s:
            continue
        whole = raw.count('"') == 2 and s != raw   # in quotation marks from end to end, with nothing round them
        words = "" if whole else quoted_words(raw)
        out.append((s, words, quoted and not whole and words == ""))
    return out


def talk_clips(text: str, mode: str) -> list[str] | None:
    """The clips a talk-window answer is spoken from, or None when a spoken piece is filled in at play."""
    out = []
    for s, words, narration in said(text):
        if mode in ("whole", "parts"):
            t = s
        elif narration:
            continue
        else:
            t = words or s
        if re.search(r"\{[^}]*\}|%[sd.0-9]", t):
            return None
        out.append(t)
    return out or None


def talk_who(people: dict, who: str) -> list[str]:
    here = lambda k: [q for q, p in people.items() if p["at"] == k]
    has = lambda k, roles: any(people[q]["role"] in roles for q in here(k))
    if who.startswith("pid:"):
        return [q for q in who[4:].split(",") if q in people]
    if who.startswith("role:"):
        return [q for q, p in people.items() if p["role"] in who[5:].split(",")]
    if who == "city":
        return [q for q, p in people.items() if p["city"]]
    if who == "croft":
        return here("croft")
    if who == "care":
        return [q for q, p in people.items() if p["role"] == "smith" or (p["role"] == "trader" and not has(p["at"], ["smith"]))]
    if who == "coffer":
        return [q for q, p in people.items() if p["role"] in ["elder", "trader", "warden", "quartermaster"] or
                (p["role"] != "healer" and not has(p["at"], ["elder", "trader"]))]
    if who == "festival":
        towns = dict.fromkeys(p["at"] for p in people.values())
        return [([q for q in here(k) if people[q]["role"] == "elder"] or here(k))[0] for k in towns]
    if who == "tales":
        qs = (ROOT / "world/quests.gd").read_text(encoding="utf-8")
        return [q for q in dict.fromkeys(re.findall(r'"(?:who|giver)": "(\w+)"', qs)) if q in people]
    if who == "any":
        pl = (ROOT / "world/places.gd").read_text(encoding="utf-8")
        i = pl.index("const SETTLEMENTS := {")
        towns = set(re.findall(r'^\t"(\w+)": \{\n\t\t"name": ', pl[i:pl.index("\n}\n", i)], re.M))
        return [q for q, p in people.items() if p["at"] in towns]
    raise SystemExit(f"talk: no such speakers {who!r}")


def read_talk(people) -> list[tuple[str, str]]:
    """(person id, clip text): the talk window's other answers (TALK), and the word a tale is taken with."""
    out = []
    for fn, sym, who, mode in TALK:
        src = (ROOT / "world" / fn).read_text(encoding="utf-8")
        texts: list[tuple[str, str]] = []   # (speaker rule, raw text)
        const = _gd_const(src, sym)
        if const is not None:
            field = TALK_FIELDS.get(sym)
            if field:
                for blk in re.findall(r"\{[^{}]*\}", const, re.S):
                    t = re.search(rf'"{field}": {GD_STR}', blk)
                    w = re.search(rf'"who": {GD_STR}', blk)
                    if t:
                        texts.append((f"pid:{w.group(1)}" if who == "who" and w else who, t.group(1)))
            else:
                texts += [(who, t) for t in _gd_strings(const)]
        else:
            body = _gd_func(src, sym)
            if body is None:
                raise SystemExit(f"talk: {fn} has no const or func {sym}")
            for m in re.finditer(r"\breturn\b", body):
                if "func(" in body[body.rfind("\n", 0, m.start()) + 1: m.start()]:
                    continue   # a lambda's return (a filter, a sort), not the answer
                st = _gd_statement(body, m.end())
                code = re.sub(GD_STR, '""', st)
                if re.search(r"\s%\s", code) or ("+" in code and mode != "parts"):
                    continue   # filled in (%) or put together (+) at play: it keeps the murmur
                texts += [(who, t) for t in re.findall(GD_STR, st)]
                for c in re.findall(r"\b([A-Z][A-Z_]+)\b", st):
                    cv = _gd_const(src, c)
                    if cv is not None and not TALK_FIELDS.get(c):
                        texts += [(who, t) for t in _gd_strings(cv)]
        if mode == "parts":
            texts = [(r, p) for r, t in texts for p in _gd_unescape(t).split("\n\n") if p.strip()]
        for rule, raw in texts:
            for variant in expand_dirs(_gd_unescape(raw).replace("\\", "")):
                clips = talk_clips(variant, mode)
                if clips:
                    out += [(pid, c) for pid in talk_who(people, rule) for c in clips]
    # Taking on a tale (world/wui.gd, the work cards' "I will do it.")
    ui = (ROOT / "world/wui.gd").read_text(encoding="utf-8")
    m = re.search(r'quests\.accept\(o\); _talk\(' + GD_STR + r'\)', ui)
    if not m:
        raise SystemExit("talk: the word a tale is taken with is not in world/wui.gd")
    givers = re.findall(r'"giver": "(\w+)"', (ROOT / "world/quests.gd").read_text(encoding="utf-8"))
    for c in talk_clips(_gd_unescape(m.group(1)), "quoted") or []:
        out += [(pid, c) for pid in dict.fromkeys(givers) if pid in people]
    return out


COMPASS = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]


def expand_dirs(text: str) -> list[str]:
    text = text.replace('\\"', '"')
    if "<dir:" not in text:
        return [text]
    out = [text]
    while any("<dir:" in t for t in out):
        nxt = []
        for t in out:
            a = t.find("<dir:")
            if a < 0:
                nxt.append(t)
                continue
            b = t.find(">", a)
            nxt += [t[:a] + c + t[b + 1:] for c in COMPASS]
        out = nxt
    return out


# ---------------------------------------------------------------------------------------------- build
# ---------------------------------------------------------------------------------------------- townsfolk
HAWKERS = {"trader", "baker"}
# When a crowd line may be said in passing chatter: the hour it is tagged with, or any time. A line tagged with
# anything else (a raid, the weather, a feast, the pilgrim's standing) waits for the bark system that knows it.
CHAT_WHEN = {"Dawn": "morning", "dawn": "morning", "morning": "morning", "Day": "day", "noon": "day",
             "afternoon": "day", "Dusk": "dusk", "dusk": "dusk", "Night": "night", "night": "night"}


# A crowd line under one of these Voices and barks headings waits for what the game can tell (WChatter.conds): the
# weather, the season, the land's danger where the town stands, a festival, what happened lately (WNews), and, said to
# the pilgrim's face, their standing, wounds, load and the bands they spared. Other headings (the Keeper, market days,
# the Blink, the reactions of section 13) wait for the bark system that knows them.
CROWD_COND = {"Rain": "rain", "Storm": "storm", "Ash storm": "ash", "Snow and Salt Frost": "snow", "Clear": "clear",
              "Gentle (danger 1)": "danger1", "Hard (danger 2 to 3)": "danger23", "Worst (danger 4 to 5)": "danger45",
              "The Thaw": "thaw", "High Ember": "ember", "Ashfall": "ashfall", "Salt Frost": "frostseason",
              "A festival": "festival",
              # What happened lately (section 6; WNews keeps it): news the whole town talks of
              "A beacon lit": "lit", "A beacon lost again": "lost", "A great one fell": "greatfell",
              "A raid held": "raidheld", "A raid lost, or a death in town": "raiddeath", "A caravan in": "cvin",
              "A caravan lost": "cvlost", "The seventh night coming": "seventh", "Heat": "heat", "Fog": "fog",
              # ...and what is said only to the pilgrim's face, when they stop to talk (WChatter.pick_line)
              "The pilgrim is wounded or fell lately (0.42)": "wounded", "The pilgrim carries a lot": "carries",
              "A band spared or broken on the road": "band",
              "Stranger": "stranger", "Known": "known", "Trusted": "trusted", "Kin": "kin"}


def read_calls() -> list[str]:
    s = (ROOT / "world/city.gd").read_text(encoding="utf-8")
    m = re.search(r"const CALLS := \[(.*?)\]", s, re.S)
    return re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1)) if m else []


def crowd_role(v) -> str:
    """'hesk.crowd.crossing_trader_woman' -> 'trader' (the word before the man/woman/boy/girl)."""
    parts = v["id"].rsplit(".", 1)[-1].split("_")
    if parts[-3:-1] == ["cast", "out"]:
        return "cast-out"
    return parts[-2] if len(parts) >= 2 else ""


def write_crowd(voices, out_lines):
    """assets/voice/crowd.json: each town's crowd voices, for the generated townsfolk (WChatter). Who they are
    (sex, age, child, role) so a figure gets a voice that fits, and the lines it can say in passing chatter."""
    by_voice = {}
    for l in out_lines:
        if l["voice"] in voices and voices[l["voice"]]["kind"] == "crowd":
            tags = [t for t in l["tags"] if t != "child"]
            if tags == ["hawk"]:
                when = "hawk"
            elif not tags:
                when = ""
            elif len(tags) == 1 and tags[0] in CHAT_WHEN:
                when = CHAT_WHEN[tags[0]]
            elif len(tags) == 1 and tags[0] in CROWD_COND:
                when = CROWD_COND[tags[0]]
            else:
                continue
            by_voice.setdefault(l["voice"], []).append([l["text"], when])
    towns = {}
    for v in sorted(voices.values(), key=lambda v: v["id"]):
        if v["kind"] != "crowd":
            continue
        m = re.match(r"\s*(\d+)-year-old (man|woman|boy|girl)", v["description"])
        age, who = (int(m.group(1)), m.group(2)) if m else (35, "")
        towns.setdefault(v["town"], []).append({
            "id": v["id"], "sex": "m" if who in ("man", "boy") else ("f" if who else ""), "age": age,
            "child": who in ("boy", "girl") or age < 15, "role": crowd_role(v), "lines": by_voice.get(v["id"], [])})
    path = ROOT / "assets/voice/crowd.json"
    path.write_text(json.dumps(towns, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
    n = sum(len(x["lines"]) for t in towns.values() for x in t)
    print(f"townsfolk: {sum(len(t) for t in towns.values())} crowd voices in {len(towns)} towns, {n} chatter lines")


# A roll line's tag, as the game reads it: an hour (as crowd.json), a weather, or how the pilgrim stands
ROLL_WEATHER = {"rain": "rain", "snow": "snow", "ash": "ash", "heat": "heat", "fog": "fog", "storm": "storm"}
ROLL_STANDING = {"stranger", "known", "trusted", "kin", "cast-out"}
ROLL_WHEN = {**CHAT_WHEN, "midday": "day", "evening": "dusk"}


def roll_when(tags):
    """What a roll line waits for: "" (any time), an hour, a weather or a standing; None for a line kept for a day,
    a feast or news (the game cannot tell those yet). A stage note ("to his mule", "coughs") is no condition."""
    when = ""
    for t in tags:
        h = re.match(r"^(\d{1,2}):\d\d$", t)
        if t in ROLL_WHEN or h:
            w = ROLL_WHEN.get(t) or ("morning" if 5 <= int(h.group(1)) < 11 else "day" if 11 <= int(h.group(1)) < 18
                                     else "dusk" if 18 <= int(h.group(1)) < 21 else "night")
        elif t.lower() in ROLL_WEATHER:
            w = ROLL_WEATHER[t.lower()]
        elif t in ROLL_STANDING:
            w = t
        elif t.startswith("to ") or t in ROLL_NOTES:
            continue
        else:
            return None
        if when and w != when:
            return None
        when = w
    return when


ROLL_NOTES = {"coughs", "sweeping", "laughs", "sighs", "quietly", "softly", "singing", "sings", "whispers", "stopped",
              "smiles", "shouts", "calls", "grins", "sharp", "tired", "flat", "dry"}


def roll_trade(title: str) -> str:
    """The title as the day book reads it for a trade: "Cook; keeps the inn" -> "cook; keeps the inn"."""
    return title.strip().lower().replace("’", "'")


def write_roll(voices, out_lines):
    """assets/voice/roll.json: each town's written residents who have no talk window (the day books' roll folk, and
    the far towns' people), for the game to put in their town with their own voice, name, trade and lines (WResidents).
    Built from the manifest's own rows, so every line is word for word the one recorded."""
    by_voice = {}
    for l in out_lines:
        v = voices.get(l["voice"])
        if not v or v["kind"] not in ("named", "roll") or "pid" in v:
            continue
        when = roll_when(l["tags"])
        if when is not None:
            by_voice.setdefault(l["voice"], []).append([l["text"], when])
    towns = {}
    for v in sorted(voices.values(), key=lambda v: v["id"]):
        if v["id"] not in by_voice:
            continue
        m = re.match(r"\s*(\d+)-year-old (man|woman|boy|girl)", v["description"])
        age, who = (int(m.group(1)), m.group(2)) if m else (35, "")
        title = v.get("title", "")
        child = who in ("boy", "girl") or age < 15 or bool(re.search(r"\bchild(ren)?\b", title.lower()))
        towns.setdefault(v["town"], []).append({
            "id": v["id"], "name": v["name"], "trade": roll_trade(title), "sex": "m" if who in ("man", "boy") else ("f" if who else ""),
            "age": age, "child": child, "lines": by_voice[v["id"]]})
    path = ROOT / "assets/voice/roll.json"
    path.write_text(json.dumps(towns, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
    n = sum(len(x["lines"]) for t in towns.values() for x in t)
    print(f"residents: {sum(len(t) for t in towns.values())} written residents in {len(towns)} towns, {n} lines")


def main() -> int:
    facts = read_facts()
    voices, lines = read_town_voices(facts)
    people = read_people()
    # Everyone with a talk window: their voice is the town voice of the same name, or a new one
    pid_voice = {}
    for pid, p in people.items():
        town = p["at"]
        vid = f"{town}.{slug(p['name'])}"
        if vid not in voices:
            # match "Marro" to "Captain Marro", "Hal" to "Old Hal"
            cands = [v for v in voices if v.startswith(town + ".") and
                     (set(slug(p["name"]).split("_")) <= set(v.split(".", 1)[1].split("_")))]
            if not cands:
                cands = [v for v in voices if v.split(".", 1)[1] == slug(p["name"]) and voices[v]["town"] == "isles"]
            vid = cands[0] if cands else vid
        if vid not in voices:
            row = find_facts(facts, town, p["name"])
            voices[vid] = {"id": vid, "town": town, "name": p["name"], "title": p["title"], "kind": "named",
                           "facts": row, "description": describe(row) if row else "", "says": [], "src": "places.gd"}
        voices[vid]["pid"] = pid
        pid_voice[pid] = vid
        for t in p["lines"]:
            for variant in expand_dirs(t):
                lines.append({"voice": vid, "text": variant, "tags": ["talk"], "src": f"places.gd:{pid}"})

    # The quest dialogue, said by the talk-window people
    nq = 0
    for pid, text, kind in read_quests():
        vid = pid_voice.get(pid)
        if not vid:
            print(f"! quest line for unknown person {pid}: {text[:50]}")
            continue
        for variant in expand_dirs(text):
            lines.append({"voice": vid, "text": variant, "tags": [kind], "src": f"quests.gd:{pid}"})
            nq += 1

    # The found, one voice for each way of being lost, and the isle folk's walk-on lines
    for sort, desc in LOST_VOICES.items():
        voices[f"lost.{sort}"] = {"id": f"lost.{sort}", "town": "road", "name": f"The lost ({sort})", "title": "",
                                  "kind": "lost", "facts": {}, "description": desc, "says": [], "src": "16:11"}
    for sort, text, st in read_lost(people):
        lines.append({"voice": f"lost.{sort}", "text": text, "tags": ["found"], "src": "lost_soul.gd", "stage": st})
    for pid, text in read_elder_word(people):
        if pid in pid_voice:
            lines.append({"voice": pid_voice[pid], "text": text, "tags": ["safety"], "src": "elder_word.gd"})
    nt = 0
    for pid, text in read_talk(people):
        if pid in pid_voice:
            lines.append({"voice": pid_voice[pid], "text": text, "tags": ["talk"], "src": "talk"})
            nt += 1
    for pid, text in read_walk_ons():
        if pid in pid_voice:
            lines.append({"voice": pid_voice[pid], "text": text, "tags": ["walk-on"], "src": "isle_folk.gd"})

    wv, wl = read_wounded()
    voices.update(wv)
    lines += wl
    lines += read_spared(voices)

    for vid, desc in ROAD_VOICES.items():
        if vid in voices and not voices[vid]["description"]:
            voices[vid]["description"] = desc

    most = {f"{t}.{slug(n)}" for t, ns in MOST_MET.items() for n in ns}
    for v in voices.values():
        v["stage"] = 1 if (v["id"] in most or "pid" in v or v["kind"] == "lost") else 2

    # Shared lines go to every crowd voice that says them: "Says: camp, role digger, any"
    barks = read_barks()
    hurt = [l for l in barks if l["chapter"] == WOUND_CHAPTER]
    barks = [l for l in barks if l["chapter"] != WOUND_CHAPTER]
    shared = [l for l in lines if "pool" in l]
    lines = [l for l in lines if "voice" in l]
    # The wounded: each person's own lines, and the shared ones dealt out town by town (children are never hurt)
    lines += read_own_wounds(voices)
    grown: dict[str, list[str]] = {}
    for v in voices.values():
        if v["kind"] == "crowd" and crowd_role(v) != "child" and \
                not re.match(r"\s*\d+-year-old (boy|girl)", v["description"]):
            grown.setdefault(v["town"], []).append(v["id"])
    for vids in grown.values():
        lines += wound_share(vids, hurt)
    for v in voices.values():
        if v["kind"] != "crowd":
            continue
        items = [i.strip().lower() for i in ",".join(v["says"]).split(",") if i.strip()]
        roles = {i[5:].strip() for i in items if i.startswith("role ")}
        pools = [i for i in items if not i.startswith("role ") and i != "any"]
        for l in shared:
            if l["pool"] == f"town:{v['town']}" and pools:
                lines.append({**{k: l[k] for k in ("text", "tags", "src")}, "voice": v["id"]})
        for l in barks:
            g = l["group"].lower()
            tag = l["tags"][0].lower() if l["tags"] else ""
            if l["chapter"] == TOWN_CHAPTER:
                if TOWNS.get(key(l["group"])) == v["town"] and pools:
                    lines.append({**{k: l[k] for k in ("text", "tags", "src")}, "voice": v["id"]})
                continue
            if (roles and (tag in roles or any(re.search(rf"\b{re.escape(r)}", g) for r in roles))) or \
                    ("any" in items and not l["tags"] and l["chapter"] in ANY_CHAPTERS):
                lines.append({**{k: l[k] for k in ("text", "tags", "src")}, "voice": v["id"],
                              "tags": l["tags"] + ([l["group"]] if l["group"] else [])})

    # The Crossing's market hawkers (world/city.gd CALLS) cry their wares in a trader's or a baker's voice
    for v in voices.values():
        if v["kind"] == "crowd" and v["town"] == "hesk" and crowd_role(v) in HAWKERS:
            for t in read_calls():
                lines.append({"voice": v["id"], "text": t, "tags": ["hawk"], "src": "city.gd:CALLS"})

    # One entry per (voice, text); a line said by the same voice in two places is rendered once
    seen, out_lines = set(), []
    for l in lines:
        v = voices[l["voice"]]
        cid = clip_id(v["id"], l["text"])
        if cid in seen:
            continue
        seen.add(cid)
        after = "after" in l["tags"]
        style = ", ".join(dict.fromkeys(STYLE[t] for t in l["tags"] if t in STYLE and not (after and t in CALM_AFTER)))
        out_lines.append({"id": cid, "voice": v["id"], "text": l["text"], "style": style, "tags": l["tags"],
                          "stage": max(v["stage"], l.get("stage", v["stage"])), "src": l["src"]})

    # Stage 1 renders the people met most first, then the other talk-window people
    order = {f"{t}.{slug(n)}": i for i, (t, n) in enumerate((t, n) for t, ns in MOST_MET.items() for n in ns)}
    out_lines.sort(key=lambda l: (l["stage"], order.get(l["voice"], 999), l["voice"]))
    for v in voices.values():
        v.pop("facts", None)
        v["ready"] = bool(v["description"])
        v["lines"] = sum(1 for l in out_lines if l["voice"] == v["id"])
    vlist = sorted((v for v in voices.values() if v["lines"]), key=lambda v: (v["stage"], order.get(v["id"], 999), v["id"]))
    manifest = {
        "format": 1,
        "about": "Made by tools/voices/export_lines.py. Do not edit by hand: change the bible or the game and run it again.",
        "clip_id": "md5 of '<voice id>\\n<text>' (UTF-8), first 16 hex characters",
        "stages": {"1": "The people the player hears most, and everyone with a talk window",
                   "2": "Every other named person, the roll folk and the crowd voices"},
        "voice_of_person": pid_voice,
        "voices": vlist,
        "lines": out_lines,
    }
    # One voice or line per row: readable in a diff, without the weight of full indenting
    body = json.dumps({k: v for k, v in manifest.items() if k not in ("voices", "lines")}, ensure_ascii=False, indent=1)
    rows = lambda xs: ",\n".join("  " + json.dumps(x, ensure_ascii=False) for x in xs)
    OUT.write_text(body[:-2] + ',\n "voices": [\n' + rows(vlist) + '\n ],\n "lines": [\n' + rows(out_lines) + "\n ]\n}\n",
                   encoding="utf-8")

    def count(stage):
        vs = [v for v in vlist if v["stage"] == stage]
        return len(vs), sum(v["ready"] for v in vs), sum(1 for l in out_lines if l["stage"] == stage)
    for st in (1, 2):
        nv, nr, nl = count(st)
        print(f"stage {st}: {nv} voices ({nr} with voice facts, {nv - nr} waiting for them), {nl} lines")
    missing = [v["id"] for v in vlist if not v["ready"]]
    if missing:
        print("waiting for voice facts:", ", ".join(missing[:40]) + (" …" if len(missing) > 40 else ""))
    # The game's own copy of who has which voice (WVoices.of_person)
    people_json = ROOT / "assets/voice/people.json"
    people_json.parent.mkdir(parents=True, exist_ok=True)
    people_json.write_text(json.dumps(pid_voice, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
    write_crowd(voices, out_lines)
    write_roll(voices, out_lines)
    write_wounded(voices, out_lines)
    print(f"quest dialogue: {nq} lines (with every compass word for a direction)")
    print(f"the talk window's other answers: {nt} lines, before the ones said twice are put together")
    print(f"wrote {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
