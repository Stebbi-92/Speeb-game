class_name WQuestBot
extends RefCounted
## The quest bot (polish pass, AUDIT section 8). It takes up every told tale, the main road and one errand of each
## kind in turn, and plays each step the way a player would: it goes to the step's place, opens the chest the step
## names, speaks the line the step offers, fights where the step wants foes down. It fails a tale the moment a step
## does not move on (a stuck tale), and it keeps the feel numbers of each: how far it walks, an estimate of how long
## it takes and how much of that is walking, how long between rewards, and the longest run of the same kind of step.
##
## What it cannot do as a player does, it does by the game's own host calls and counts as "stood in" (a beacon lit
## for a tale, a sea crossing, the Tenth Hall's page): the numbers say how many steps were stood in for, so nothing
## is hidden. Times are estimates from distances (a running pilgrim, 5.8 m/s) and fixed costs per kind of step,
## the same model the road bot uses; they are for comparing builds, not promises of play time.

const RUN := 5.8
## Seconds a step of each kind costs beyond the walk to it.
const COST := {"talk": 20.0, "recover": 40.0, "reach": 0.0, "nest": 60.0, "watch": 240.0, "choose": 25.0,
	"deliver": 15.0, "find": 30.0, "trial": 600.0, "kindle": 120.0, "page": 300.0, "books": 600.0, "shores": 1800.0,
	"count": 900.0, "home": 180.0}
const PER_KILL := 12.0
const PER_GATHER := 8.0

var w
var lines: Array = []
var results: Array = []


func _init(world) -> void:
	w = world


func _say(s: String) -> void:
	lines.append(s)
	print(s)


## Every tale the bot plays: the main road, each told tale this world has room for, one errand of each kind.
func plan() -> Array:
	var out: Array = [{"kind": "main"}]
	for sid in WQuests.STORIES:
		out.append({"kind": "story", "sid": sid})
	var rr := RandomNumberGenerator.new()
	rr.seed = 4242
	var have := {}
	for tries in 400:
		var towns: Array = WPlaces.SETTLEMENTS.keys()
		var k: String = towns[rr.randi() % towns.size()]
		if str(WPlaces.SETTLEMENTS[k].get("shore", "")) != "" or WPlaces.SETTLEMENTS[k].get("isle", false):
			continue   # the home waste's errands (the far towns' differ only in goods)
		var o: Dictionary = w.quests._make_offer(k, rr)
		if o.is_empty() or have.has(o.kind):
			continue
		have[o.kind] = true
		out.append({"kind": "errand", "offer": o})
	return out


## Plays one; returns its record.
func play(item: Dictionary) -> Dictionary:
	var q_api = w.quests
	var o: Dictionary
	var key: String
	if item.kind == "main":
		o = {}
		key = "main"
	elif item.kind == "story":
		var sid: String = item.sid
		var st: Dictionary = q_api.story(sid)
		if st.is_empty() or not WIsleFolk.tale_ready(w, sid) or (WIsleFolk.HAMLETS.has(str(st.at)) and (w.get("isle_folk") == null or not w.isle_folk.placed(str(st.at)))):
			return {"id": sid, "absent": true}
		o = q_api._story_offer(sid)
		key = o.id
	else:
		o = (item.offer as Dictionary).duplicate(true)
		key = o.title
	# Each tale starts with an empty pack (a long run fills it, and a full pack takes nothing in)
	w.inv.from_data([])
	var at: String = str(o.get("at", "cinderwick"))
	if item.kind != "main":
		var list: Array = q_api.offers.get(at, [])
		list.append(o)
		q_api.offers[at] = list
		q_api.rq_accept(Net.me(), at, key)
	await w.get_tree().create_timer(0.2).timeout
	var qid := "main" if item.kind == "main" and q_api.quests.has("main") and q_api.quests.main.state == "active" else ""
	for k in q_api.quests:
		if item.kind == "main":
			break
		var q0: Dictionary = q_api.quests[k]
		if q0.state == "active" and (q0.id == key or q0.get("title", "") == key):
			qid = k
	var rec := {"id": "main" if item.kind == "main" else item.get("sid", "errand_" + str(o.get("kind", ""))), "steps": 0, "dist": 0.0, "secs": 0.0, "walk": 0.0,
		"rewards": 0, "stood": 0, "verbs": [], "shape": [], "stuck": "", "done": false}
	if qid == "":
		rec.stuck = "not taken up"
		return rec
	var q: Dictionary = q_api.quests[qid]
	var here: Vector3 = w.gpos(WPlaces.spos(at))
	w.player.place(here + Vector3(0, 1.0, 0), 0.0)
	for guard in 40:
		var s: Dictionary = q_api.step_of(q)
		if s.is_empty() or q.state != "active":
			break
		var stage := int(q.stage)
		var t: String = s.t
		rec.verbs.append(t)
		rec.shape.append(t + ":" + str(s.do) if t == "home" else t)   # a home step's play is what it has done: a coop built is not a chick waited for
		rec.steps += 1
		if s.has("give") or (t == "choose"):
			rec.rewards += 1
		var c = q_api.target_of(q)
		if c != null:
			var d: float = Vector2(here.x, here.z).distance_to(Vector2(c.x, c.z))
			rec.dist += d
			rec.walk += d / RUN
			rec.secs += d / RUN
			here = c
			w.player.place(c + Vector3(3, 1.0, 3), 0.0)
			await w.get_tree().create_timer(0.25).timeout
		rec.secs += float(COST.get(t, 60.0))
		match t:
			"reach":
				q_api.on_event("move", {"pos": w.player.global_position})
				if s.has("with") and w.isle_folk:
					rec.stood += 1
					q_api.advance(qid, stage)   # (the one to be brought along walks with you)
			"recover":
				# Opened as a player opens it: the host fills the chest, and the wanted thing is taken out
				var cid := str(s.crate)
				w._rq_open(Net.me(), cid)
				await w.get_tree().create_timer(0.2).timeout
				var bag := Inventory.new(14)
				bag.from_data(w.containers.get(cid, []))
				var n_in := bag.count(str(s.item))
				if n_in > 0:
					bag.take(str(s.item), n_in)
					w.containers[cid] = bag.to_data()
					w.inv.add(str(s.item), n_in)
				elif not w.crates.has(cid):
					rec.stuck = "%d recover: no chest %s in this world" % [stage, cid]
				else:
					rec.stuck = "%d recover: %s opened, no %s in it" % [stage, cid, s.item]
				q_api._check_recover()
			"talk", "deliver", "gather", "choose":
				if t == "gather":
					w.inv.add(str(s.item), int(s.n))   # gathered on the way (the cost is counted)
					rec.secs += minf(PER_GATHER * int(s.n), 300.0)
				var who: String = str(s.get("who", ""))
				if t == "choose":
					who = str(s.opts[0].who)
					if str(s.get("item", "")) != "" and w.inv.count(str(s.item)) <= 0:
						rec.stuck = "%d choose: no %s in the pack" % [stage, s.item]
				if s.has("shows") and not q_api.shows_one(s.shows):
					rec.stood += 1
					w.inv.add(str(s.shows[0]), 1)   # a piece to make at a bench (the making is the player's)
				var tk: Array = s.get("take", [])
				if not tk.is_empty() and w.inv.count(str(tk[0])) < int(tk[1]) and rec.get("beast_stood", false):
					w.inv.add(str(tk[0]), int(tk[1]))   # what the beast stood in for would have dropped
				var opts: Array = q_api.talk_options(who)
				var used := false
				for op in opts:
					if str(op[0]) == WQuests.LOST_ASK:
						continue
					op[1].call()
					used = true
					break
				if not used and rec.stuck == "":
					rec.stuck = "%d %s: %s offers nothing%s" % [stage, t, who, " (only 'I've lost it')" if not opts.is_empty() else ""]
			"kill":
				if s.has("beast"):
					rec.stood += 1
					rec.beast_stood = true
					w.flags["tale_felled_" + str(s.beast)] = true
					q_api._place_things(qid)
				else:
					var n := int(s.get("n", 1))
					rec.secs += PER_KILL * n
					for k in n:
						q_api.on_event("kill", {"pos": (c if c != null else w.player.global_position) + Vector3(2, 0, 0), "kind": "rusher"})
			"watch":
				var was_night: bool = w.night
				w.night = true
				for k in int(s.n):
					q_api.on_event("kill", {"pos": (c if c != null else w.player.global_position) + Vector3(2, 0, 0), "kind": "rusher"})
				q_api.on_event("dawn", {})
				w.night = was_night
			"nest":
				await w.get_tree().create_timer(0.2).timeout
				w._rq_nest_hit(qid, 99999.0)
			"find":
				await w.get_tree().create_timer(0.2).timeout
				q_api.ask_advance(qid)
			"trial":
				rec.stood += 1
				w.flags["trial_" + str(s.land)] = true
				q_api._place_things(qid)
			_:
				rec.stood += 1   # a beacon, the shores, the books, the page: the game's own set pieces
				q_api.advance(qid, stage)
		await w.get_tree().create_timer(0.35).timeout
		if rec.stuck == "" and int(q.stage) == stage and q.state == "active":
			rec.stuck = "%d %s" % [stage, t]
		if rec.stuck != "":
			break
	rec.done = q.state == "done"
	# With a friend aboard: do they see the tale as the host does?
	rec.desync = false
	if Net.online and Net.players.size() > 1:
		w.qbot_seen.erase(qid)
		w.shared("_w_qbot_probe", [qid])
		for i in 20:
			await w.get_tree().create_timer(0.1).timeout
			if w.qbot_seen.has(qid):
				break
		var seen: Array = w.qbot_seen.get(qid, [-2, "no answer"])
		rec.desync = int(seen[0]) != int(q.stage) or str(seen[1]) != str(q.state)
		if rec.desync:
			rec.seen = seen
	if rec.done:
		rec.rewards += 1
	elif rec.stuck == "":
		rec.stuck = "ran out of steps"
	if not rec.done:
		q_api.quests.erase(qid)
		q_api._clear_things(qid)
	return rec


static func longest_run(verbs: Array) -> int:
	var best := 0
	var run := 0
	var last := ""
	for v in verbs:
		run = run + 1 if v == last else 1
		last = v
		best = maxi(best, run)
	return best


## Plays every one, prints a line each and the totals. Returns the totals.
func run_all() -> Dictionary:
	var all := plan()
	var stuck: Array = []
	var absent := 0
	var mins: Array = []
	var shares: Array = []
	var gaps: Array = []
	var stood := 0
	var desync := 0
	var same_shape := {}
	for item in all:
		var r: Dictionary = await play(item)
		if r.get("absent", false):
			absent += 1
			_say("QBOT tale %s absent (this world has no room for it)" % r.id)
			continue
		results.append(r)
		var m: float = r.secs / 60.0
		var share: float = r.walk / maxf(r.secs, 1.0)
		var gap: float = m / maxf(1.0, float(r.rewards))
		stood += int(r.stood)
		if r.get("desync", false):
			desync += 1
			_say("QBOT desync %s host=%d/%s friend=%s" % [r.id, r.steps, "done" if r.done else "open", str(r.get("seen", []))])
		if r.stuck != "":
			stuck.append("%s@%s" % [r.id, r.stuck])
		else:
			mins.append(m)
			shares.append(share)
			gaps.append(gap)
		var shape := "-".join(r.get("shape", r.verbs))
		same_shape[shape] = int(same_shape.get(shape, 0)) + 1
		_say("QBOT tale %s %s steps=%d km=%.1f min=%.0f walk=%d%% rewards=%d gap=%.0f run=%d stood=%d" % [r.id,
			"ok" if r.stuck == "" else "STUCK(" + r.stuck + ")", r.steps, r.dist / 1000.0, m, int(share * 100.0), r.rewards, gap,
			longest_run(r.verbs), r.stood])
	mins.sort()
	shares.sort()
	gaps.sort()
	var twins := 0
	for k in same_shape:
		if int(same_shape[k]) > 1:
			twins += int(same_shape[k])
	var tot := {"played": results.size(), "absent": absent, "stuck": stuck.size(), "stood": stood, "desync": desync,
		"p50_min": _pct(mins, 0.5), "p90_min": _pct(mins, 0.9), "walk_p50": _pct(shares, 0.5), "walk_max": shares.back() if not shares.is_empty() else 0.0,
		"gap_p90": _pct(gaps, 0.9), "same_shape": twins}
	for s in stuck:
		_say("QBOT stuck %s" % s)
	_say("QBOT all played=%d absent=%d stuck=%d desync=%d stood=%d p50=%.0fmin p90=%.0fmin walk_p50=%d%% walk_max=%d%% gap_p90=%.0fmin same_shape=%d" % [tot.played,
		tot.absent, tot.stuck, tot.desync, tot.stood, tot.p50_min, tot.p90_min, int(tot.walk_p50 * 100.0), int(tot.walk_max * 100.0), tot.gap_p90, tot.same_shape])
	return tot


static func _pct(a: Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	return float(a[clampi(int(round(p * (a.size() - 1))), 0, a.size() - 1)])
