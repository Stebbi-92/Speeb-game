class_name WBabble
extends AudioStreamPlayer
## The people of the waste speak in a murmur of made-up syllables while their words come up on the page.
## Each voice is drawn from the speaker's name, so it is always the same voice: its pitch, its pace,
## how breathy or nasal it is, and which sounds it favours.

const RATE := 22050
## Vowel colours: two resonances each, in Hz
const VOWELS := [[730, 1090], [270, 2290], [300, 870], [530, 1840], [570, 840], [440, 1020], [660, 1700]]


## A voice from a name: base pitch, how far it rises and falls, syllable length, brightness, breath.
static func voice_of(who: String) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(who)
	var low := r.randf() < 0.5
	return {
		"pitch": r.randf_range(95.0, 140.0) if low else r.randf_range(170.0, 260.0),
		"swing": r.randf_range(0.06, 0.22),
		"syl": r.randf_range(0.065, 0.11),
		"gap": r.randf_range(0.012, 0.035),
		"bright": r.randf_range(0.6, 1.4),
		"breath": r.randf_range(0.0, 0.18),
		"nasal": r.randf_range(0.0, 0.5),
		"vowels": [r.randi() % VOWELS.size(), r.randi() % VOWELS.size(), r.randi() % VOWELS.size()],
		"seed": hash(who),
	}


func _ready() -> void:
	volume_db = -9.0


## Murmurs a line in a voice, for about as long as the words take to come up.
func speak(who: String, text: String, secs: float) -> void:
	stream = make(who, text, secs)
	play()


## The murmur itself, as a sound to be played anywhere. Each syllable may open on a consonant (a hiss, a
## breath or a little burst), then a vowel that glides toward the next one, its pitch rising a hair and
## falling as speech does. The vowel's colour is three resonances laid over eight harmonics of the voice.
static func make(who: String, text: String, secs: float) -> AudioStreamWAV:
	var v := voice_of(who)
	var r := RandomNumberGenerator.new()
	r.seed = int(v.seed) ^ hash(text)
	var syl_n := clampi(int(minf(secs, 2.6) / (float(v.syl) + float(v.gap))), 2, 26)
	var data := PackedByteArray()
	var total := 0
	var parts: Array = []
	for i in syl_n:
		var dur := float(v.syl) * r.randf_range(0.7, 1.3)
		var gap := float(v.gap) * r.randf_range(0.5, 2.5) + (0.12 if r.randf() < 0.12 else 0.0)
		var f0 := float(v.pitch) * (1.0 + r.randf_range(-1.0, 1.0) * float(v.swing))
		# A line falls a little toward its end, the way speech does
		f0 *= lerpf(1.04, 0.9, float(i) / syl_n)
		var vw: Array = VOWELS[v.vowels[r.randi() % 3] if r.randf() < 0.75 else r.randi() % VOWELS.size()]
		# the consonant before it: 0 none, 1 a hiss (s, sh, f), 2 a burst (t, k, p), 3 a breath (h)
		var cons := 0 if r.randf() < 0.3 else 1 + r.randi() % 3
		parts.append([dur, gap, f0, vw, cons, r.randf_range(0.5, 1.0)])
		total += int((dur + gap + 0.08) * RATE)
	data.resize(total * 2)
	var at := 0
	var phase := 0.0
	var noise := 0.0
	var hpn := 0.0
	var last := 0.0
	for pi in parts.size():
		var p: Array = parts[pi]
		var f0: float = p[2]
		var nxt: Array = parts[mini(pi + 1, parts.size() - 1)][3]
		var g0 := _gains(f0, p[3], v)
		var g1 := _gains(f0, nxt, v)
		# the consonant: noise, shaped by its kind
		var cons: int = p[4]
		var cn := 0
		if cons > 0:
			cn = int((0.05 if cons == 1 else 0.014 if cons == 2 else 0.04) * RATE * float(p[5]))
		for k in cn:
			var t := float(k) / cn
			var w := randf_range(-1.0, 1.0)
			hpn = w - last * (0.2 if cons == 1 else 0.6)   # a hiss keeps its highs, a breath is softer
			last = w
			var e := 0.0
			match cons:
				1: e = 0.32 * sin(PI * t)
				2: e = 0.5 * exp(-t * 6.0)
				3: e = 0.16 * sin(PI * t)
			if at < total:
				data.encode_s16(at * 2, int(clampf(hpn * e, -1.0, 1.0) * 26000.0))
				at += 1
		var n := maxi(int(p[0] * RATE) - cn, int(p[0] * RATE * 0.45))   # the consonant takes its time from the vowel
		for k in n:
			var t := float(k) / n
			var env := minf(1.0, t * 12.0) * pow(1.0 - t, 1.6)
			# pitch: a hair up, then down across the syllable
			var hz := f0 * (1.0 + 0.04 * sin(PI * t) - 0.05 * t)
			phase += hz / RATE
			# eight harmonics by recurrence (sin of k*x from the two before it), the vowel gliding to the next
			var x := TAU * phase
			var c2 := 2.0 * cos(x)
			var sa := 0.0
			var sb := sin(x)
			var s := 0.0
			var glide := smoothstep(0.55, 1.0, t)
			for hi in 8:
				s += sb * lerpf(g0[hi], g1[hi], glide)
				var sc := c2 * sb - sa
				sa = sb
				sb = sc
			noise = lerpf(noise, randf_range(-1.0, 1.0), 0.5)
			s = s * 0.22 + noise * float(v.breath)
			if at < total:
				data.encode_s16(at * 2, int(clampf(s * env, -1.0, 1.0) * 26000.0))
				at += 1
		var g := int(p[1] * RATE)
		for k in g:
			if at < total:
				data.encode_s16(at * 2, 0)
				at += 1
	data.resize(at * 2)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


## How loud each of a voice's first eight harmonics rings in a vowel: its two resonances, a third high one
## for presence, a nasal hum for the nasal voices, and a gentle roll-off.
static func _gains(f0: float, vw: Array, v: Dictionary) -> PackedFloat32Array:
	var f1: float = vw[0]
	var f2: float = float(vw[1]) * float(v.bright)
	var f3 := 2500.0 * float(v.bright)
	var out := PackedFloat32Array()
	for hmn in range(1, 9):
		var fh := f0 * hmn
		var gg := exp(-pow((fh - f1) / 180.0, 2.0)) + 0.7 * exp(-pow((fh - f2) / 260.0, 2.0)) \
			+ 0.25 * exp(-pow((fh - f3) / 400.0, 2.0)) + 0.08 / hmn
		out.append(gg + float(v.nasal) * exp(-pow((fh - 250.0) / 90.0, 2.0)))
	return out


func hush() -> void:
	stop()
