"""The sounds of wounds: what one hears while tending oneself, and what a struck body does (bible, Gameplay 16).

Run: python3 tools/make_wound_audio.py <folder holding the unpacked packs> [family ...] [--out <folder>]
  (unzip the Fantasy Ambient pack's Human_amb.zip, Horse.zip, Battle.zip and Footsteps.zip there)

Built, as tools/make_mob_voices.py is, on the pack's recordings (CC0, kmontesdev's Fantasy Ambient Sound Effects
Pack: blows on flesh, a skull crushed, bodies falling, mud, a horse's breath, men crying out) and the game's own
cloth (Kenney, CC0). The dying breaths, chokes, spurts and spills are real recordings from Freesound (CC0: FREESOUND),
which the pack has none of. The Unlit never shout: what leaves them is breath, and what stops it.
"""
import os, sys
import numpy as np
OUT_DIR = None
if "--out" in sys.argv:
	_i = sys.argv.index("--out")
	OUT_DIR = sys.argv[_i + 1]
	del sys.argv[_i:_i + 2]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_mob_voices as M
import sfxkit as K
from sfxkit import SR, N, noise, lp, hp, bp, fade
from make_mob_voices import cut, bend, mix, finish, env_shape, bubbles, cracks, straight, pick

B = "Battle/Battle/"
F = "Footsteps/Footsteps/"
AU = os.path.join(os.path.abspath(M.OUT), "")
M.H, M.HO = "Human_amb/", "Horse/"


# Freesound recordings used below, all CC0 (checked on each one's page, 26 December 2026). Save each as Freesound/<id>.ogg.
FREESOUND = {848177: "Man Choking on Blood, mocklemane", 718904: "DyingBreaths_Male, BaggoNotes", 147078: "Dying Rasp, metrostock99",
	868793: "Gargling Throat Cut, Ben_0815", 476437: "ThroatCutGurgle, shelbyshark", 826999: "Gurgling-Choking, JadeW40",
	345985: "Blood Gush / Spray, clif_creates", 654101: "Blood Gush, FlaxGod", 800865: "Blood squirting, TyrantTim",
	171396: "Wet Cough, unfa", 194720: "Guy choking, pfranzen", 516766: "Death Rattle, GentlemanWalrus",
	843573: "Dying breath, randbsoundbites", 798649: "The Last gasp before death, randbsoundbites", 641046: "Gore Impact, magnuswaker",
	521958: "Wet Impact (2), Kastenfrosch", 447929: "Step on a slug (Splat!) 1, Breviceps", 500736: "Spew Splatter, waxsocks",
	344904: "Splatter - body falling apart, Aegersum"}


def rng(i):
	return M.jitter_take(i + 2000)


def src(p):
	"""A recording of the pack, whether it unzipped into its own folder or into one within it."""
	if os.path.exists(os.path.join(M.SRC, p)) or os.path.isabs(p):
		return p
	head, tail = p.split("/", 1)
	return "%s/%s/%s" % (head, head, tail)


def take(p, t0, t1, a=0.004, r=0.06):
	return cut(src(p), t0, t1, a, r)


def cloth(g):
	return take(AU + "cloth_%d.ogg" % g.integers(1, 5), 0, 0.66, r=0.05)


def silence(d):
	return np.zeros(N(d))


def lay(d, *parts):
	"""Signals at their own strengths: (signal, gain, start), in d seconds."""
	out = silence(d)
	for x, g, s in parts:
		i = N(s)
		x = fade(x, 0.001, min(0.02, len(x) / SR / 4))[:max(0, len(out) - i)]
		out[i:i + len(x)] += g * x / (np.max(np.abs(x)) + 1e-9)
	return out


def fs(i, t0, t1, a=.003, r=.06):
	"""A piece of a Freesound recording (CC0: see FREESOUND), as it was recorded."""
	return take("Freesound/%d.ogg" % i, t0, t1, a, r)


def clean(x):
	"""A recording left as it is: no grit and no dulling, only the rumble off it and a little of the open air."""
	return finish(x, .4, .05, drive=.05, lo=45, hi=17000)


# ---------------------------------------------------------------- breath and throat
def air(d, seq, scale=1.0, bright=1.0):
	"""Breath through an open throat: noise in the shape of moving vowels."""
	x = noise(N(d))
	y = K.formants_moving(x, K.vowel_tracks([(d * f, v) for f, v in seq], scale), floor=0.05, tilt=-3.0)
	y = y / (np.std(y) + 1e-9) + bright * 0.25 * bp(noise(len(y)), 2500, 7000)
	return y


def flutter(n, rate, depth):
	"""A wet throat opening and shutting, unevenly."""
	ph = np.cumsum(rate * K.wobble(n, 5, 0.25)) / SR
	return 1 - depth * (0.5 + 0.5 * np.cos(2 * np.pi * ph)) ** 2


def snore(d, f0, scale=0.9):
	"""The soft palate slapping on a breath drawn in: what makes a dying breath snore."""
	n = N(d)
	f = np.linspace(f0 * 0.8, f0 * 1.25, n) * K.wobble(n, 7, 0.12)
	x = K.glottal(f, jitter=0.09, shimmer=0.5, breath=0.5, tilt=-4, rough=0.9)
	x = K.formants_moving(x, K.vowel_tracks([(0, "o"), (d * 0.6, "a"), (d, "a")], scale), floor=0.03)
	return x / (np.std(x) + 1e-9)


def gasp_in(g, d, wet=0.0):
	"""One breath hauled in by a body that no longer decides to: it swells, catches, and stops short."""
	n = N(d)
	t = np.linspace(0, 1, n)
	e = np.clip(t / 0.75, 0, 1) ** 1.3 * np.clip((1 - t) / 0.07, 0, 1)
	x = snore(d, g.uniform(34, 52)) * 0.8 + air(d, [(0, "u"), (0.5, "o"), (1, "a")], 1.0) * 0.55
	x = x[:n] * e * flutter(n, g.uniform(16, 24), 0.35)
	if wet:
		b = bubbles(d, 26, 220, 900)[:n]
		x = x + wet * b / (np.std(b) + 1e-9) * e * 0.5
	return x


def let_go(g, d, voice=0.35, f0=95):
	"""The breath falling out again, with a little voice in it that no one means."""
	n = N(d)
	v = K.glottal(np.linspace(f0, f0 * 0.66, n) * K.wobble(n, 5, 0.05), jitter=0.04, shimmer=0.35, breath=0.6, tilt=-8, rough=0.4)
	v = K.formants_moving(v, K.vowel_tracks([(0, "a"), (d, "u")], 1.0), floor=0.02)
	x = air(d, [(0, "a"), (1, "u")], 1.0, 0.6) * 0.5 + voice * v / (np.std(v) + 1e-9)
	return x[:n] * env_shape(n, 0.05, d * 0.9)


# ---------------------------------------------------------------- tending a wound
def wound_bind(i):
	"""A bandage going round: a long pull, a turn, the cloth drawn snug."""
	g = rng(i)
	a, b, c = cloth(g), cloth(g), cloth(g)
	return finish(lay(1.15, (bend(a, [(0, .62), (1, .8)]), .8, 0), (bend(b, [(0, .9), (1, .7)]), .6, g.uniform(.4, .48)),
		(bend(c, [(0, 1.3), (1, 1.1)]), .5, g.uniform(.78, .85))), .25, .05, drive=1.1, lo=120, hi=9500)


def wound_strap(i):
	"""A tourniquet: the strap hauled through, then the stick turned, creaking, a turn at a time."""
	g = rng(i + 10)
	parts = [(bend(cloth(g), [(0, 1.0), (1, 1.5)]), .9, 0)]
	for k in range(3):
		at = .42 + k * g.uniform(.2, .23)
		m = N(.13)
		f = np.linspace(150, 250 + 40 * k, m) * K.wobble(m, 30, .2)
		cr = bp(K.pulse(f, .12, m), 500, 2600) * env_shape(m, .03, .06)
		parts += [(cr, .16 + .04 * k, at), (bend(cloth(g), [(0, 1.7), (1, 1.9)]), .4, at)]
	parts.append((cracks(.06, 1, 900, 1500, .003), .3, 1.02))
	return finish(lay(1.2, *parts), .25, .05, drive=1.2, lo=140, hi=8500)


def wound_pack(i):
	"""Moss pressed down into a wound: soft, wet, and slow."""
	g = rng(i + 20)
	a = take(F + "Footsteps Mud 5.wav", *[(0.1, .55), (.75, 1.2), (1.3, 1.75)][i % 3], r=.12)
	b = take(B + "Sword Stabbed into Flesh and Pulled Out (1).wav", 1.98, 2.35, a=.03, r=.1)
	x = lay(1.1, (lp(bend(a, [(0, .6), (1, .5)]), 2600), .9, .02), (lp(bend(b, [(0, .7), (1, .55)]), 3000), .4, .5),
		(bend(cloth(g), [(0, .7), (1, .7)]), .35, .2), (bubbles(.5, 14, 250, 800), .15, .45))
	return finish(x, .2, .04, drive=1.2, lo=70, hi=6000)


def wound_splint(i):
	"""Two sticks laid against a limb, and the binding drawn tight on them."""
	g = rng(i + 30)
	w = [take(F + "Footsteps Branches.wav", *t, r=.05) for t in [(0.05, .2), (.2, .38), (.38, .6)]]
	k = K.modes(.12, [(g.uniform(420, 520), 1, .025), (g.uniform(1000, 1200), .6, .014), (2300, .3, .006)])
	x = lay(1.25, (k, .7, .02), (lp(w[i % 3], 5000), .5, .02), (K.modes(.1, [(560, 1, .02), (1330, .5, .01)]), .5, g.uniform(.2, .26)),
		(bend(cloth(g), [(0, .75), (1, .9)]), .8, .4), (bend(cloth(g), [(0, 1.3), (1, 1.5)]), .6, .82))
	return finish(x, .25, .06, drive=1.2, lo=100, hi=9000)


def wound_seal(i):
	"""A wax patch: warmed, pressed on, and the breath under it stopped."""
	g = rng(i + 40)
	hiss = bp(noise(N(.55)), 900, 4200) * np.linspace(1, 0, N(.55)) ** 1.6 * flutter(N(.55), 17, .6)
	p = lp(bend(take(F + "Footsteps Mud 4.wav", .12, .42, r=.1), [(0, .55), (1, .5)]), 1800)
	return finish(lay(1.0, (hiss, .28, 0), (p, .8, .34), (bend(cloth(g), [(0, .8), (1, .8)]), .3, .3)), .2, .04, drive=1.2, lo=80, hi=7000)


def wound_done(i):
	"""The knot: two short tugs."""
	g = rng(i + 50)
	return finish(lay(.6, (bend(cloth(g), [(0, 1.5), (1, 1.8)])[:N(.2)], .8, 0), (bend(cloth(g), [(0, 1.7), (1, 2.0)])[:N(.18)], 1, g.uniform(.2, .26))),
		.2, .04, drive=1.3, lo=150, hi=9500)


def bone_break(i):
	"""One's own bone, heard from the inside: a thick crack through the body, and the blow under it."""
	g = rng(i + 60)
	sk = take(B + "Skull Crush Body Falls.wav", .24, .62, r=.12)
	t = np.arange(N(.3)) / SR
	low = np.sin(2 * np.pi * (52 * t + 9 * np.exp(-t * 30) / 6)) * np.exp(-t * 14)
	c = lay(.35, (cracks(.05, 1, 700, 1100, .006), 1, .0), (cracks(.05, 1, 1100, 1900, .004), .7, g.uniform(.018, .035)), (cracks(.12, 3, 1500, 3000, .003), .35, .06))
	return finish(lay(.8, (c, 1, 0), (bend(sk, [(0, .75), (1, .6)]), .6, .005), (low, .7, 0)), .3, .06, drive=2.2, lo=35, hi=6500)


def hurt_breath(i):
	"""Breathing with a hole in the chest: short, sucked in through the teeth, and caught."""
	g = rng(i + 70)
	a, b = g.uniform(.42, .52), g.uniform(.55, .7)
	n = N(a)
	t = np.linspace(0, 1, n)
	i1 = air(a, [(0, "i"), (1, "e")], 1.0, 1.6)[:n] * t ** .8 * np.clip((1 - t) / .1, 0, 1)
	o1 = let_go(g, b, .22, 105)
	return finish(lay(a + b + .3, (i1, .6, 0), (o1, .8, a + .1)), .15, .02, drive=1.2, lo=140, hi=7500)


# ---------------------------------------------------------------- a body struck
def bone_snap(i):
	"""A limb's bone going, heard from outside: a dry crack with the meat about it."""
	g = rng(i + 80)
	fl = take(B + "Battle Axe Impacts on Flesh.wav", *[(.18, .42), (1.4, 1.62), (2.2, 2.45), (2.85, 3.1), (3.65, 3.9)][i % 5], r=.08)
	c = lay(.25, (cracks(.05, 1, 1300, 2200, .005), 1, 0), (cracks(.05, 1, 2000, 3400, .003), .7, g.uniform(.012, .03)), (cracks(.1, 2, 2500, 4500, .002), .3, .05))
	return finish(lay(.5, (c, 1, 0), (lp(bend(fl, [(0, .9), (1, .8)]), 3500), .5, .0)), .35, .1, drive=2.0, lo=90, hi=10000)


def skull_hit(i):
	"""A round through the skull: a hollow knock, a crack, and wet after it. Nothing cries out."""
	g = rng(i + 90)
	sk = take(B + "Skull Crush Body Falls.wav", .26, .56, r=.12)
	kn = K.modes(.12, [(g.uniform(330, 400), 1, .022), (g.uniform(760, 860), .7, .012), (1900, .4, .006)])
	wet = take(B + "Arrow Impacts on Flesh.wav", *[(.3, .55), (1.6, 1.95), (2.4, 2.75)][i % 3], r=.1)
	return finish(lay(.65, (kn, .9, 0), (cracks(.05, 1, 1500, 2600, .004), .8, 0), (bend(sk, [(0, 1.0), (1, .85)]), .6, .01), (wet, .45, .05)), .35, .1, drive=2.0, lo=60, hi=9500)


def artery_spurt(i):
	"""A great artery: a hard jet at every beat of a racing heart, each weaker than the last, and what it lands on."""
	g = rng(i + 100)
	beat = 60 / g.uniform(112, 128)
	spray = fs(345985, [.6, 2.4, 4.2][i % 3], [.6, 2.4, 4.2][i % 3] + 2.3, a=.01, r=.2)
	n = len(spray)
	t = np.arange(n) / SR
	ph = (t / beat) % 1
	jets = np.minimum(1, ph / .07) * np.exp(-np.maximum(ph - .07, 0) * 5.5) * .72 ** np.floor(t / beat)
	x = lay(n / SR + .5, (spray * (jets + .02), .9, 0), (fs(800865, *[(0, .62), (1.78, 2.45)][i % 2]), .7, 0))
	for k in range(1, 4):   # what comes down between the beats
		x = x[:] + lay(len(x) / SR, (fs(654101, *[(.06, .5), (3.2, 3.7), (4.95, 5.5), (1.42, 2.0)][(i + k) % 4]), .3 * .7 ** k, k * beat + .03))[:len(x)]
	return clean(x)


def throat_gurgle(i):
	"""A throat laid open: it tries to breathe, and the blood breathes instead."""
	return clean(fs(*[(476437, .22, 3.12), (826999, 2.3, 5.45), (868793, 14.0, 16.9), (848177, 10.8, 12.55), (868793, 7.1, 9.0)][i % 5], a=.01, r=.15))


def lung_choke(i):
	"""A shot lung: what is in it comes up, coughed and choked on."""
	return clean(fs(*[(171396, .5, 1.95), (848177, 4.1, 5.6), (171396, 10.25, 11.75), (194720, 1.33, 3.75), (848177, 5.7, 7.75)][i % 5], a=.008, r=.12))


def agonal_gasp(i):
	"""Agonal breathing: the brain is starved and only the stem still pulls. One gasp, jaw open, that no one is there to
	take. The game leaves long gaps between them, longer each time."""
	at = [15.02, 6.32, 8.28, 2.24, 21.88, 4.2][i % 6]
	x = fs(718904, at, at + 1.35, a=.01, r=.35)
	return clean(bend(x, [(0, [.92, .86, .95, .9, .84, .97][i % 6]), (1, .88)]))


def death_rattle(i):
	"""The last breath: long and slack, with what is in the throat rattling in it, until there is none."""
	return clean(fs(*[(147078, 4.3, 8.3), (516766, 0, 2.6), (843573, .02, 3.1), (798649, .5, 3.4)][i % 4], a=.02, r=.5))


def stifled_moan(i):
	"""One of the living, badly hurt, trying not to be heard."""
	g = rng(i + 150)
	v = take("Human_amb/" + ["Scream Male 60.wav", "Scream Male 62.wav", "Scream Male 59.wav", "Scream Male 61.wav"][i % 4], .15, 1.3, a=.08, r=.3)
	v = bend(v, [(0, .62), (.4, .68), (1, .5)])
	v = straight(lambda y: lp(y, 900, 3), v)   # the mouth is shut
	n = len(v)
	br = air(.5, [(0, "e"), (1, "u")]) * env_shape(N(.5), .05, .4)
	return finish(lay(n / SR + .4, (v * env_shape(n, .1, .7) * flutter(n, 5.5, .25), 1, 0), (br, .16, n / SR - .1)), .35, .08, drive=1.3, lo=90, hi=3500)


def limp_drop(i):
	"""Dead weight: no cry and no hands put out. Knees, trunk, then the head."""
	g = rng(i + 160)
	a = take(B + ["Impact Body Fall 2.wav", "Impact Body Fall 3.wav", "Impact Body Fall 1.wav", "Body Fall 23.wav"][i % 4], *([(0.1, .7)] * 3 + [(.6, 1.2)])[i % 4], r=.2)
	b = take(B + "Soldier Head and Body Fall to Ground.wav", 2.72, 3.15, r=.15)
	c = take(B + "Body Fall Heavy 7.wav", .18, .7, r=.2)
	x = lay(1.2, (bend(c, [(0, 1.1), (1, 1.0)]), .4, 0), (bend(a, [(0, .85), (1, .8)]), 1, .11), (bend(b, [(0, 1.0), (1, .9)]), .45, g.uniform(.2, .27)), (cloth(g), .3, .08))
	return finish(x, .35, .08, drive=1.6, lo=45, hi=8000)


def sac_burst(i):
	"""A sac of bile or a fire gland struck: it bursts, and runs out."""
	pop = [fs(641046, 0, 1.1, r=.3), fs(521958, 0, 1.25, r=.3), fs(447929, 0, 1.3, r=.3)][i % 3]
	run = [fs(500736, .44, 2.9, r=.6), fs(344904, 0, 2.1, r=.5), fs(500736, .8, 2.6, r=.6)][i % 3]
	return clean(lay(2.7, (pop, 1, 0), (bend(run, [(0, .9), (1, .8)]), .6, .06)))


def beast_labour(i):
	"""A wounded animal's breath as it runs or lies: hard, from a big chest, with a catch in it."""
	g = rng(i + 180)
	h = take("Horse/Horse Breath Heavy.wav", *[(.05, .55), (.95, 1.75), (.95, 1.75)][i % 3], a=.03, r=.12)
	sp = [1.0, .85, 1.15][i % 3]
	h = bend(h, [(0, sp), (1, sp * .85)])
	b = bubbles(len(h) / SR, 24, 250, 800)[:len(h)]
	h2 = bend(h, [(0, .9), (1, .8)])
	return finish(lay(len(h) / SR + len(h2) / SR + .35, (h, .9, 0), (b, .2, .05), (h2, .6, len(h) / SR + .12)), .3, .06, drive=1.4, lo=70, hi=7000)


def great_labour(i):
	"""A big form failing: the same breath from a chest the size of a cart."""
	g = rng(i + 190)
	h = take("Horse/Horse Breath Heavy.wav", *[(.95, 1.75), (.05, .55), (.95, 1.75)][i % 3], a=.05, r=.15)
	sp = g.uniform(.42, .5)
	h = bend(h, [(0, sp), (1, sp * .85)])
	d = len(h) / SR
	th = M.throat(d, g.uniform(40, 50), 34, [(0, "o"), (1, "u")], scale=.55, rough=.9)
	x = mix((h, 1, 0), (th, .5, 0))
	return finish(x * env_shape(len(x), .1, .6), .6, .14, drive=1.8, lo=35, hi=4500)


FAMILIES = {   # name: (maker, takes, loudness of its loudest 300 ms)
	"wound_bind": (wound_bind, 3, -20.0), "wound_strap": (wound_strap, 3, -19.0), "wound_pack": (wound_pack, 3, -19.0),
	"wound_splint": (wound_splint, 3, -18.0), "wound_seal": (wound_seal, 2, -19.0), "wound_done": (wound_done, 2, -19.0),
	"bone_break": (bone_break, 3, -11.0), "hurt_breath": (hurt_breath, 4, -20.0),
	"bone_snap": (bone_snap, 5, -12.0), "skull_hit": (skull_hit, 3, -11.0), "artery_spurt": (artery_spurt, 3, -18.0),
	"throat_gurgle": (throat_gurgle, 5, -14.0), "lung_choke": (lung_choke, 5, -14.0), "agonal_gasp": (agonal_gasp, 6, -14.0),
	"death_rattle": (death_rattle, 4, -16.0), "stifled_moan": (stifled_moan, 4, -16.0), "limp_drop": (limp_drop, 4, -12.0),
	"sac_burst": (sac_burst, 3, -12.0), "beast_labour": (beast_labour, 3, -15.0), "great_labour": (great_labour, 3, -13.0),
}


def main():
	only = set(sys.argv[2:])
	out = OUT_DIR or M.OUT
	os.makedirs(out, exist_ok=True)
	for fam, (fn, takes, level) in FAMILIES.items():
		if only and fam not in only:
			continue
		for i in range(takes):
			x = K.to_stereo(fn(i))
			pad = np.zeros((N(.3), 2))
			x = K.trim(hp(np.concatenate([pad, x, pad]), 25)[N(.3):], -55)
			for _ in range(3):
				x = K.match(x, level)
			name = "%s_%d" % (fam, i + 1)
			K.save(out, name, x, ogg=True)
			print(f"{name:18s} {len(x) / SR:5.2f}s {K.loudness(x):6.1f} dB  peak {20 * np.log10(np.max(np.abs(x)) + 1e-9):5.1f}")


if __name__ == "__main__":
	main()
