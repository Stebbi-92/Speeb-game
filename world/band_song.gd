class_name WBandSong
extends RefCounted
## The Sweetwater Mariachi's songs (docs/bible/14-road-ledger.md, band 25): every song is made by code, from a seed,
## and never played twice. compose() writes one: its name, its kind (a son, a waltz, a polka or a bolero), its key,
## its chords and the notes of each of the six (two violins, two trumpets, the vihuela and the guitarrón). render()
## plays it into a sound, offline, on a worker thread: the violins and trumpets from tables of their overtones, the
## two guitars plucked (a Karplus-Strong string). The same seed gives the same song on every machine, note for note.

const RATE := 22050
const TABLE := 2048
const SLOT_MAX := 110.0     ## seconds: a song is fitted under this
const SLOT_MIN := 62.0      ## and over this

## The kinds of song: steps to a bar (eighth notes), beats a minute (of the eighth's beat: see _step), and its swing.
const STYLES := {
	"son": {"name": "son", "bar": 6, "bpm": [104, 124]},       # 6/8 against 3/4, quick and stamping
	"waltz": {"name": "waltz", "bar": 6, "bpm": [150, 176]},   # a ranchera waltz in three
	"polka": {"name": "polka", "bar": 4, "bpm": [104, 120]},   # a ranchera in two
	"bolero": {"name": "bolero", "bar": 8, "bpm": [70, 84]},   # slow, in four
}
const STYLE_ODDS := ["son", "son", "waltz", "waltz", "polka", "polka", "bolero"]

## The rhythms a melody bar is drawn from, in eighth-note steps, by the steps in a bar.
const RHYTHMS := {
	6: [[2, 1, 2, 1], [3, 3], [1, 1, 1, 1, 2], [2, 2, 2], [1, 1, 1, 3], [3, 1, 1, 1], [2, 1, 3], [1, 2, 1, 2]],
	4: [[1, 1, 2], [2, 2], [1, 1, 1, 1], [3, 1], [2, 1, 1], [1, 2, 1]],
	8: [[3, 3, 2], [2, 2, 4], [4, 2, 2], [1, 1, 2, 4], [3, 1, 4], [2, 2, 2, 2], [3, 3, 1, 1]],
}

## Chords as scale-free semitones over the key's root.
const MAJOR := {"I": [0, 4, 7], "I7": [0, 4, 7, 10], "ii": [2, 5, 9], "IV": [5, 9, 12], "V7": [7, 11, 14, 17], "vi": [9, 12, 16], "II7": [2, 6, 9, 12]}
const MINOR := {"i": [0, 3, 7], "iv": [5, 8, 12], "V7": [7, 11, 14, 17], "III": [3, 7, 10], "VI": [8, 12, 15], "VII": [10, 14, 17]}
const PROG_MAJOR := [
	["I", "I", "V7", "V7", "V7", "V7", "I", "I"],
	["I", "I", "IV", "IV", "V7", "V7", "I", "I"],
	["I", "I7", "IV", "IV", "I", "V7", "I", "I"],
	["I", "vi", "ii", "V7", "I", "vi", "V7", "I"],
	["I", "I", "II7", "II7", "V7", "V7", "I", "I"],
]
const PROG_CHORUS := [
	["IV", "IV", "I", "I", "V7", "V7", "I", "I"],
	["V7", "V7", "I", "I", "V7", "V7", "I", "I"],
	["IV", "I", "V7", "I", "IV", "I", "V7", "I"],
]
const PROG_MINOR := [
	["i", "i", "iv", "iv", "V7", "V7", "i", "i"],
	["i", "iv", "V7", "i", "III", "VI", "V7", "i"],
	["i", "VII", "VI", "V7", "i", "VII", "V7", "i"],
]
const SCALE_MAJOR := [0, 2, 4, 5, 7, 9, 11]
const SCALE_MINOR := [0, 2, 3, 5, 7, 8, 11]   # harmonic: the raised seventh under the V7

## Names. Each is short and plain, and some take the town or one of its people.
const NAMES := [
	"Salt and Sweetwater", "The Kept Fire", "Cold Water, Warm Fire", "The Long Road at Night", "Little Dove of the Canyon",
	"The Last Spring", "A Lamp in the Window", "The Red Mesa", "Dust on the Strings", "The Water-Runner",
	"Nine Fires", "The Sun Clock Turns", "Shade at Noon", "The Mule Who Would Not Drink", "A Bell Without a Caravan",
	"The White Cat Watches", "Shared Water", "Bread Before Talk", "The Road Gives Back", "Two Guitars and a Grave",
	"The Moon Over the Cistern", "Blue Scarf", "One More Before the Dark", "The Fire That Waited",
]
const TOWN_NAMES := ["%s Under the Lamps", "The Water at %s", "Night Falls on %s", "For the Hearth of %s", "The Road to %s", "%s Kept Its Fire"]
const PERSON_NAMES := ["The Ballad of %s", "%s at the Fire", "A Song for %s", "%s Does Not Dance"]

## Each voice: [table, loudness, attack s, release s, vibrato depth].
const VOICES := {
	"vln1": [0, 0.24, 0.05, 0.12, 0.0055], "vln2": [0, 0.19, 0.05, 0.12, 0.0055],
	"tpt1": [1, 0.22, 0.025, 0.07, 0.0025], "tpt2": [1, 0.17, 0.025, 0.07, 0.0025],
}

static var _tables: Array = []
static var _plucks := {}   ## "kind:midi" -> PackedFloat32Array, one plucked note kept for every strum after
static var _lock := Mutex.new()


## A song: {title, style, kind, bpm, step, key, minor, length, notes: [[start s, dur s, voice, midi, loud]],
## plucks: [[start s, kind, midi, loud, len s]]}. town: its name; folk: names of its people; next: the next town.
static func compose(seed: int, town := "", folk: Array = [], next := "") -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var style: String = STYLE_ODDS[r.randi() % STYLE_ODDS.size()]
	var st: Dictionary = STYLES[style]
	var minor := r.randf() < (0.45 if style == "bolero" else 0.22)
	var key := 55 + r.randi_range(0, 7)   # G to D, where the violins and trumpets sit well
	var bpm := r.randi_range(int(st.bpm[0]), int(st.bpm[1]))
	var bar: int = st.bar
	# A step is an eighth: in a son the beat is a dotted quarter (three steps), elsewhere a quarter (two)
	var step: float = 60.0 / bpm / (3.0 if style == "son" else 2.0)
	var chords: Dictionary = MINOR if minor else MAJOR
	var scale: Array = SCALE_MINOR if minor else SCALE_MAJOR
	var verse: Array = PROG_MINOR[r.randi() % PROG_MINOR.size()] if minor else PROG_MAJOR[r.randi() % PROG_MAJOR.size()]
	var chorus: Array = PROG_MINOR[r.randi() % PROG_MINOR.size()] if minor else PROG_CHORUS[r.randi() % PROG_CHORUS.size()]
	var tonic: String = "i" if minor else "I"
	var song := {"style": style, "kind": st.name, "bpm": bpm, "step": step, "key": key, "minor": minor, "notes": [], "plucks": []}
	# The form: trumpets call it in, the violins sing the verse, the trumpets the chorus, and the end everyone knows
	var bar_s := bar * step
	var plan: Array = [["intro", 4], ["verse", 8], ["verse2", 8], ["chorus", 8], ["break", 4], ["verse", 8], ["chorus", 8]]
	var bars := 0
	for p in plan:
		bars += int(p[1])
	while bars * bar_s + 3.0 * bar_s > SLOT_MAX and plan.size() > 3:
		bars -= int(plan[4 if plan.size() > 4 else plan.size() - 1][1])
		plan.remove_at(4 if plan.size() > 4 else plan.size() - 1)
	while bars * bar_s < SLOT_MIN:
		plan.append(["chorus", 8])
		bars += 8
	var motif_v := _motif(r, bar, 2)
	var motif_c := _motif(r, bar, 2)
	var t := 0.0
	for p in plan:
		var part: String = p[0]
		var n: int = p[1]
		var prog: Array
		match part:
			"intro", "break":
				prog = chorus.slice(4, 8)
			"chorus":
				prog = chorus
			_:
				prog = verse
		var lead := "tpt" if part in ["intro", "break", "chorus"] else "vln"
		_phrase(song, r, prog, chords, scale, key, bar, step, t, lead, motif_c if lead == "tpt" else motif_v, part == "verse2")
		_rhythm(song, r, prog, chords, key, style, bar, step, t)
		t += n * bar_s
	# The ending: the tonic, a breath, and two hits together (the mariachi's "tan-tan")
	var end: Array = chords[tonic]
	for v in ["vln1", "vln2", "tpt1", "tpt2"]:
		var top := key + 12 + int(end[{"vln1": 2, "vln2": 1, "tpt1": 1, "tpt2": 0}[v] % end.size()])
		(song.notes as Array).append([t, bar_s * 1.4, v, top, 1.0])
		(song.notes as Array).append([t + bar_s * 2.0, step * 0.9, v, top, 1.0])
		(song.notes as Array).append([t + bar_s * 2.0 + step * 2.0, step * 2.5, v, top, 1.0])
	for hit in [0.0, bar_s * 2.0, bar_s * 2.0 + step * 2.0]:
		_strum(song, t + hit, end, key, 1.0, 0.5)
		(song.plucks as Array).append([t + hit, "gtn", key - 24, 1.0, 0.9])
	song.length = t + bar_s * 2.0 + step * 2.0 + step * 2.5 + 1.2
	song.title = _title(r, town, folk, next, style)
	return song


## A melody's shape for some bars: [[steps, degree offset], ...] per bar. Degrees walk by step, now and then leap.
static func _motif(r: RandomNumberGenerator, bar: int, n: int) -> Array:
	var out: Array = []
	var deg := 0
	for b in n:
		var rh: Array = RHYTHMS[bar][r.randi() % RHYTHMS[bar].size()]
		var row: Array = []
		for d in rh:
			row.append([int(d), deg])
			deg += [-1, -1, 1, 1, 0, 2, -2, 3][r.randi() % 8]
			deg = clampi(deg, -4, 5)
		out.append(row)
	return out


## The lead's phrase over a progression, with its second voice a third below; a cadence closes it on the root.
static func _phrase(song: Dictionary, r: RandomNumberGenerator, prog: Array, chords: Dictionary, scale: Array, key: int,
		bar: int, step: float, t0: float, lead: String, motif: Array, fills: bool) -> void:
	var notes: Array = song.notes
	var base := key + 12 + (7 if lead == "vln" else 0)   # violins sit a fifth over the trumpets
	var lift := 0
	for b in prog.size():
		var t := t0 + b * bar * step
		var chord: Array = chords[prog[b]]
		var last := b == prog.size() - 1
		var row: Array
		if last:
			row = [[bar, 0]]
		elif b % 4 == 2 and r.randf() < 0.6:
			row = _motif(r, bar, 1)[0]   # the third bar of each four goes somewhere new
		else:
			row = motif[b % motif.size()]
		if b == 4:
			lift = [0, 1, 2][r.randi() % 3]   # the second half of the phrase answers a little higher
		var s := 0
		for i in row.size():
			var d: int = row[i][0]
			var deg: int = int(row[i][1]) + lift
			var strong := s == 0 or (bar == 6 and s == 3) or (bar == 8 and s == 4)
			var m := _degree(scale, key, base, deg)
			if strong or d >= 3 or last:
				m = _near_chord(m, chord, key)
			if last:
				m = _near_chord(m, [chord[0]], key)
			var dur := d * step * (0.92 if d < 3 else 0.98)
			var loud := 1.0 if strong else 0.8
			notes.append([t + s * step, dur, lead + "1", m, loud])
			notes.append([t + s * step, dur, lead + "2", _third_below(m, scale, key, chord), loud * 0.9])
			s += d
		# The other pair answers where the lead holds: the trumpets after a violin line, short and bright
		if fills and lead == "vln" and b % 2 == 1 and not last:
			var c0 := key + 12 + int(chord[1 % chord.size()])
			for k in 2:
				var at := t + (bar - 2 + k) * step
				notes.append([at, step * 0.7, "tpt1", c0 + (12 if c0 < key + 12 else 0), 0.75])
				notes.append([at, step * 0.7, "tpt2", c0 - 3 if c0 - 3 > key else c0, 0.7])


## The guitars' beat under a progression: the guitarrón's root and fifth, the vihuela's strum, by the kind of song.
static func _rhythm(song: Dictionary, r: RandomNumberGenerator, prog: Array, chords: Dictionary, key: int, style: String,
		bar: int, step: float, t0: float) -> void:
	var plucks: Array = song.plucks
	for b in prog.size():
		var t := t0 + b * bar * step
		var chord: Array = chords[prog[b]]
		var root := key - 24 + int(chord[0])
		while root > key - 17:
			root -= 12
		var fifth := root + 7
		match style:
			"son":
				# The son's bars swing between two and three: 6/8, then 3/4
				if b % 2 == 0:
					plucks.append([t, "gtn", root, 1.0, 0.7])
					plucks.append([t + 3 * step, "gtn", fifth, 0.85, 0.6])
					for s in 6:
						_strum(song, t + s * step, chord, key, 1.0 if s in [0, 3] else 0.6, 0.12)
				else:
					for s in [0, 2, 4]:
						plucks.append([t + s * step, "gtn", root if s != 2 else fifth, 0.9, 0.45])
						_strum(song, t + s * step, chord, key, 0.9, 0.12)
						_strum(song, t + (s + 1) * step, chord, key, 0.5, 0.08)
			"waltz":
				plucks.append([t, "gtn", root if b % 2 == 0 else fifth, 1.0, 0.8])
				_strum(song, t + 2 * step, chord, key, 0.8, 0.14)
				_strum(song, t + 4 * step, chord, key, 0.8, 0.14)
			"polka":
				plucks.append([t, "gtn", root, 1.0, 0.45])
				plucks.append([t + 2 * step, "gtn", fifth, 0.9, 0.45])
				_strum(song, t + step, chord, key, 0.85, 0.1)
				_strum(song, t + 3 * step, chord, key, 0.85, 0.1)
			"bolero":
				plucks.append([t, "gtn", root, 1.0, 1.0])
				plucks.append([t + 4 * step, "gtn", fifth, 0.85, 1.0])
				for s in [0, 3, 4, 6]:
					_strum(song, t + s * step, chord, key, 0.7 if s else 0.85, 0.35)


## A strum on the vihuela: its five strings from low to high, a few thousandths apart.
static func _strum(song: Dictionary, t: float, chord: Array, key: int, loud: float, held: float) -> void:
	var plucks: Array = song.plucks
	var low := key - 7
	var tones: Array = []
	for c in chord:
		var m := key + int(c)
		while m > low + 12:
			m -= 12
		while m < low:
			m += 12
		tones.append(m)
	tones.sort()
	tones.append(int(tones[0]) + 12)
	if tones.size() < 5:
		tones.append(int(tones[1]) + 12)
	for i in mini(5, tones.size()):
		plucks.append([t + i * 0.009, "vih", tones[i], loud * (0.55 + 0.1 * i), held])


static func _degree(scale: Array, key: int, base: int, deg: int) -> int:
	var o := floori(deg / 7.0)
	var i := posmod(deg, 7)
	return base - key + key + int(scale[i]) + 12 * o


static func _near_chord(m: int, chord: Array, key: int) -> int:
	var best := m
	var bd := 99
	for c in chord:
		for o in [-24, -12, 0, 12, 24]:
			var n: int = key + int(c) + int(o)
			if absi(n - m) < bd:
				bd = absi(n - m)
				best = n
	return best


## The second voice: a scale third under the first, or a sixth when that would clash with the chord's root.
static func _third_below(m: int, scale: Array, key: int, chord: Array) -> int:
	var rel := posmod(m - key, 12)
	var idx := scale.find(rel)
	if idx < 0:
		return m - 4
	var down: int = idx - 2
	var o := floori(down / 7.0)
	var n: int = m - rel + int(scale[posmod(down, 7)]) + 12 * o
	return n


static func _title(r: RandomNumberGenerator, town: String, folk: Array, next: String, style: String) -> String:
	var roll := r.randf()
	if roll < 0.25 and town != "":
		var pat: String = TOWN_NAMES[r.randi() % TOWN_NAMES.size()]
		if pat.begins_with("The Road to") and next != "":
			return pat % next
		return (pat % town) if not pat.begins_with("The Road to") else NAMES[r.randi() % NAMES.size()]
	if roll < 0.45 and not folk.is_empty():
		var who: String = folk[r.randi() % folk.size()]
		var pat2: String = PERSON_NAMES[r.randi() % PERSON_NAMES.size()]
		if style == "waltz" and r.randf() < 0.5:
			return "%s's Waltz" % who
		return pat2 % who
	return NAMES[r.randi() % NAMES.size()]


# ------------------------------------------------------------------ playing it

static func _make_tables() -> void:
	if not _tables.is_empty():
		return
	# Violin: a bowed string, all its overtones, a body that lifts the third to fifth; trumpet: odd and even alike, bright
	var specs := [[1.0, 0.55, 0.62, 0.5, 0.42, 0.28, 0.2], [1.0, 0.85, 0.75, 0.62, 0.5, 0.4, 0.3, 0.22, 0.15, 0.1]]
	for sp in specs:
		var tab := PackedFloat32Array()
		tab.resize(TABLE)
		var peak := 0.0
		for i in TABLE:
			var x := TAU * i / TABLE
			var v := 0.0
			for h in sp.size():
				v += float(sp[h]) * sin(x * (h + 1) + h * 0.7)
			tab[i] = v
			peak = maxf(peak, absf(v))
		for i in TABLE:
			tab[i] /= peak
		_tables.append(tab)


## One plucked note on a guitar, kept for the next time it is struck: a Karplus-Strong string, its noise drawn from
## the note itself so it is the same on every machine.
static func _pluck(kind: String, midi: int) -> PackedFloat32Array:
	var k := "%s:%d" % [kind, midi]
	_lock.lock()
	var got = _plucks.get(k)
	_lock.unlock()
	if got != null:
		return got
	var f := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var length := 1.1 if kind == "gtn" else 0.5
	var n := int(RATE * length)
	var out := PackedFloat32Array()
	out.resize(n)
	var period := maxi(2, int(RATE / f))
	var line := PackedFloat32Array()
	line.resize(period)
	var r := RandomNumberGenerator.new()
	r.seed = hash(k)
	var prev := 0.0
	for i in period:
		var x := r.randf_range(-1.0, 1.0)
		prev = prev * (0.55 if kind == "gtn" else 0.2) + x * (0.45 if kind == "gtn" else 0.8)   # the guitarrón's thumb is soft
		line[i] = prev
	var decay := 0.996 if kind == "gtn" else 0.993
	var idx := 0
	for i in n:
		var a := line[idx]
		var nxt := idx + 1
		if nxt >= period:
			nxt = 0
		var b := line[nxt]
		var y := (a + b) * 0.5 * decay
		line[idx] = y
		out[i] = a
		idx = nxt
	_lock.lock()
	_plucks[k] = out
	_lock.unlock()
	return out


## The whole song, played into a sound. Slow (a second or more): run it on a worker thread.
static func render(song: Dictionary) -> AudioStreamWAV:
	_make_tables()
	var n := int(float(song.length) * RATE) + RATE
	var buf := PackedFloat32Array()
	buf.resize(n)
	for nt in song.notes:
		_voice(buf, float(nt[0]), float(nt[1]), str(nt[2]), float(nt[3]), float(nt[4]))
	for p in song.plucks:
		var src := _pluck(str(p[1]), int(p[2]))
		var o := int(float(p[0]) * RATE)
		var held := int(float(p[4]) * RATE)
		var g: float = float(p[3]) * (0.5 if str(p[1]) == "gtn" else 0.11)
		var m := mini(src.size(), mini(held + int(0.04 * RATE), n - o))
		var fade_from := held
		for j in m:
			var v := src[j] * g
			if j > fade_from:
				v *= 1.0 - float(j - fade_from) / (0.04 * RATE)   # the palm comes down on the strings
			buf[o + j] += v
	# The open air round a fire: one soft echo off the houses
	var d := int(0.083 * RATE)
	for i in range(d, n):
		buf[i] += buf[i - d] * 0.16
	var peak := 0.001
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var gain := 0.89 / peak * 32767.0
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, clampi(int(buf[i] * gain), -32768, 32767))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


## A violin or trumpet note: its table at the note's pitch, with a bow's or a breath's swell, and vibrato once held.
static func _voice(buf: PackedFloat32Array, t: float, dur: float, voice: String, midi: float, loud: float) -> void:
	var vs: Array = VOICES[voice]
	var tab: PackedFloat32Array = _tables[int(vs[0])]
	var amp: float = float(vs[1]) * loud
	var att: float = vs[2]
	var rel: float = vs[3]
	var vib: float = vs[4]
	var f := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var inc := f * TABLE / RATE
	var o := int(t * RATE)
	var total := int((dur + rel) * RATE)
	var on := int(dur * RATE)
	if o + total >= buf.size():
		total = buf.size() - o - 1
	var ph := float(hash(voice) % TABLE)
	var env := 0.0
	var i := 0
	var trumpet := voice.begins_with("tpt")
	while i < total:
		var blk := mini(32, total - i)
		var ts := float(i) / RATE
		var target: float
		if i < on:
			target = minf(1.0, ts / att)
			if trumpet:
				target *= 1.0 + 0.35 * maxf(0.0, 1.0 - ts / 0.08)   # the trumpet's bite at the start of a note
			else:
				target *= 0.85 + 0.15 * minf(1.0, ts / 0.3)   # the bow settles in
		else:
			target = maxf(0.0, 1.0 - float(i - on) / (rel * RATE)) * minf(1.0, float(on) / RATE / att)
		var wob := 1.0
		if ts > 0.22:
			wob = 1.0 + vib * sin(ts * TAU * 5.6) * minf(1.0, (ts - 0.22) / 0.3)
		var step := inc * wob
		var de := (target * amp - env) / blk
		for j in blk:
			env += de
			ph += step
			if ph >= TABLE:
				ph -= TABLE
			buf[o + i + j] += tab[int(ph)] * env
		i += blk


# ------------------------------------------------------------------ before a song, and after it

## The band tuning up for a song (a "song" render() and WBandLook.timeline() take): the violins draw their open
## strings, a little flat and then true, then in fifths; the guitarrón tries its low string; the trumpets warm a long
## note and run up to it; the vihuela strums the song's home chord; and all of them hold it together, softly, ready.
## long: before the evening's first song (about twenty seconds); else a quick check between songs (about six).
static func tuning(seed: int, key: int, minor: bool, long: bool) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var t := {"notes": [], "plucks": [], "step": 0.3, "style": "tune", "key": key}
	var notes: Array = t.notes
	var plucks: Array = t.plucks
	var third := 3 if minor else 4
	var home := [0, third, 7]
	var flat := func() -> float: return -r.randf_range(0.15, 0.4)
	if not long:
		var a := r.randf_range(0.2, 0.6)
		notes.append([a, 0.5, "vln1", 69.0 + flat.call(), 0.45])
		notes.append([a + 0.55, 1.1, "vln1", 69.0, 0.5])
		notes.append([a + 1.0, 1.2, "vln2", 69.0, 0.45])
		notes.append([a + 1.0, 1.2, "vln2", 76.0, 0.4])
		plucks.append([a + 0.4, "gtn", key - 24, 0.7, 0.8])
		plucks.append([a + 1.6, "gtn", key - 17, 0.6, 0.6])
		_strum(t, a + 2.6, home, key, 0.45, 0.5)
		notes.append([a + 3.1, 1.3, "tpt1", float(key + 12), 0.4])
		t.length = a + 5.2
		return t
	# The violins: the A, flat and then true; then the open strings in fifths, down from the top
	notes.append([0.4, 0.7, "vln1", 69.0 + flat.call(), 0.5])
	notes.append([1.15, 1.4, "vln1", 69.0, 0.55])
	notes.append([2.0, 1.4, "vln2", 69.0 + flat.call(), 0.45])
	notes.append([3.5, 1.2, "vln2", 69.0, 0.5])
	var pairs := [[69, 76], [62, 69], [55, 62]]
	for i in pairs.size():
		var at := 2.9 + i * 1.5
		notes.append([at, 1.3, "vln1", float(pairs[i][0]), 0.45])
		notes.append([at, 1.3, "vln1", float(pairs[i][1]), 0.4])
	notes.append([5.0, 1.2, "vln2", 62.0, 0.4])
	notes.append([5.0, 1.2, "vln2", 69.0, 0.4])
	# The guitarrón: its low string, plucked and plucked again till it rings true
	for i in 4:
		plucks.append([1.6 + i * 0.9 + r.randf_range(-0.1, 0.1), "gtn", key - 24 + (7 if i == 2 else 0), 0.65 + 0.1 * i, 0.8])
	# The trumpets: a long warm note each, then a run up to the top
	notes.append([7.6, 2.0, "tpt1", float(key + 12) + flat.call() * 0.5, 0.4])
	notes.append([8.1, 1.8, "tpt2", float(key + 7), 0.35])
	var run := [0, 2, third, 5, 7, 9 if not minor else 8, 11, 12]
	for i in run.size():
		notes.append([10.4 + i * 0.15, 0.14 if i < run.size() - 1 else 0.8, "tpt1", float(key + 12 + run[i]), 0.45])
	# The vihuela: the home chord, a string tightened, the chord again
	_strum(t, 9.2, home, key, 0.5, 0.45)
	plucks.append([10.3, "vih", key + 7, 0.4, 0.3])
	plucks.append([10.8, "vih", key + 7, 0.45, 0.3])
	_strum(t, 11.8, home, key, 0.55, 0.5)
	# A violin's quick run up the scale, to be sure of the fingers
	var sc: Array = SCALE_MINOR if minor else SCALE_MAJOR
	for i in 8:
		notes.append([13.0 + i * 0.13, 0.12 if i < 7 else 0.5, "vln1", float(key + 12 + int(sc[i % 7]) + (12 if i == 7 else 0)), 0.45])
	# And all of them, softly, on the home chord: ready
	var ready := 15.4
	notes.append([ready, 2.2, "vln1", float(key + 12 + third), 0.45])
	notes.append([ready, 2.2, "vln2", float(key + 12), 0.4])
	notes.append([ready, 2.2, "tpt1", float(key + 7), 0.35])
	notes.append([ready, 2.2, "tpt2", float(key + 0), 0.3])
	_strum(t, ready, home, key, 0.5, 1.4)
	plucks.append([ready, "gtn", key - 24, 0.8, 1.4])
	t.length = ready + 3.4
	return t


static var _claps := {}   ## clappers -> AudioStreamWAV, made once


## Hands clapping at a song's end: some clappers, each at their own pace, a few quick claps swelling in and dying
## away (about four seconds). Each clap is a short burst of noise, band-passed where that pair of hands rings.
static func applause(clappers: int) -> AudioStreamWAV:
	_lock.lock()
	var got = _claps.get(clappers)
	_lock.unlock()
	if got != null:
		return got
	var r := RandomNumberGenerator.new()
	r.seed = 7001 + clappers
	var n := int(RATE * 4.6)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for c in clappers:
		var rate := r.randf_range(3.2, 4.8)    # claps a second
		var start := r.randf_range(0.0, 0.35)
		var stop := r.randf_range(2.4, 3.9)
		var fc := r.randf_range(900.0, 2200.0)  # where these hands ring
		var g := r.randf_range(0.5, 1.0)
		# A two-pole band pass at fc
		var rr := 0.93
		var a1 := 2.0 * rr * cos(TAU * fc / RATE)
		var a2 := -rr * rr
		var at := start
		while at < stop:
			var o := int(at * RATE)
			var burst := int(0.05 * RATE)
			var y1 := 0.0
			var y2 := 0.0
			var fade := 1.0 - maxf(0.0, (at - (stop - 0.9)) / 0.9) * 0.7   # the last few softer
			var swell := minf(1.0, 0.45 + (at - start) * 1.2)
			for j in mini(burst, n - o):
				var e := exp(-float(j) / (0.007 * RATE)) * minf(1.0, float(j) / 20.0)
				var x := r.randf_range(-1.0, 1.0) * e
				var y := x + a1 * y1 + a2 * y2
				y2 = y1
				y1 = y
				buf[o + j] += y * 0.12 * g * fade * swell
			at += 1.0 / rate * r.randf_range(0.85, 1.15)
	var peak := 0.001
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var gain := minf(0.85 / peak, 4.0) * 32767.0
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, clampi(int(buf[i] * gain), -32768, 32767))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	_lock.lock()
	_claps[clappers] = s
	_lock.unlock()
	return s
