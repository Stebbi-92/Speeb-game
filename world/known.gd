class_name WKnown
extends RefCounted
## Towns remember (bible: Gameplay, 15, "Towns remember"; overhaul Phase 2, "They know you"). Standing shows in
## how folk greet you (the crowd's lines, WChatter), in prices (WUI._discount), in children who follow you and in
## who steps aside (WTownsfolk), and here: a named person remembers the last thing you did for or against them.
##
## A deed is kept in the world's flags ("deed_<pid>": "kind|day|what|other"), noted on every machine as the tale
## or the end that makes it plays out there, so it is saved with the world and comes to a joiner with it. The
## first time you speak with them after it, they greet you with it; the People page keeps it after.

## kind -> [for (true) or against, the lines they greet you with, what the People page says]
## {t}: the tale (or band); {o}: the other one, where there was a choice between two.
const KINDS := {
	"done": [true, ["You saw {t} through for me. I haven't forgotten.", "{T}. You did that for me. Sit, if you like."],
		"You saw {t} through for them."],
	"chose": [true, ["You brought it to me, not to {o}. I remember that.", "You came to me with it, not {o}. Good."],
		"You brought it to them, not to {o}."],
	"passed": [false, ["You took it to {o}. Well. I remember that too.", "{O} had it from you, I hear. Fine."],
		"You took it to {o}, not to them."],
	"dropped": [false, ["You let {t} go. I found someone else. Mostly.", "{T}. Too much for you, was it?"],
		"You let {t} go."],
	"band": [true, ["Since you dealt with {t}, the road's been quieter.", "{T}. That was you. Thank you."],
		"You dealt with {t} for them."],
}


## (Every machine) What was just done for or against the named person pid.
static func note(w, pid: String, kind: String, what: String, other := "") -> void:
	if w == null or w.get("flags") == null or not WPlaces.PEOPLE.has(pid) or not KINDS.has(kind):
		return
	w.flags["deed_" + pid] = "%s|%d|%s|%s" % [kind, int(w.get("day") if w.get("day") != null else 0), what.replace("|", " "), other.replace("|", " ")]


## The last thing done for or against them: {kind, day, what, other, good}, or {} for nothing yet.
static func last(w, pid: String) -> Dictionary:
	var s := str(w.flags.get("deed_" + pid, "")) if w != null and w.get("flags") != null else ""
	var p := s.split("|")
	if p.size() < 4 or not KINDS.has(p[0]):
		return {}
	return {"kind": p[0], "day": int(p[1]), "what": p[2], "other": p[3], "good": bool(KINDS[p[0]][0])}


static func _fill(line: String, d: Dictionary) -> String:
	var t := str(d.what)
	var o := str(d.other)
	# (a title starts a sentence capitalised, and is lower-cased mid-sentence: "the Gully Wagon")
	var mid_t := ("t" + t.substr(1)) if t.begins_with("The ") else t
	var cap_t := t.substr(0, 1).to_upper() + t.substr(1)
	return line.replace("{T}", cap_t).replace("{O}", o).replace("{t}", mid_t).replace("{o}", o)


## Their greeting: the deed, the first time they are spoken with after it; else their own greeting.
static func greet(w, pid: String, plain: String) -> String:
	var d := last(w, pid)
	if d.is_empty():
		return plain
	var key := "deedsaid_" + pid
	var stamp := str(w.flags.get("deed_" + pid, ""))
	if str(w.flags.get(key, "")) == stamp:
		return plain
	w.flags[key] = stamp   # (this machine's own: each pilgrim is greeted with it once)
	var lines: Array = KINDS[d.kind][1]
	return _fill(str(lines[posmod((pid + stamp).hash(), lines.size())]), d)


## The People page's line: what they remember of you, or "".
static func page_line(w, pid: String) -> String:
	var d := last(w, pid)
	if d.is_empty():
		return ""
	return _fill(str(KINDS[d.kind][2]), d)


## Whether the pilgrim is trusted (or kin) in town k: its children follow them, and its folk step aside for them.
static func trusted_in(w, k: String) -> bool:
	return k != "" and w != null and w.get("rep") != null and int(w.rep.get(k, 0)) >= WTownRoads.HONOUR_FRIEND
