#!/usr/bin/env python3
"""The road bot: plays Brelm's beacon road in simulated hours and measures it against the gameplay bible.

It plays on the real world: the places, the beacon road's steps and the land/sea map come from the game
(debug_worlddump, see tools/roadbot.sh). What a fellowship does is simulated, with a clock: travel at a
real pace for each way of going (on foot, on the cat, by boat), the beacon road's steps in order, the keys
the fouled bowls want, and the side things a normal fellowship stops for on the way. Every cost is a named
constant below, so a change to the game or to how we think people play is one line.

It reports what the bible's playtest table asks: hours to each beacon (against the 100-hour arc), the
longest stretch with no new goal, and milestones per evening. Three paces: "rush" (the road only),
"normal" (a fellowship at normal pace: the bible's target) and "full" (everything, the keeping).

Usage: python3 tools/roadbot.py world.json [--pace normal] [--json out.json]
"""
import argparse
import json
import math
import random

# ------------------------------------------------------------------ how a fellowship goes (minutes, metres)
FOOT = 3.6          # m/s on foot over a whole leg: running between walks, looking, the odd fight (run is 5.8)
CAT_MULT = 1.8      # the cat, from the game (times walking pace, 3.4): with stops, a little under that
CAT_EFF = 0.75
BOAT = 12.0 * 0.6   # a sloop under sail (12 m/s), tacking and stopping
DETOUR = 1.25       # a path on land is longer than a straight line
TALK = 2.0          # a talk step: walking up, reading, answering
VIGIL = 90 / 60 + 3  # the vigil (90 s, from the game) and the fight about it
VIGIL_FRONT = 240 / 60 + 4
OIL_BATCH = 22.0    # one beacon oil: lamp oil, 10 salt, 4 ash-bloom gathered near a town, rendered at a bench
BOAT_BUILD = 35.0   # the first sloop: timber, cloth, the shipwright's bench
GREAT_FIGHT = 18.0  # a great one, for a ready fellowship
FAR_GREAT_FIGHT = 28.0
KRAKEN_FIGHT = 25.0
FLEET_SEARCH = 30.0  # light the lane, search Quietglass for the log
SHRINE = 6.0         # light a shrine-bowl, take its coal
DEEP_RENDER = 8.0
LIP_VIGIL = 150 / 60 + 15  # the ninth vigil: the thing below comes up
DAY = 40.0           # a whole day and night (DAY_SECONDS)
NIGHT = 15.0         # of which dark
SEVENTH = 18.0       # a seventh night's raid, held at a base
SIGHT = 280.0        # a town, beacon, column or lair is seen this far off: a new goal on the horizon
SIGHT_SMALL = 90.0   # a ruin or wayside

# What a normal fellowship stops for on the way (pace "normal"): [detour reach m, minutes, chance]
SIDE = {
    "town":    [450.0, 14.0, 1.0],   # first visit: talk, trade, a bed, an errand offered
    "errand":  [0.0, 22.0, 0.6],     # takes a town's errand on a first visit, and does it
    "ruin":    [120.0, 4.0, 0.7],    # a ruin with a story
    "delve":   [350.0, 18.0, 0.8],   # a delve: down, its keepers, its chest
    "lair":    [500.0, GREAT_FIGHT, 0.5],  # a great one near the way
    "wayside": [60.0, 1.5, 0.6],
    "event":   [0.0, 5.0, 0.5],      # a roaming event in reach, joined
}
EVENT_EVERY = 7.0    # a roaming event starts near the fellowship (300 to 540 s, from the game)
SESSION = 150.0
DIG_IN = 0.6         # of nights a normal fellowship digs in (holds a camp, waits for dawn) rather than pressing on
NIGHT_HOLD = 12.0    # a night dug in: a camp made, the dark held, a little making by the fire
UPKEEP = 18.0        # each evening: waking at the base, sorting loot, making and mending (bible: gather, plan, payoff)
ISLE_VISIT = 30.0    # one of the Grey Sea's four isles: landing, its traces, its lost book
FAR_PLACE = 0.5      # of a far land's own places a normal fellowship takes in while there for a key
HOME_LANDS = ("ash", "salt", "dunes", "forest", "basalt", "marsh")
# The far lands' own tales (world/quests.gd STORIES, 0.33): [title, teller, kind of place, who it is brought to,
# minutes there (a delve's keepers, a nest)], the second told once the first is done
FAR_TALES = {
    "frost": [["The Law-Staff", "sigrun", "raventree", "sigrun", 4.0], ["The Oath-Ring", "eydis", "barrow", "sigrun", 15.0]],
    "quiet": [["Stored Light", "wenna", "archive", "wenna", 15.0], ["The Teacher's Loupe", "teodor", "sleepers", "teodor", 8.0]],
    "domes": [["Dren's Pay Roll", "brann", "bunker", "brann", 15.0], ["The Gun-Layer's Book", "mira", "trench", "mira", 4.0]],
    "sun": [["Twelve Bells", "asha", "bonearch", "asha", 4.0], ["The Singing Cistern", "tobiah", "cistern", "marah", 15.0]],
    "steppe": [["Kestrel's Father", "kestrel", "lonetree", "kestrel", 4.0], ["The Stolen Bell", "doran", "kurgan", "doran", 15.0]],
}
LAND_STEPS = [(0.25, "a quarter known"), (0.5, "half known"), (0.75, "three quarters known")]   # (world/wasteland.gd)
# The home towns' tales whose places are in the waste (world/quests.gd STORIES): [title, town, place, minutes there]
HOME_TALES = [["The Gully Wagon", "cinderwick", "tobin_wagon", 5.0], ["The Salt-Pan Caravans", "cinderwick", "salt_caravans", 10.0],
              ["Piet's Jar", "kiln", "piet_camp", 10.0], ["The Inward Seal", "mourners", "sealed_vault", 15.0],
              ["The Archive Tower", "hesk", "order_tower", 5.0]]
TALE_TAKEN = 0.8     # of a far land's tales a normal fellowship takes up while there
FAR_DELVES = {"frost": "barrow", "quiet": "archive", "domes": "bunker", "steppe": "kurgan", "sun": "cistern"}      # an evening: two and a half hours

# Danger and gear (world/wasteland.gd tier_at; world/warms.gd). A spot's danger: 1 within GENTLE of the start,
# else 1 per RING metres out, +1 in the hard lands, 1 to 4 (the Far Shores 5). A fellowship meets danger N in
# plate of tier N: bone mail (1), scrap plate (2: red iron from the dunes), salt-crust plate (3: salt crystal
# from the flats), obsidian plate (4: obsidian from the heights). The stuff for four sets is gathered in its
# land and made at a bench: minutes below are an estimate (roughly 12/24/32 of the stuff at about one in three
# nodes, with the rest of each recipe). A land's hardship wants its ward first (minutes to gather and make it).
GENTLE = 500.0
RING = 600.0
HARD_LANDS = ("salt", "marsh", "basalt")
GEAR = {2: ("dunes", 30.0), 3: ("salt", 45.0), 4: ("basalt", 60.0)}
WARD = {"dunes": 8.0, "forest": 8.0, "salt": 12.0, "marsh": 12.0, "basalt": 15.0, "frost": 10.0, "sun": 10.0, "steppe": 10.0}
FAR_TIER5 = ("frost", "sun", "steppe")

# The bible's 100-hour arc: [hours by which, what]
ARC = [(1, "beacon 1"), (12, "beacons 2 and 3"), (30, "beacons 4 and 5, the sea opens"),
       (55, "beacons 6 and 7"), (85, "beacon 8"), (100, "the ninth, an ending")]
ARC_BEACON = {1: 1, 2: 12, 3: 12, 4: 30, 5: 30, 6: 55, 7: 55, 8: 85, 9: 100}


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


class World:
    def __init__(self, d):
        self.d = d
        g = d["grid"]
        self.cell, self.ext, self.rows = g["cell"], g["ext"], g["rows"]
        self.half = 2048.0
        self.isles = d["isles"]

    def on_land(self, p):
        x, z = p
        if abs(x) < self.half - 30 and abs(z) < self.half - 30:
            xi = int((x + self.ext) / self.cell)
            zi = int((z + self.ext) / self.cell)
            if 0 <= zi < len(self.rows) and 0 <= xi < len(self.rows[zi]):
                return self.rows[zi][xi] != "~"
            return False
        return self.isle_at(p) != ""

    def isle_at(self, p):
        for il in self.isles:
            if dist(p, il["c"]) < il["r"] * 1.05:
                return il["key"]
        return ""

    def land_of(self, p):
        il = self.isle_at(p)
        if il:
            return il
        if abs(p[0]) < self.half and abs(p[1]) < self.half:
            return "waste"
        return "sea"


class Bot:
    def __init__(self, w, pace, seed=1):
        self.w, self.d, self.pace = w, w.d, pace
        self.rng = random.Random(seed)
        self.t = 0.0
        self.pos = list(self.d["start"])
        self.cat = False
        self.boat = False
        self.sea_open = False
        self.lit = []
        self.items = {}
        self.log = []          # [t, kind, text, milestone]
        self.seen = set()
        self.done = set()
        self.towns_visited = set()
        self.great = set()
        self.gear = 1            # the danger the fellowship's plate is made for
        self.wards = set()
        self.gear_min = 0.0
        self.lands = set()
        self.next_event = EVENT_EVERY
        self.days_seen = 0
        self.sessions_seen = 0
        self.travel_min = 0.0
        self.ruin_by = {r["id"]: r for r in self.d["ruins"]}
        self.found = set()
        self.trophies = []       # home great ones' trophies in the pack (lands)
        self.tokens = set()      # lands whose trophy a warded bowl has had
        self.dry = 0.0           # minutes on the way since anything new was seen or begun
        self.driest = [0.0, 0.0, ""]
        self.dry_runs = []
        self.dry_where = ""
        self.far_done = set()
        self.surveyed = set()
        self.side_min = 0.0

    # -------------------------------------------------------------- the record
    def note(self, kind, text, milestone=False, goal=True):
        if goal or kind in ("sight", "ruin"):
            if self.dry > 10.0:
                self.dry_runs.append([round(self.dry, 1), round(self.t / 60, 1), self.dry_where])
            self.dry = 0.0   # something new: the road is not empty here
        self.log.append({"t": round(self.t, 1), "kind": kind, "text": text, "milestone": milestone, "goal": goal})

    def spend(self, mins, side=False):
        before = self.t
        self.t += mins
        if side:
            self.side_min += mins
        # Days pass: each seventh night is a raid held at a base; on other nights a fellowship often digs in
        while int(self.t // DAY) > self.days_seen:
            self.days_seen += 1
            if self.days_seen % 7 == 0:
                self.t += SEVENTH
                self.note("night", "The seventh night (day %d) held" % self.days_seen, milestone=self.days_seen == 7)
            elif self.pace != "rush" and self.rng.random() < DIG_IN:
                self.t += NIGHT_HOLD
                self.note("night", "Dug in for the night", goal=False)
        # Each evening begins at the base: sorting, making, mending
        while self.pace != "rush" and int(self.t // SESSION) > self.sessions_seen:
            self.sessions_seen += 1
            self.t += UPKEEP
        return before

    # -------------------------------------------------------------- places
    def pois(self):
        d = self.d
        out = []
        for s in d["settlements"]:
            out.append(("town", s["k"], s["name"], s["pos"]))
        for b in d["beacons"]:
            out.append(("beacon", "b%d" % b["i"], b["name"], b["pos"]))
        for r in d["ruins"]:
            delve = r["far"] != "" and FAR_DELVES.get(r["far"]) == r["kind"]
            out.append(("delve" if delve else "ruin", r["id"], r["kind"], r["pos"]))
        for l in d["lairs"]:
            out.append(("lair", l["id"], l["name"], l["pos"]))
        for i, p in enumerate(d["waysides"]):
            out.append(("wayside", "w%d" % i, "a wayside", p))
        for s in d["shrines"]:
            out.append(("shrine", s["coal"], s["name"], s["pos"]))
        return out

    def speed(self, a, b):
        sea = not self.w.on_land(b) or not self.w.on_land(a)
        if sea:
            return BOAT * 60, True
        if self.cat:
            return 3.4 * CAT_MULT * CAT_EFF * 60, False
        return FOOT * 60, False

    def go(self, to, why=""):
        """Travel to a spot, by land and sea, noticing and stopping for things on the way."""
        if not hasattr(self, "_pois"):
            self._pois = self.pois()
        total = dist(self.pos, to)
        if total < 1:
            return
        steps = max(1, int(total / 25.0))
        a = list(self.pos)
        for k in range(1, steps + 1):
            p = [a[0] + (to[0] - a[0]) * k / steps, a[1] + (to[1] - a[1]) * k / steps]
            seg = dist(self.pos, p)
            spd, sea = self.speed(self.pos, p)
            if sea and not self.boat:
                if not self.sea_open:
                    # No boat yet: a raft would do near shore, but the road does not ask it before the sea opens
                    pass
                self.get_boat()
                spd, sea = self.speed(self.pos, p)
            mins = seg * (1.0 if sea else DETOUR) / spd
            self.spend(mins)
            self.travel_min += mins
            if self.dry == 0.0:
                self.dry_where = "%s -> %s%s" % (self.w.land_of(a), why, " (at sea)" if sea else "")
            self.dry += mins
            if self.dry > self.driest[0]:
                self.driest = [self.dry, self.t, "%s -> %s%s" % (self.w.land_of(a), why, " (at sea)" if sea else "")]
            self.pos = p
            ln = self.w.land_of(p)
            if ln not in self.lands and ln not in ("sea",):
                self.lands.add(ln)
                self.note("land", "First steps in %s" % ln, milestone=ln != "waste")
            self.look(p)
            self.maybe_event(mins)

    def look(self, p):
        for kind, pid, name, at in self._pois:
            if pid in self.seen:
                continue
            reach = SIGHT if kind in ("town", "beacon", "lair", "shrine") else SIGHT_SMALL
            dd = dist(p, at)
            if dd < reach:
                self.seen.add(pid)
                self.note("sight", "Sighted %s (%s)" % (name, kind))
            if self.pace == "rush" or pid in self.done:
                continue
            side = SIDE.get(kind)
            # Before the first fire the road leads by the hand: only what lies right on the way
            reach = side[0] if side and self.lit else 100.0
            if side and dd < reach and pid not in self.done:
                self.done.add(pid)
                if self.rng.random() < side[2]:
                    self.side(kind, pid, name, at)

    def side(self, kind, pid, name, at):
        back = list(self.pos)
        detour = dist(back, at) * 2 * DETOUR / self.speed(back, at)[0]
        self.spend(detour, side=True)
        if kind == "town":
            self.visit_town(pid, name)
        elif kind == "lair":
            self.fight_great(pid, name)
        else:
            self.take_in(kind, pid, name)

    def take_in(self, kind, pid, name):
        """A delve or a ruin, there: its time, and what it adds up to (a delve's find; a far land's survey)."""
        self.spend(SIDE[kind][1], side=True)
        if kind == "delve":
            self.note("delve", "Cleared the delve at %s, and its find" % name, milestone=True)
        else:
            self.note("ruin", "A ruin's story: %s" % name, goal=False)
        r = self.ruin_by.get(pid)
        if r and not r["far"] and r.get("land") in HOME_LANDS and not r["id"].startswith(("isle_", "wreck_")):
            self.found.add(pid)
            self.land_steps(r["land"], home=True)
        if not r or not r["far"]:
            return
        self.found.add(pid)
        land, kind2 = r["far"], r["kind"]
        self.land_steps(land)
        same = [x for x in self.d["ruins"] if x["far"] == land and x["kind"] == kind2]
        if all(x["id"] in self.found for x in same) and (land, kind2) not in self.surveyed:
            self.surveyed.add((land, kind2))
            self.note("survey", "Surveyed every %s of %s" % (kind2, land), milestone=True)
            if all(x["id"] in self.found for x in self.d["ruins"] if x["far"] == land) and land not in self.surveyed:
                self.surveyed.add(land)
                self.note("survey", "Surveyed all of %s" % land, milestone=True)

    def land_steps(self, land, home=False):
        """A land's places add up in steps (a quarter, half, three quarters found), each with its reward."""
        if home:
            mine = [x for x in self.d["ruins"] if not x["far"] and not x["id"].startswith(("isle_", "wreck_")) and x.get("land") == land]
        else:
            mine = [x for x in self.d["ruins"] if x["far"] == land]
        if len(mine) < 4:
            return
        n = sum(1 for x in mine if x["id"] in self.found)
        for i, (f, words) in enumerate(LAND_STEPS):
            if (land, i, home) not in self.surveyed and n >= math.ceil(f * len(mine)):
                self.surveyed.add((land, i, home))
                self.note("survey", "%s: %s" % (land, words), milestone=True)

    def visit_town(self, k, name):
        if k in self.towns_visited:
            return
        self.towns_visited.add(k)
        self.done.add(k)
        self.spend(SIDE["town"][1], side=True)
        self.note("town", "First came to %s" % name, milestone=True)
        if self.pace != "rush" and self.rng.random() < SIDE["errand"][2]:
            self.spend(SIDE["errand"][1], side=True)
            self.note("errand", "Did an errand for %s" % name, milestone=False)
        if self.pace != "rush":
            here = list(self.pos)
            for title, town, rid, there in HOME_TALES:
                r = self.ruin_by.get(rid)
                if town != k or not r or self.rng.random() > TALE_TAKEN:
                    continue
                self.go(r["pos"], title)
                self.spend(there, side=True)
                self.done.add(rid)
                self.go(here, name)
                self.spend(TALK)
                self.note("tale", "Saw a tale through: %s" % title, milestone=True)

    def fight_great(self, pid, name, must=False):
        if pid in self.great:
            return
        at = self.d_lair(pid)["pos"]
        if not must and min(self.tier_of(at), 4) > self.gear:
            self.done.discard(pid)
            return   # a lair met on the way, in country too hard for the fellowship's plate: left for later
        self.ready_for(at, name)
        self.go(at, name)
        far = self.w.land_of(self.d_lair(pid)["pos"]) != "waste"
        self.spend(FAR_GREAT_FIGHT if far else GREAT_FIGHT, side=True)
        self.great.add(pid)
        self.done.add(pid)
        self.note("great", "Brought down %s" % name, milestone=True)
        land = self.d_lair(pid).get("land", "")
        if land in HOME_LANDS:
            self.trophies.append(land)

    def d_lair(self, pid):
        for l in self.d["lairs"]:
            if l["id"] == pid:
                return l
        return {}

    def maybe_event(self, mins):
        """Roaming events start near the fellowship while it is out on the land (not while it is busy)."""
        if self.pace == "rush" or not self.lit:
            return
        self.next_event -= mins
        while self.next_event <= 0:
            self.next_event += EVENT_EVERY * self.rng.uniform(0.75, 1.3)
            if self.rng.random() < SIDE["event"][2]:
                self.spend(SIDE["event"][1], side=True)
                self.note("event", "A roaming event, met", goal=True)

    def get_boat(self):
        if self.boat:
            return
        self.spend(BOAT_BUILD)
        self.boat = True
        self.note("boat", "Built a boat", milestone=True)

    # -------------------------------------------------------------- the beacon road
    def oil(self):
        if self.items.get("beacon_oil", 0) > 0:
            return
        self.spend(OIL_BATCH)
        self.items["beacon_oil"] = 1
        self.note("make", "Rendered beacon oil", goal=True)

    def nearest_dark(self):
        best, bd = -1, 1e18
        for b in self.d["beacons"]:
            i = b["i"]
            if i in self.lit or (i == 8 and len(self.lit) < 8):
                continue
            dd = dist(self.pos, b["pos"])
            if dd < bd:
                best, bd = i, dd
        return best

    def key_for(self, nth):
        """The key the nth fire wants: 3 and 5 a home great one's trophy (warded), 6 deep oil, 7 the fleet log,
        8 a heart, 9 the coals."""
        return {3: "token", 5: "token", 6: "deep_oil", 7: "fleet_log", 8: "heart", 9: "coals"}.get(nth, "")

    def fetch_key(self, key):
        d = self.d
        if key == "token":
            have = [t for t in self.trophies if t not in self.tokens]
            if not have:
                home = [l for l in d["lairs"] if l["land"] in HOME_LANDS and l["land"] not in self.tokens]
                l = min(home, key=lambda l: dist(self.pos, l["pos"]))
                self.go(l["pos"], l["name"])
                if l["id"] in self.great:
                    self.spend(GREAT_FIGHT, side=True)   # (beaten before, its trophy spent: again, once it returns)
                    self.trophies.append(l["land"])
                else:
                    self.fight_great(l["id"], l["name"], must=True)
                have = [l["land"]]
            self.tokens.add(have[0])
            self.trophies.remove(have[0])
            self.note("key", "A great one's trophy for the warded bowl", goal=True)
        elif key == "deep_oil":
            self.go(d["kraken"], "the Kraken-Bell")
            self.spend(KRAKEN_FIGHT)
            self.note("great", "Brought down the Bell-Wound", milestone=True)
            self.spend(DEEP_RENDER)
            self.note("make", "Rendered Deep Oil", goal=True)
        elif key == "fleet_log":
            q = [il for il in d["isles"] if il["key"] == "quiet"][0]
            self.go(q["c"], "Quietglass")
            self.spend(FLEET_SEARCH)
            self.note("key", "Found the Fleet Log", milestone=True)
            self.far_land("quiet")
        elif key == "heart":
            far = [l for l in d["lairs"] if l["land"] in ("quiet", "domes", "frost", "sun", "steppe")]
            l = min(far, key=lambda l: dist(self.pos, l["pos"]))
            self.go(l["pos"], l["name"])
            self.fight_great(l["id"], l["name"], must=True)
            self.note("key", "Took a far great one's heart", milestone=True)
            self.far_land(l["land"])
        elif key == "coals":
            for s in sorted(d["shrines"], key=lambda s: dist(self.pos, s["pos"])):
                self.go(s["pos"], s["name"])
                self.spend(SHRINE)
                self.note("key", "A coal from the shrine-bowl of %s" % s["name"], milestone=True)
                self.far_land(s["land"])

    def land_near(self, p):
        """The land a spot is in: the far land's key on a far shore, else the land of the nearest waste ruin."""
        il = self.w.isle_at(p)
        if il:
            return il
        if not hasattr(self, "_home_r"):
            self._home_r = [r for r in self.d["ruins"] if not r["far"] and r.get("land") in HOME_LANDS]
        return min(self._home_r, key=lambda r: dist(p, r["pos"]))["land"] if self._home_r else "ash"

    def tier_of(self, p):
        ln = self.land_near(p)
        if ln in FAR_TIER5:
            return 5
        d = dist(p, self.d["start"])
        if d < GENTLE:
            return 1
        return max(1, min(4, 1 + int(d / RING) + (1 if ln in HARD_LANDS else 0)))

    def ready_for(self, p, why):
        """Before a fight in harder country: plate for its danger (gathered in its land, made at a bench), and
        the land's ward. Returns to where it was going after."""
        t = min(self.tier_of(p), 4)
        ln = self.land_near(p)
        back = list(self.pos)
        moved = False
        while self.gear < t:
            g = self.gear + 1
            land, mins = GEAR[g]
            if land not in self.wards and land in WARD:
                self.spend(WARD[land])
                self.gear_min += WARD[land]
                self.wards.add(land)
            near = min([r for r in self.d["ruins"] if not r["far"] and r.get("land") == land] or [{"pos": self.pos}],
                       key=lambda r: dist(self.pos, r["pos"]))
            self.go(near["pos"], "gear: %s" % land)
            moved = True
            self.spend(mins)
            self.gear_min += mins
            self.gear = g
            self.note("make", "Plate for danger %d (before %s)" % (g, why), goal=True)
        if ln in WARD and ln not in self.wards:
            self.spend(WARD[ln])
            self.gear_min += WARD[ln]
            self.wards.add(ln)
            self.note("make", "A ward for %s" % ln, goal=True)
        if moved:
            self.go(back, why)

    def kindle(self, i):
        b = self.d["beacons"][i]
        nth = len(self.lit) + 1
        key = self.key_for(nth)
        if key:
            self.fetch_key(key)
        self.oil()
        self.ready_for(b["pos"], b["name"])
        self.go(b["pos"], b["name"])
        self.spend(LIP_VIGIL if i == 8 else (VIGIL_FRONT if nth >= 5 else VIGIL))
        self.items["beacon_oil"] = 0
        self.lit.append(i)
        self.note("beacon", "Beacon %d lit: %s" % (nth, b["name"]), milestone=True)
        if nth == 1:
            self.cat = True
            self.note("cat", "The cat saddle", milestone=True)
        if nth == 5:
            self.sea_open = True
            self.note("sea", "The sea opens", milestone=True)
            if self.pace != "rush":
                self.grey_sea()

    def grey_sea(self):
        """The bible's 30 to 55: boats and the four isles, each with its traces and a lost book."""
        left = [il for il in self.d["isles"] if il["r"] < 400]
        while left:
            left.sort(key=lambda il: dist(self.pos, il["c"]))
            il = left.pop(0)
            self.go(il["c"], il["key"])
            self.spend(ISLE_VISIT, side=True)
            self.note("isle", "Landed on %s and found its lost book" % il["key"], milestone=True)

    def far_land(self, key):
        """While in a far land for a key, a normal fellowship takes in some of its own places and its towns."""
        if self.pace == "rush" or key in self.far_done:
            return
        self.far_done.add(key)
        here = [p for p in self.pois() if p[1] not in self.done and self.w.isle_at(p[3]) == key and p[0] in ("town", "delve", "ruin", "lair")]
        here.sort(key=lambda p: dist(self.pos, p[3]))
        for kind, pid, name, at in here:
            if kind != "town" and self.rng.random() > FAR_PLACE:
                continue
            self.go(at, name)
            self.done.add(pid)
            if kind == "town":
                self.visit_town(pid, name)
            elif kind == "lair":
                self.fight_great(pid, name)
            else:
                self.take_in(kind, pid, name)
        self.far_tales(key)

    def far_tales(self, key):
        """A far land's two tales: its teller, the place (the nearest of its kind to them), back to whom it is for."""
        used = set()
        for title, who, kind, to, there in FAR_TALES.get(key, []):
            if self.rng.random() > TALE_TAKEN:
                return
            home = self.person(who)
            mine = [r for r in self.d["ruins"] if r["far"] == key and r["id"] not in used]
            if not mine:
                return
            pick = [r for r in mine if r["kind"] == kind] or mine
            r = min(pick, key=lambda r: dist(home, r["pos"]))
            used.add(r["id"])
            self.go(home, who)
            self.spend(TALK)
            self.go(r["pos"], title)
            self.spend(there if r["id"] not in self.done else 3.0, side=True)
            self.done.add(r["id"])
            self.found.add(r["id"])
            self.land_steps(key)
            self.go(self.person(to), to)
            self.spend(TALK)
            self.note("tale", "Saw a tale through: %s" % title, milestone=True)

    def person(self, who):
        p = self.d["people"].get(who)
        if p:
            return p
        return self.pos

    def play_road(self):
        for st in self.d["main"]:
            t = st["t"]
            if t == "reach":
                self.go(st["pos"], st["at"])
                for s in self.d["settlements"]:
                    if s["k"] == st["at"]:
                        self.visit_town(s["k"], s["name"])
            elif t == "talk":
                self.go(self.person(st["who"]), st["who"])
                self.spend(TALK)
                for g in st.get("give", []):
                    self.items[g[0]] = self.items.get(g[0], 0) + int(g[1])
                self.note("talk", "Spoke with %s" % st["who"], goal=True)
            elif t == "kindle":
                self.kindle(int(st["beacon"]))
            elif t == "count":
                while len(self.lit) < int(st["n"]):
                    self.kindle(self.nearest_dark())
        self.note("end", "An ending", milestone=True)

    def play_keeping(self):
        """After the ending (pace "full"): everything not yet done, nearest first."""
        left = [p for p in self.pois() if p[1] not in self.done and p[0] in ("town", "delve", "lair", "ruin")]
        while left:
            left.sort(key=lambda p: dist(self.pos, p[3]))
            kind, pid, name, at = left.pop(0)
            if pid in self.done:
                continue
            self.go(at, name)
            self.done.add(pid)
            if kind == "town":
                self.visit_town(pid, name)
            elif kind == "lair":
                self.fight_great(pid, name, must=True)
            else:
                self.take_in(kind, pid, name)


# ------------------------------------------------------------------ the measures
def measure(bot):
    log = bot.log
    beacons = [e for e in log if e["kind"] == "beacon"]
    goals = [0.0] + [e["t"] for e in log if e["goal"]] + [bot.t]
    gaps = [(goals[i + 1] - goals[i], goals[i]) for i in range(len(goals) - 1)]
    longest = max(gaps)
    ms = [e for e in log if e["milestone"]]
    sessions = []
    n = int(math.ceil(bot.t / SESSION))
    for s in range(n):
        a, b = s * SESSION, (s + 1) * SESSION
        sessions.append(sum(1 for e in ms if a <= e["t"] < b))
    return {
        "hours": round(bot.t / 60, 1),
        "travel_hours": round(bot.travel_min / 60, 1),
        "side_hours": round(bot.side_min / 60, 1),
        "gear_hours": round(bot.gear_min / 60, 1),
        "beacons": [[i + 1, round(e["t"] / 60, 1), ARC_BEACON[i + 1], e["text"]] for i, e in enumerate(beacons)],
        "longest_no_goal_min": round(bot.driest[0], 1),
        "longest_at_hour": round(bot.driest[1] / 60, 1),
        "longest_where": bot.driest[2],
        "gaps_over_10": len(bot.dry_runs),
        "dry_runs": sorted(bot.dry_runs, reverse=True)[:12],
        "milestones": len(ms),
        "evenings": len(sessions),
        "milestones_per_evening_min": min(sessions) if sessions else 0,
        "evenings_under_3": sum(1 for x in sessions if x < 3),
        "first_great_h": next((round(e["t"] / 60, 1) for e in log if e["kind"] == "great"), None),
        "towns": len(bot.towns_visited),
        "greats": len(bot.great),
        "delves": sum(1 for e in log if e["kind"] == "delve"),
        "lands": sorted(bot.lands),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("world")
    ap.add_argument("--pace", default="all")
    ap.add_argument("--json")
    ap.add_argument("--log")
    ap.add_argument("--seeds", type=int, default=5)
    a = ap.parse_args()
    d = json.load(open(a.world))
    w = World(d)
    out = {}
    for pace in (["rush", "normal", "full"] if a.pace == "all" else [a.pace]):
        runs = []
        for seed in range(1, a.seeds + 1):
            bot = Bot(w, pace, seed)
            bot.play_road()
            if pace == "full":
                bot.play_keeping()
            runs.append((measure(bot), bot))
        runs.sort(key=lambda r: r[0]["hours"])
        m, bot = runs[len(runs) // 2]   # the middle run
        m["hours_range"] = [runs[0][0]["hours"], runs[-1][0]["hours"]]
        out[pace] = m
        print("ROADBOT pace=%s hours=%.1f (%.1f-%.1f) travel=%.1f side=%.1f gear=%.1f longest_no_goal=%.1fmin@%.1fh gaps>10=%d milestones=%d evenings=%d min/evening=%d under3=%d first_great=%sh towns=%d greats=%d delves=%d" % (
            pace, m["hours"], m["hours_range"][0], m["hours_range"][1], m["travel_hours"], m["side_hours"], m["gear_hours"], m["longest_no_goal_min"], m["longest_at_hour"],
            m["gaps_over_10"], m["milestones"], m["evenings"], m["milestones_per_evening_min"], m["evenings_under_3"], m["first_great_h"], m["towns"], m["greats"], m["delves"]))
        print("ROADBOT %s beacons: %s" % (pace, " ".join("%d@%.1fh(<=%d)" % (b[0], b[1], b[2]) for b in m["beacons"])))
        if a.log and pace == "normal":
            with open(a.log, "w") as f:
                for e in bot.log:
                    f.write("%7.1f  %-7s %s%s\n" % (e["t"], e["kind"], e["text"], "  *" if e["milestone"] else ""))
    if a.json:
        json.dump(out, open(a.json, "w"), indent=1)


if __name__ == "__main__":
    main()
