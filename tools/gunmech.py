"""The guns' mechanisms by physical modelling: what a slide, bolt, carrier, op-rod, buffer and spring sound like as
they cycle, for tools/gunsynth.py.

Each moving part strikes another. The strike is a Hertzian contact (a force pulse whose length is set by how
hard the two parts are: tens of microseconds steel on steel, milliseconds into a polymer buffer), often with a
few micro-bounces. The force rings the struck parts' modes: a steel bolt or slide is a free-free bar
(its bending modes from beam theory), a receiver or frame is a plate or shell (dense modes, damped by the hands
and the shoulder), a brass case a thin tube. Sliding parts scrape (rough-surface noise through the same
modes). Springs carry dispersive waves, heard as falling chirps, round and round. All of it is worked in a
normalised force and scaled by the caller to dB at the ear.

Modal synthesis and contact excitation after van den Doel, Kry and Pai, "FoleyAutomatic" (SIGGRAPH 2001);
spring dispersion after Valimaki, Parker and Abel, "Parametric spring reverberation effect" (JAES 2010).
"""
import numpy as np

SR = 48000
E_STEEL, RHO_STEEL = 200e9, 7850.0
E_AL, RHO_AL = 70e9, 2700.0
E_BRASS, RHO_BRASS = 100e9, 8500.0
BETA_L = [4.730, 7.853, 10.996, 14.137, 17.279, 20.420]   # free-free beam roots


def bar_modes(length, k_gyr, E=E_STEEL, rho=RHO_STEEL):
	"""Bending modes of a free-free bar (Hz): f_n = (beta_n L)^2 / (2 pi L^2) * k * sqrt(E / rho)."""
	c = k_gyr * np.sqrt(E / rho)
	return [b * b / (2 * np.pi * length * length) * c for b in BETA_L]


def shell_modes(f_lo, f_hi, n, rng):
	"""A receiver, frame or slide's shell: many modes, about evenly spread in frequency (a plate's modal density
	is flat), a little clustered as a real part is."""
	f = np.sort(rng.uniform(f_lo, f_hi, n))
	return f * rng.uniform(0.98, 1.02, n)


class Bank:
	"""A set of modes: frequencies, how fast each dies (T60 at 1 kHz, falling as f^-0.5 to f^-1 for damping by
	the hands and the material), and gains."""

	def __init__(self, freqs, t60_1k, gains=None, slope=0.6, rng=None):
		rng = rng or np.random.default_rng(0)
		self.f = np.asarray(freqs, float)
		self.t60 = t60_1k * (1000.0 / self.f) ** slope
		g = np.ones(len(self.f)) if gains is None else np.asarray(gains, float)
		self.g = g * rng.uniform(0.6, 1.0, len(self.f)) * rng.choice([-1, 1], len(self.f))
		self.ph = rng.uniform(0, 2 * np.pi, len(self.f))

	def ir(self, dur=None):
		dur = dur or min(0.6, float(np.max(self.t60)) * 1.2)
		t = np.arange(int(dur * SR)) / SR
		y = np.zeros(len(t))
		for f, t60, g, ph in zip(self.f, self.t60, self.g, self.ph):
			if f >= SR * 0.45:
				continue
			y += g * np.exp(-6.91 * t / t60) * np.sin(2 * np.pi * f * t + ph * 0.0)
		return y


def conv(x, h):
	n = len(x) + len(h) - 1
	N = 1 << int(np.ceil(np.log2(max(n, 2))))
	return np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(h, N), N)[:n]


def hertz(tau):
	"""One Hertzian contact force pulse, tau long: sin^1.5 (the force of two elastic bodies pressed together)."""
	n = max(int(tau * SR), 2)
	t = (np.arange(n) + 0.5) / n
	return np.sin(np.pi * t) ** 1.5


def strike(tau, bounces, rng):
	"""A strike and its micro-bounces: smaller, quicker contacts over the next few milliseconds."""
	f = np.zeros(int(SR * 0.02))
	f[:len(hertz(tau))] += hertz(tau)
	t = 0.0
	a = 1.0
	for _ in range(bounces):
		t += rng.uniform(0.0004, 0.0018) * a
		a *= rng.uniform(0.25, 0.5)
		h = hertz(tau * rng.uniform(0.6, 0.9)) * a
		i = int(t * SR)
		f[i:i + len(h)] += h[:len(f) - i]
	return f


def scrape(dur, rng, rough=0.6, speed_curve=None):
	"""Rough surfaces sliding: noise with a 1/f^rough spectrum, its level following the speed."""
	n = int(dur * SR)
	X = np.fft.rfft(rng.standard_normal(n))
	f = np.fft.rfftfreq(n, 1 / SR)
	X /= np.maximum(f, 50.0) ** (rough / 2)
	x = np.fft.irfft(X, n)
	t = np.linspace(0, 1, n)
	v = speed_curve(t) if speed_curve else np.sin(np.pi * t) ** 0.7
	x = x * v
	return x / max(np.max(np.abs(x)), 1e-9)


def spring(rng, coils=1.0, f_top=5000.0, rt=0.04, length=0.025):
	"""A coil spring struck: its waves disperse (highs travel first), so each trip along it is a falling chirp,
	and it rings back and forth a few times. An allpass cascade's response, worked in frequency."""
	n = int(SR * (rt * 3 + 0.02))
	N = 1 << int(np.ceil(np.log2(n * 2)))
	w = 2 * np.pi * np.fft.rfftfreq(N, 1 / SR) / SR
	a = 0.62
	z1 = np.exp(-1j * w)
	ap = (a + z1) / (1 + a * z1)
	K = int(60 * coils)
	H = np.zeros_like(z1)
	trip = length * 2 / 1.0  # seconds a round trip takes, scaled below
	for k in range(6):
		d = (k + 1) * rng.uniform(0.85, 1.15) * 0.006 * coils
		H += (0.55 ** k) * ap ** (K * (k + 1)) * np.exp(-1j * w * d * SR)
	f = np.fft.rfftfreq(N, 1 / SR)
	H *= 1 / np.sqrt(1 + (f / f_top) ** 4) * (1 - np.exp(-f / 200.0))
	y = np.fft.irfft(H, N)[:n]
	t = np.arange(n) / SR
	y *= np.exp(-6.91 * t / (rt * 3))
	return y / max(np.max(np.abs(y)), 1e-9)


def place(buf, x, at, g=1.0):
	i = int(at * SR)
	if i >= len(buf) or i < 0:
		return
	m = min(len(x), len(buf) - i)
	buf[i:i + m] += x[:m] * g


# ------------------------------------------------------------------ the guns' parts

def parts(gun, rng):
	"""The struck parts of a gun, as modal banks."""
	p = {}
	if gun in ("pistol", "pistol9"):
		# a G17: steel slide (a box about 186 x 25 x 22 mm), polymer frame (heavily damped), steel barrel lug
		p["slide"] = Bank(bar_modes(0.186, 0.0075) + list(shell_modes(2500, 14000, 22, rng)), 0.05, rng=rng)
		p["frame"] = Bank(shell_modes(500, 4500, 14, rng), 0.012, slope=0.3, rng=rng)
		p["barrel"] = Bank(bar_modes(0.114, 0.0055), 0.09, rng=rng)
	elif gun == "smg":
		# an MP5: stamped steel receiver tube, bolt carrier, rollers
		p["bolt"] = Bank(bar_modes(0.14, 0.008) + list(shell_modes(3000, 13000, 16, rng)), 0.05, rng=rng)
		p["receiver"] = Bank(shell_modes(700, 12000, 40, rng), 0.06, rng=rng)
	elif gun in ("machine_gun",):
		# an HK416: aluminium receivers, steel bolt carrier group, buffer with tungsten weights
		p["carrier"] = Bank(bar_modes(0.18, 0.0072) + list(shell_modes(3500, 15000, 18, rng)), 0.06, rng=rng)
		p["receiver"] = Bank(shell_modes(800, 14000, 48, rng), 0.07, rng=rng)
		p["buffer"] = Bank(shell_modes(1800, 9000, 10, rng), 0.03, rng=rng)
	elif gun in ("carbine", "lmg"):
		# an M14 / M60: long steel op-rod, steel receiver, wood or polymer furniture
		p["oprod"] = Bank(bar_modes(0.40, 0.0035) + list(shell_modes(2000, 12000, 14, rng)), 0.08, rng=rng)
		p["receiver"] = Bank(shell_modes(500, 12000, 44, rng), 0.06, rng=rng)
		p["bolt"] = Bank(bar_modes(0.09, 0.006), 0.05, rng=rng)
	elif gun == "autoshotgun":
		p["bolt"] = Bank(bar_modes(0.12, 0.008) + list(shell_modes(2500, 12000, 14, rng)), 0.05, rng=rng)
		p["receiver"] = Bank(shell_modes(500, 11000, 40, rng), 0.06, rng=rng)
	return p


def mechanism(gun, rng, ground="grass", brass=True):
	"""The cycle after a shot, from the moment the bullet leaves: a list of what strikes what and when, rendered
	into one normalised signal (peak 1), and the brass's fall (its own signal, quiet, for the world line)."""
	P = parts(gun, rng)
	out = np.zeros(int(SR * 0.2))
	irs = {k: b.ir() for k, b in P.items()}

	def hit(t, part, tau, g, bounces=2, also=None):
		f = strike(tau, bounces, rng)
		place(out, conv(f, irs[part]), t, g)
		if also:
			place(out, conv(f, irs[also]), t, g * 0.5)

	def slide_noise(t, dur, part, g, rough=0.7):
		place(out, conv(scrape(dur, rng, rough), irs[part][:int(SR * 0.02)]), t, g)

	if gun in ("pistol", "pistol9"):
		hit(0.0012, "barrel", 0.00006, 0.5, 1, "slide")           # the barrel unlocks and drops
		slide_noise(0.0012, 0.0035, "slide", 0.12)                # the slide runs back over the rails
		place(out, spring(rng, 0.7, 4500, 0.02), 0.0015, 0.08)    # the recoil spring compresses
		hit(0.0048, "frame", 0.00012, 1.0, 2, "slide")            # the slide hits its stop on the frame
		slide_noise(0.0055, 0.006, "slide", 0.10, 0.5)            # back forward, stripping a round off the magazine
		hit(0.0108, "slide", 0.00008, 0.5, 1)                     # the round's nose on the feed ramp
		hit(0.0142, "slide", 0.00005, 0.9, 3, "barrel")           # into battery: slide, barrel lugs, locked
	elif gun == "smg":
		hit(0.0008, "bolt", 0.00005, 0.5, 1)                      # rollers cammed in, the carrier flies back
		slide_noise(0.001, 0.008, "receiver", 0.12)
		place(out, spring(rng, 1.4, 4000, 0.04), 0.002, 0.10)
		hit(0.0095, "receiver", 0.0002, 1.0, 2, "bolt")           # the bolt hits the buffer in the stock
		slide_noise(0.011, 0.014, "receiver", 0.10, 0.5)
		hit(0.026, "bolt", 0.00005, 0.95, 3, "receiver")          # forward: rollers lock out, the bolt home
	elif gun == "machine_gun":
		hit(0.0010, "carrier", 0.00005, 0.7, 1, "receiver")       # the piston's op-rod strikes the carrier key
		hit(0.0016, "carrier", 0.00004, 0.4, 1)                   # the bolt cams round and unlocks
		slide_noise(0.0018, 0.006, "receiver", 0.14)              # the carrier runs back in the upper
		place(out, spring(rng, 2.2, 3800, 0.06, 0.25), 0.002, 0.16)  # the buffer spring: the famous AR twang
		hit(0.0078, "buffer", 0.0011, 1.0, 0, "receiver")          # the buffer bottoms in its tube (urethane bumper)
		for k in range(4):                                         # and its tungsten weights rattle
			hit(0.0085 + k * rng.uniform(0.0006, 0.0014), "buffer", 0.00004, 0.25 * 0.6 ** k, 0)
		slide_noise(0.0105, 0.016, "receiver", 0.12, 0.5)          # forward, the bolt stripping a round
		hit(0.0215, "carrier", 0.00007, 0.35, 1)                   # the round up the feed ramp
		hit(0.0285, "carrier", 0.00004, 1.0, 3, "receiver")        # the bolt home, cams and locks
	elif gun in ("carbine", "lmg"):
		hit(0.0015, "oprod", 0.00006, 0.8, 1, "receiver")          # the gas kicks the op-rod back
		slide_noise(0.002, 0.012, "receiver", 0.12)
		place(out, spring(rng, 2.6, 3500, 0.07, 0.35), 0.002, 0.14)
		hit(0.012, "receiver", 0.00008, 1.0, 2, "oprod")           # the op-rod hits the receiver's stop
		slide_noise(0.016, 0.03, "receiver", 0.10, 0.5)
		hit(0.046, "bolt", 0.00004, 0.95, 3, "receiver")           # the bolt rolls home and locks
	elif gun == "autoshotgun":
		hit(0.003, "bolt", 0.00006, 0.7, 1, "receiver")
		slide_noise(0.004, 0.012, "receiver", 0.12)
		place(out, spring(rng, 2.0, 3500, 0.06), 0.004, 0.12)
		hit(0.016, "receiver", 0.0002, 1.0, 2, "bolt")
		slide_noise(0.02, 0.02, "receiver", 0.10, 0.5)
		hit(0.042, "bolt", 0.00005, 1.0, 3, "receiver")
	out /= max(np.max(np.abs(out)), 1e-9)
	fall = brass_fall(gun, rng, ground) if brass else None
	return out, fall


CASE = {  # brass length, outer diameter (m)
	"pistol": (0.019, 0.0099), "pistol9": (0.019, 0.0099), "smg": (0.019, 0.0099), "machine_gun": (0.045, 0.0096),
	"carbine": (0.051, 0.0119), "lmg": (0.051, 0.0119), "minigun": (0.051, 0.0119), "autoshotgun": None,
}


def brass_fall(gun, rng, ground):
	"""The spent case hitting the ground about 0.6 s later and bouncing: a thin brass tube's ring, bright on
	stone or concrete, a dull tick in grass or sand."""
	c = CASE.get(gun)
	if c is None:
		return None
	L, D = c
	k = D / 2 / np.sqrt(2) * 0.9                   # a thin tube's radius of gyration
	modes = bar_modes(L, k, E_BRASS, RHO_BRASS) + [5800 * 0.019 / L * rng.uniform(0.9, 1.1)]
	hard = ground in ("concrete", "stone")
	bank = Bank([f for f in modes if f < 20000], 0.5 if hard else 0.03, rng=rng)
	ir = bank.ir(0.6 if hard else 0.06)
	out = np.zeros(int(SR * 1.4))
	t = rng.uniform(0.55, 0.7)
	a = 1.0
	for _ in range(4 if hard else 2):
		f = strike(0.00003 if hard else 0.0004, 1, rng)
		place(out, conv(f, ir), t, a)
		t += rng.uniform(0.08, 0.2) * a
		a *= rng.uniform(0.3, 0.55)
	return out / max(np.max(np.abs(out)), 1e-9)
