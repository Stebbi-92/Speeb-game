"""Makes the launch lands' own sounds (Phase 2, "each land its own world": the sound of each land).

Run: python3 tools/make_land_sounds.py   (numpy and ffmpeg)
Made in code, no recording, as the Rust Dunes' bed is (tools/make_sand_bed.py):

  amb_ash.ogg            the Ash Plains' bed: a low open breath of wind over the plain, a dry whisper of ash and
                         cinderwort leaves in it, and now and then the tick of a cinder crust settling. 48 s, loops.
  land_whirl.ogg         an ash devil: a turning roar of grit, heard from the devil itself as it walks (WLands). 8 s,
                         loops.
  land_creak_1..4.ogg    the Dead Forest: a dead trunk leaning on its roots in the wind (stick and slip of dry wood).
  land_crack_1..3.ogg    the Dead Forest: a dead limb gives way far off, and falls through the branches.
  land_dunesong_1..3.ogg the Rust Dunes: a dune's face slides and the sand booms, a low hum that swells and dies.
  land_slide_1..3.ogg    the Rust Dunes: a trickle of sand running down a slip face.

  amb_salt.ogg           the Salt Flats' bed: a thin high wind over nothing at all, and the crust ticking and
                         singing faintly as the sun works it. 40 s, loops.
  land_saltcrack_1..3    the Salt Flats: the crust splits somewhere off, a hard bright crack that rings and runs.
  amb_marsh.ogg          the Tar Marsh's bed: thick slow murmur of the tar, a bubble rising and gulping now and then.
                         40 s, loops. (Under the marsh's water and insects.)
  land_tarpop_1..3       the Tar Marsh: a big bubble heaves up out of the tar and bursts.
  amb_basalt.ogg         the Basalt Heights' bed: the ground's low rumble from far under, a vent hissing far off.
                         48 s, loops.
  land_vent_1..3         the Basalt Heights: a vent lets go a long hiss of steam.
  land_rockfall_1..3     the Basalt Heights: stones come loose and clatter down a scree.

Run with names to make only those (python3 tools/make_land_sounds.py salt marsh basalt): each land's sounds
have their own seeds, so making one leaves the others as they are.

Where each is heard is in world/lands.gd (WLands, the land's sounds).
"""
import os, subprocess
import numpy as np

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "audio")
rng = np.random.default_rng(2207)


def write(name, x, q=4):
	x = np.asarray(x, dtype=np.float64)
	if x.ndim == 1:
		x = x[:, None]
	pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
	path = os.path.join(OUT, name + ".ogg")
	subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(x.shape[1]), "-i", "-",
		"-c:a", "libvorbis", "-q:a", str(q), path], input=pcm, check=True)
	print(name, os.path.getsize(path))


def band(n, lo, hi, tilt=0.0, r=rng):
	"""Noise of exactly n samples with only lo..hi Hz in it, made in the frequency domain so it wraps round."""
	spec = r.normal(size=n // 2 + 1) + 1j * r.normal(size=n // 2 + 1)
	f = np.fft.rfftfreq(n, 1.0 / SR)
	shape = np.clip((f - lo * 0.7) / (lo * 0.3 + 1e-9), 0, 1) * np.clip((hi * 1.4 - f) / (hi * 0.4), 0, 1)
	shape *= np.where(f > 1, (np.maximum(f, 1.0) / max(lo, 1.0)) ** tilt, 0.0)
	x = np.fft.irfft(spec * shape, n)
	return x / (np.abs(x).max() + 1e-9)


def slow(n, cycles, seed, lo=0.0):
	"""A slow swell from lo to 1, made of whole cycles over n samples so it wraps."""
	r = np.random.default_rng(seed)
	t = np.arange(n) / n
	g = np.zeros(n)
	for cyc in cycles:
		g += r.uniform(0.4, 1.0) / cyc ** 0.6 * np.sin(2 * np.pi * cyc * t + r.uniform(0, 2 * np.pi))
	g = (g - g.min()) / (g.max() - g.min() + 1e-9)
	return lo + (1.0 - lo) * g


def resonate(x, modes):
	"""x rung through damped resonances [(Hz, decay s, gain)], by convolution in the frequency domain."""
	m = int(SR * max(d for _, d, _ in modes) * 4)
	t = np.arange(m) / SR
	ir = np.zeros(m)
	for hz, d, g in modes:
		ir += g * np.exp(-t / d) * np.sin(2 * np.pi * hz * t)
	n = len(x) + m
	y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)[:len(x)]
	return y / (np.abs(y).max() + 1e-9)


def lowpass(x, hz):
	f = np.fft.rfftfreq(len(x), 1.0 / SR)
	return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (f / hz) ** 4), len(x))


def fade(x, a, b):
	n = len(x)
	e = np.ones(n)
	na, nb = int(a * SR), int(b * SR)
	e[:na] = np.linspace(0, 1, na) ** 2
	e[n - nb:] = np.linspace(1, 0, nb) ** 2
	return x * e


def to_db(x, peak_db):
	return x / (np.abs(x).max() + 1e-9) * 10 ** (peak_db / 20.0)


# ------------------------------------------------------------------ the Ash Plains' bed

def ash_bed():
	secs = 48
	n = SR * secs
	chans = []
	for c in range(2):
		g = slow(n, (2, 3, 5, 7), 300 + c, 0.3) ** 1.4
		breath = band(n, 60, 420, -1.2)                    # the wind's low body over open ground
		whisper = band(n, 1400, 6500, -0.8)                # ash and dry leaves stirring
		flutter = 0.55 + 0.45 * np.abs(band(n, 1.5, 9))    # the whisper comes and goes in little runs
		x = breath * (0.35 + 0.65 * g) * 0.55 + whisper * g * flutter * 0.22
		# A cinder crust settling here and there: a tiny dry tick, a few in a breath, never in a row
		ticks = np.zeros(n)
		t = rng.uniform(0.2, 1.4)
		while t < secs - 0.05:
			i = int(t * SR)
			ln = int(SR * rng.uniform(0.002, 0.006))
			ticks[i:i + ln] += rng.normal(size=ln) * np.exp(-np.arange(ln) / (ln * 0.25)) * rng.uniform(0.2, 1.0)
			t += rng.exponential(0.9) + 0.15
		ticks = resonate(ticks, [(3100, 0.004, 1.0), (5200, 0.003, 0.6)])
		x = x + ticks * 0.08
		chans.append(x)
	mix = np.stack(chans, 1)
	write("amb_ash", mix / np.abs(mix).max() * 0.27, 3)   # sits with the dunes' and the forest's beds


# ------------------------------------------------------------------ an ash devil

def whirl():
	secs = 8
	n = SR * secs
	t = np.arange(n) / SR
	# A column of grit turning: noise whose brightness swings round about twice a second, over a low rumble
	turn = 0.5 + 0.5 * np.sin(2 * np.pi * (2.0 * t + 0.15 * np.sin(2 * np.pi * t / secs)))   # 16 turns over the loop
	lo = band(n, 40, 260, -1.0)
	mid = band(n, 300, 1600, -0.6)
	hi = band(n, 2200, 8000, -0.5)
	swell = slow(n, (1, 2, 3), 77, 0.55)
	x = lo * 0.55 * swell + mid * (0.25 + 0.5 * turn) * swell + hi * (0.08 + 0.3 * turn ** 2) * swell
	pan = 0.5 + 0.35 * np.sin(2 * np.pi * 2.0 * t + 1.1)   # heard on a 3D player, but turning in itself
	mix = np.stack([x * (1.0 - pan * 0.4), x * (0.6 + pan * 0.4)], 1)
	write("land_whirl", mix / np.abs(mix).max() * 0.7)


# ------------------------------------------------------------------ the Dead Forest

def creak(seed):
	r = np.random.default_rng(seed)
	secs = r.uniform(1.1, 2.4)
	n = int(SR * secs)
	# Stick and slip: dry wood catches and lets go in a run of clicks, slow at first, faster as it gives, then slow
	clicks = np.zeros(n)
	f0, f1 = r.uniform(22, 40), r.uniform(70, 140)
	shape = np.sin(np.linspace(0, np.pi, n)) ** r.uniform(0.6, 1.4)
	t = 0.02
	while t < secs - 0.03:
		u = t / secs
		rate = f0 + (f1 - f0) * np.sin(np.pi * u) ** 1.5
		i = int(t * SR)
		clicks[i] += shape[i] * r.uniform(0.6, 1.0)
		t += 1.0 / rate * r.uniform(0.85, 1.15)
	body = resonate(clicks, [(r.uniform(260, 340), 0.018, 1.0), (r.uniform(640, 820), 0.010, 0.7),
		(r.uniform(1300, 1700), 0.006, 0.45), (r.uniform(2600, 3200), 0.003, 0.2)])
	grain = band(n, 1500, 5000, -0.5, r) * shape * 0.05
	x = fade(body + grain, 0.02, 0.12)
	return to_db(x, -4)


def crack(seed):
	r = np.random.default_rng(seed)
	secs = r.uniform(2.4, 3.4)
	n = int(SR * secs)
	x = np.zeros(n)
	# The snap: a hard dry break, two or three splinters on its heels
	snaps = np.zeros(n)
	t = 0.05
	for k in range(r.integers(3, 6)):
		i = int(t * SR)
		ln = int(SR * r.uniform(0.003, 0.012))
		snaps[i:i + ln] += r.normal(size=ln) * np.exp(-np.arange(ln) / (ln * 0.3)) * (1.0 if k == 0 else r.uniform(0.25, 0.6))
		t += r.uniform(0.015, 0.07)
	x += resonate(snaps, [(r.uniform(900, 1300), 0.012, 1.0), (r.uniform(2100, 2800), 0.006, 0.7), (r.uniform(420, 560), 0.03, 0.6)])
	# It falls through the dead branches: a rattle of knocks, then the thud on the floor
	t = r.uniform(0.25, 0.45)
	fall_end = t + r.uniform(0.6, 1.1)
	knocks = np.zeros(n)
	while t < fall_end:
		i = int(t * SR)
		knocks[i] += r.uniform(0.2, 0.7)
		t += r.exponential(0.08) + 0.02
	x += resonate(knocks, [(r.uniform(500, 800), 0.015, 1.0), (r.uniform(1400, 1900), 0.006, 0.4)]) * 0.35
	i = int(fall_end * SR)
	ln = int(SR * 0.25)
	th = np.zeros(n)
	th[i:i + ln] = r.normal(size=min(ln, n - i)) * np.exp(-np.arange(min(ln, n - i)) / (SR * 0.04))
	x += lowpass(th, 260) * 1.6
	x = lowpass(x, 5200)   # far off, through the trees: the top is gone
	return to_db(fade(x, 0.003, 0.5), -3)


# ------------------------------------------------------------------ the Rust Dunes

def dunesong(seed):
	r = np.random.default_rng(seed)
	secs = r.uniform(5.0, 7.5)
	n = int(SR * secs)
	t = np.arange(n) / SR
	# A booming dune: the sliding sand sings at one low note (about 70 to 110 Hz), wavering, with its overtones, and
	# the hiss of the slide over it. It swells as the slide gathers and dies away as it stops.
	f = r.uniform(72, 108) * (1.0 + 0.012 * np.sin(2 * np.pi * r.uniform(0.3, 0.7) * t) + 0.006 * band(n, 0.5, 4, 0, r))
	ph = 2 * np.pi * np.cumsum(f) / SR
	tone = np.sin(ph) + 0.45 * np.sin(2 * ph + 0.3) + 0.22 * np.sin(3 * ph + 1.1) + 0.1 * np.sin(4 * ph)
	rough = 0.75 + 0.25 * np.abs(band(n, 8, 30, 0, r))   # the grains beat in it
	env = np.minimum(1.0, t / r.uniform(1.2, 2.2)) ** 1.5 * np.exp(-np.maximum(0, t - secs * 0.55) / (secs * 0.18))
	hiss = band(n, 1800, 7000, -0.6, r) * 0.12
	x = (tone * rough + hiss) * env
	x = fade(x, 0.05, 0.6)
	return to_db(x, -2)


def slide(seed):
	r = np.random.default_rng(seed)
	secs = r.uniform(1.8, 3.2)
	n = int(SR * secs)
	t = np.arange(n) / SR
	env = np.sin(np.pi * np.minimum(1.0, t / secs)) ** 0.8
	runs = 0.5 + 0.5 * np.abs(band(n, 4, 20, 0, r))
	x = band(n, 1200, 7500, -0.5, r) * env * runs + band(n, 200, 900, -1.0, r) * env * 0.25
	return to_db(fade(x, 0.08, 0.3), -6)


# ------------------------------------------------------------------ the Salt Flats

def salt_bed():
	r = np.random.default_rng(2301)
	secs = 40
	n = SR * secs
	chans = []
	for c in range(2):
		g = slow(n, (2, 3, 5), 310 + c, 0.25) ** 1.6
		thin = band(n, 2500, 9000, -0.4, r)               # a thin high wind with nothing to blow against
		body = band(n, 120, 500, -1.0, r)                 # hardly any body to it
		x = thin * (0.3 + 0.7 * g) * 0.16 + body * g * 0.12
		# The crust in the sun: tiny glassy ticks, and now and then one that sings
		ticks = np.zeros(n)
		t = r.uniform(0.3, 1.0)
		while t < secs - 0.1:
			i = int(t * SR)
			ticks[i] += r.uniform(0.15, 1.0)
			t += r.exponential(0.7) + 0.1
		ticks = resonate(ticks, [(r.uniform(4200, 5200), 0.012, 1.0), (r.uniform(6800, 7800), 0.008, 0.6), (r.uniform(2600, 3100), 0.02, 0.35)])
		x = x + ticks * 0.05
		chans.append(x)
	mix = np.stack(chans, 1)
	write("amb_salt", mix / np.abs(mix).max() * 0.22, 3)


def saltcrack(seed):
	r = np.random.default_rng(seed)
	secs = r.uniform(1.6, 2.4)
	n = int(SR * secs)
	x = np.zeros(n)
	# The split: one hard crack, then the run of it along the crust, quicker and fainter
	t = 0.03
	a = 1.0
	for k in range(r.integers(5, 9)):
		i = int(t * SR)
		ln = int(SR * r.uniform(0.002, 0.006))
		x[i:i + ln] += r.normal(size=ln) * np.exp(-np.arange(ln) / (ln * 0.3)) * a
		t += r.uniform(0.02, 0.09) * (1.0 if k == 0 else 0.7)
		a *= r.uniform(0.45, 0.75)
	# It rings: the crust is a plate of salt, thin and hard
	x = resonate(x, [(r.uniform(1700, 2100), 0.06, 1.0), (r.uniform(3300, 3900), 0.04, 0.6), (r.uniform(5600, 6400), 0.025, 0.35),
		(r.uniform(820, 980), 0.09, 0.4)])
	return to_db(fade(x, 0.002, 0.4), -3)


# ------------------------------------------------------------------ the Tar Marsh

def gulp(r, n, i, big):
	"""A bubble rising through tar and breaking: a low tone that climbs as it nears the top, then a wet pop."""
	ln = int(SR * (r.uniform(0.25, 0.5) if big else r.uniform(0.12, 0.22)))
	ln = min(ln, n - i)
	if ln < 64:
		return np.zeros(max(ln, 0))
	tt = np.arange(ln) / SR
	f = (r.uniform(55, 80) if big else r.uniform(90, 140)) * (1.0 + 1.4 * (tt / tt[-1]) ** 2)
	ph = 2 * np.pi * np.cumsum(f) / SR
	env = np.maximum(0.0, np.sin(np.pi * tt / tt[-1])) ** 0.7
	y = np.sin(ph) * env
	pop = int(ln * 0.85)
	pl = min(int(SR * 0.02), ln - pop)
	y[pop:pop + pl] += r.normal(size=pl) * np.exp(-np.arange(pl) / (pl * 0.25)) * 0.6
	return y


def marsh_bed():
	r = np.random.default_rng(2302)
	secs = 40
	n = SR * secs
	chans = []
	for c in range(2):
		g = slow(n, (2, 3, 4), 320 + c, 0.4)
		murmur = lowpass(band(n, 30, 240, -1.4, r), 180)   # the tar's thick slow murmur
		x = murmur * g * 0.5
		gulps = np.zeros(n)
		t = r.uniform(0.5, 2.0)
		while t < secs - 0.6:
			i = int(t * SR)
			y = gulp(r, n, i, r.random() < 0.3) * r.uniform(0.3, 0.9)
			gulps[i:i + len(y)] += y
			t += r.exponential(1.6) + 0.3
		x = x + lowpass(gulps, 900) * 0.5
		chans.append(x)
	mix = np.stack(chans, 1)
	write("amb_marsh", mix / np.abs(mix).max() * 0.3, 3)


def tarpop(seed):
	r = np.random.default_rng(seed)
	secs = r.uniform(1.2, 1.8)
	n = int(SR * secs)
	x = np.zeros(n)
	# A big one heaves up slowly, then bursts; the tar slaps back and a few drops fall
	i = int(SR * 0.05)
	y = gulp(r, n, i, True)
	y = np.interp(np.linspace(0, len(y) - 1, int(len(y) * 1.8)), np.arange(len(y)), y)   # slower, heavier
	y = y[:n - i]
	x[i:i + len(y)] += y
	b = i + len(y)
	for k in range(r.integers(3, 6)):
		j = b + int(SR * r.uniform(0.08, 0.5))
		if j >= n - 200:
			break
		ln = min(int(SR * 0.03), n - j)
		x[j:j + ln] += r.normal(size=ln) * np.exp(-np.arange(ln) / (ln * 0.2)) * r.uniform(0.1, 0.3)
	x = lowpass(x, 1400)
	return to_db(fade(x, 0.01, 0.3), -3)


# ------------------------------------------------------------------ the Basalt Heights

def basalt_bed():
	r = np.random.default_rng(2303)
	secs = 48
	n = SR * secs
	chans = []
	for c in range(2):
		g = slow(n, (1, 2, 3, 5), 330 + c, 0.35) ** 1.2
		rumble = lowpass(band(n, 20, 110, -1.6, r), 80)    # the ground, far under, never quite still
		hiss = band(n, 3000, 9000, -0.5, r)                # a vent somewhere off, hissing
		vent = slow(n, (3, 4, 7), 340 + c, 0.0) ** 3
		x = rumble * (0.5 + 0.5 * g) * 0.9 + hiss * vent * 0.06
		chans.append(x)
	mix = np.stack(chans, 1)
	write("amb_basalt", mix / np.abs(mix).max() * 0.3, 3)


def vent(seed):
	r = np.random.default_rng(seed)
	secs = r.uniform(2.6, 4.0)
	n = int(SR * secs)
	t = np.arange(n) / SR
	# Steam let go: a hard start, a long hiss that wavers and thins away, a low chuff under it
	env = np.minimum(1.0, t / 0.08) * np.exp(-t / (secs * 0.45))
	waver = 0.7 + 0.3 * np.abs(band(n, 3, 14, 0, r))
	x = band(n, 1800, 9500, -0.3, r) * env * waver + lowpass(band(n, 60, 300, -1.0, r), 220) * env * 0.4
	return to_db(fade(x, 0.005, 0.5), -4)


def rockfall(seed):
	r = np.random.default_rng(seed)
	secs = r.uniform(2.0, 3.2)
	n = int(SR * secs)
	x = np.zeros(n)
	# Stones come loose and clatter down: knocks closer together as they gather, then a few last ones rolling
	t = 0.05
	a = 0.6
	while t < secs - 0.3:
		i = int(t * SR)
		ln = int(SR * r.uniform(0.003, 0.01))
		x[i:i + ln] += r.normal(size=ln) * np.exp(-np.arange(ln) / (ln * 0.3)) * a * r.uniform(0.4, 1.0)
		u = t / secs
		t += r.exponential(0.03 + 0.12 * u) + 0.01
		a = min(1.0, a * 1.04) if u < 0.4 else a * 0.93
	x = resonate(x, [(r.uniform(700, 1000), 0.02, 1.0), (r.uniform(1600, 2200), 0.01, 0.6), (r.uniform(320, 420), 0.03, 0.5)])
	x = lowpass(x, 4500)   # off up the slope
	return to_db(fade(x, 0.003, 0.4), -4)


def make(names):
	if "launch" in names:
		ash_bed()
		whirl()
		for i in range(4):
			write("land_creak_%d" % (i + 1), creak(400 + i))
		for i in range(3):
			write("land_crack_%d" % (i + 1), crack(500 + i))
		for i in range(3):
			write("land_dunesong_%d" % (i + 1), dunesong(600 + i))
		for i in range(3):
			write("land_slide_%d" % (i + 1), slide(700 + i))
	if "salt" in names:
		salt_bed()
		for i in range(3):
			write("land_saltcrack_%d" % (i + 1), saltcrack(800 + i))
	if "marsh" in names:
		marsh_bed()
		for i in range(3):
			write("land_tarpop_%d" % (i + 1), tarpop(900 + i))
	if "basalt" in names:
		basalt_bed()
		for i in range(3):
			write("land_vent_%d" % (i + 1), vent(1000 + i))
		for i in range(3):
			write("land_rockfall_%d" % (i + 1), rockfall(1100 + i))


if __name__ == "__main__":
	import sys
	make(sys.argv[1:] or ["launch", "salt", "marsh", "basalt"])


def _old_main():
	ash_bed()
	whirl()
	for i in range(4):
		write("land_creak_%d" % (i + 1), creak(400 + i))
	for i in range(3):
		write("land_crack_%d" % (i + 1), crack(500 + i))
	for i in range(3):
		write("land_dunesong_%d" % (i + 1), dunesong(600 + i))
	for i in range(3):
		write("land_slide_%d" % (i + 1), slide(700 + i))
