"""Makes the pictures liquid is laid with on Brelm's ground and walls (our own, CC0), for scripts/stain.gd.

Run: python3 tools/make_stains.py   (after tools/make_blood.py: it reads that script's splats)
Each stain is a picture (grey to be tinted, alpha its uneven edge) and a relief ("_n", a normal map with green
up the picture): a film swelling at its rim, so wet liquid catches the light along its edge and lies smooth
within, whatever is under it.
  splat_1..4_n   relief for the thrown splashes      pool_1..3     blood gathered under a body
  drip_1..4      a drop or two fallen on a trail      wound_1..3    a hole and the blood run from it
  bile_1..2      a splash of bile, its true edge at EDGE of the picture's half width ("_e" its glow)
  liquid_noise   for world/ground_liquid.gdshader: r broad noise, g fine noise, ba the fine noise's slope
"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "blood")
EDGE = 0.80


def blur(a, r):
	n = max(1, int(r * 3))
	k = np.exp(-0.5 * (np.arange(-n, n + 1) / r) ** 2)
	k /= k.sum()
	for ax in (0, 1):
		p = np.pad(a, [(n, n) if i == ax else (0, 0) for i in (0, 1)], mode="edge")
		a = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), ax, p)
	return a.astype(np.float32)


def noise(rng, n, cells, octaves=3):
	"""Tiling value noise, 0..1, `cells` across."""
	out = np.zeros((n, n), np.float32)
	amp, tot = 1.0, 0.0
	t = np.arange(n) / n
	for _ in range(octaves):
		g = rng.random((cells, cells)).astype(np.float32)
		f = t * cells
		i = f.astype(int) % cells
		j = (i + 1) % cells
		u = f - np.floor(f)
		u = u * u * (3 - 2 * u)
		rows = g[:, i] * (1 - u) + g[:, j] * u
		out += amp * (rows[i, :] * (1 - u)[:, None] + rows[j, :] * u[:, None])
		tot += amp
		amp *= 0.5
		cells *= 2
	return out / tot


def smooth(e0, e1, x):
	t = np.clip((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)


def ring_noise(rng, ang, terms):
	"""A wavering round the edge: [(waves, strength)]"""
	return sum(s * np.sin(ang * w + rng.uniform(0, 2 * np.pi)) for w, s in terms)


def relief(h, k):
	"""A height picture as a normal map: red to the right, green up the picture."""
	gy, gx = np.gradient(h)
	nx, ny = -gx * k, gy * k
	l = np.sqrt(nx * nx + ny * ny + 1.0)
	return np.dstack([nx / l * 0.5 + 0.5, ny / l * 0.5 + 0.5, 1.0 / l * 0.5 + 0.5])


def save(name, v, a, h, k):
	v = np.clip(v, 0, 1)
	if v.ndim == 2:
		v = np.dstack([v, v, v])
	rgba = np.dstack([v, np.clip(a, 0, 1)])
	Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"))
	save_n(name, h, k)


def save_n(name, h, k):
	im = Image.fromarray((np.clip(relief(h, k), 0, 1) * 255).astype(np.uint8), "RGB")
	if im.width > 256:   # the relief is soft: half the size does, and the decals' shared sheet stays small
		im = im.resize((256, 256), Image.BOX)
	im.save(os.path.join(OUT, name + "_n.png"))


def film(a, n):
	"""The thickness of a film whose cover is `a`: a swollen rim, near level within."""
	return blur(a, n / 256.0) * 0.6 + blur(a, n / 64.0) * 0.4


def splat_relief(i):
	im = Image.open(os.path.join(OUT, "splat_%d.png" % i))
	a = np.asarray(im, np.float32)[:, :, 3] / 255.0
	n = a.shape[0]
	save_n("splat_%d" % i, film(a, n) * (0.9 + 0.1 * noise(np.random.default_rng(i), n, 16)), n / 42.0)


def drops(a, rng, xx, yy, n, count, r_lo, r_hi, dist):
	for _ in range(count):
		ang = rng.uniform(0, 2 * np.pi)
		d = n * 0.5 * dist(rng)
		r = n * rng.uniform(r_lo, r_hi)
		px, py = n / 2 + np.cos(ang) * d, n / 2 + np.sin(ang) * d
		if min(px, py) - r < 2 or max(px, py) + r > n - 2:
			continue
		a = np.maximum(a, np.clip((r - np.hypot(xx - px, yy - py)) / 1.2 + 0.5, 0, 1))
	return a


def grid(n):
	yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
	return xx, yy, np.hypot(xx - n / 2, yy - n / 2) / (n / 2), np.arctan2(yy - n / 2, xx - n / 2)


def pool(i):
	rng = np.random.default_rng(100 + i)
	n = 512
	xx, yy, d, ang = grid(n)
	nz = noise(rng, n, 5, 4)
	edge = 0.72 + ring_noise(rng, ang, [(2, .05), (3, .05), (5, .03), (8, .015)]) + (nz - 0.5) * 0.36
	inside = edge - d
	a = smooth(-0.004, 0.014, inside)
	a = drops(a, rng, xx, yy, n, 14, 0.004, 0.018, lambda r: r.uniform(0.8, 0.96))
	deep = smooth(0.0, 0.12, inside)
	v = 0.8 - 0.36 * deep + (noise(rng, n, 24, 2) - 0.5) * 0.1
	v = v - 0.22 * np.exp(-((inside - 0.012) / 0.012) ** 2)
	save("pool_%d" % i, v, a * (0.86 + 0.13 * deep), film(a, n) + nz * 0.05, n / 36.0)


def drip(i):
	rng = np.random.default_rng(200 + i)
	n = 128
	xx, yy, d, ang = grid(n)
	r = rng.uniform(0.34, 0.46)
	edge = r + ring_noise(rng, ang, [(3, .03), (5, .025), (11, .02), (17, .02)])
	a = smooth(-0.02, 0.03, edge - d)
	# the crown a fallen drop throws: short spikes, then specks
	for _ in range(rng.integers(5, 10)):
		t = rng.uniform(0, 2 * np.pi)
		da = np.abs(np.angle(np.exp(1j * (ang - t))))
		l = r * rng.uniform(1.2, 1.6)
		a = np.maximum(a, smooth(-0.02, 0.02, 0.05 * (1 - d / l) - da * d) * (d < l))
	a = drops(a, rng, xx, yy, n, rng.integers(4, 9), 0.008, 0.03, lambda q: q.uniform(r + 0.12, 0.92))
	if i % 2 == 0:   # a second drop beside it
		t = rng.uniform(0, 2 * np.pi)
		px, py = n / 2 + np.cos(t) * n * 0.3, n / 2 + np.sin(t) * n * 0.3
		a = np.maximum(a, np.clip(n * 0.09 - np.hypot(xx - px, yy - py) + 0.5, 0, 1))
	v = 0.98 - 0.45 * blur(a, 5.0) * a
	save("drip_%d" % i, v, a * 0.96, film(a, n), n / 34.0)


def wound(i):
	rng = np.random.default_rng(300 + i)
	n = 128
	xx, yy, d, ang = grid(n)
	cy = n * 0.36   # the hole sits high; its blood runs down the picture
	dh = np.hypot(xx - n / 2, yy - cy) / (n / 2)
	ah = np.arctan2(yy - cy, xx - n / 2)
	hole = 0.13 + ring_noise(rng, ah, [(3, .02), (5, .02), (9, .012)])
	wet = 0.27 + ring_noise(rng, ah, [(2, .03), (5, .04), (9, .03), (13, .02)])
	a = smooth(-0.03, 0.05, wet - dh)
	for _ in range(rng.integers(3, 6)):   # the runs
		x0 = n / 2 + rng.uniform(-0.09, 0.09) * n
		end = rng.uniform(0.6, 0.93) * n
		w = rng.uniform(0.012, 0.03) * n
		x = x0 + np.sin(yy / n * rng.uniform(5, 11) + rng.uniform(0, 6)) * n * 0.012
		on = (yy > cy) & (yy < end)
		a = np.maximum(a, np.clip(w * (1.1 - 0.5 * (yy - cy) / (end - cy)) - np.abs(xx - x) + 0.5, 0, 1) * on)
		a = np.maximum(a, np.clip(w * 1.35 - np.hypot(xx - x, yy - end) + 0.5, 0, 1))
	a = np.maximum(a, 0.55 * smooth(-0.1, 0.1, wet + 0.08 - dh) * smooth(0.35, 0.65, noise(rng, n, 9, 2)))
	hk = smooth(-0.02, 0.035, hole - dh)
	torn = np.exp(-((dh - hole - 0.03) / 0.035) ** 2)
	v = np.clip(0.9 - 0.35 * blur(a, 4.0) + 0.3 * torn, 0, 1) * (1 - 0.94 * hk)
	h = film(a, n) + torn * 0.9 - 1.4 * hk
	save("wound_%d" % i, v, np.maximum(a, hk) * 0.98, blur(h, 1.0), n / 70.0)


def bile(i):
	rng = np.random.default_rng(400 + i)
	n = 512
	xx, yy, d, ang = grid(n)
	nz = noise(rng, n, 6, 4)
	# Uneven, but never far from its true edge: what it shows is what it harms
	edge = EDGE * (1.0 + ring_noise(rng, ang, [(3, .02), (7, .02), (12, .02), (19, .016), (31, .012)]) + (nz - 0.5) * 0.2)
	inside = edge - d
	a = smooth(-0.004, 0.012, inside)
	# fingers and flung drops just past the edge
	a = drops(a, rng, xx, yy, n, 46, 0.004, 0.017, lambda r: EDGE * r.uniform(1.0, 1.17))
	deep = smooth(0.0, 0.3, inside + (nz - 0.5) * 0.25)
	curd = noise(rng, n, 11, 3)
	h = film(a, n) * 0.75 + nz * 0.35 + curd * 0.08
	lum = 0.98 - 0.34 * deep + (curd - 0.5) * 0.35
	# froth: small open bubbles, most about the rim
	froth = np.zeros((n, n), np.float32)
	for _ in range(520):
		t = rng.uniform(0, 2 * np.pi)
		q = EDGE * (1 - abs(rng.normal(0, 0.16))) if rng.random() < 0.75 else EDGE * np.sqrt(rng.uniform(0, 0.9))
		px, py = n / 2 + np.cos(t) * q * n / 2, n / 2 + np.sin(t) * q * n / 2
		r = rng.uniform(1.5, 6.0) * (1.6 if rng.random() < 0.1 else 1.0)
		x0, x1, y0, y1 = int(px - r - 3), int(px + r + 4), int(py - r - 3), int(py + r + 4)
		if min(x0, y0) < 0 or max(x1, y1) > n:
			continue
		s = np.s_[y0:y1, x0:x1]
		e = np.hypot(xx[s] - px, yy[s] - py)
		ring = np.exp(-((e - r) / 1.0) ** 2)
		dome = np.sqrt(np.clip(1 - (e / r) ** 2, 0, 1))
		froth[s] = np.maximum(froth[s], ring)
		h[s] += dome * 0.12
	lum = lum + froth * 0.35 * a
	rim = np.exp(-((inside - 0.02) / 0.02) ** 2)
	lum = lum + 0.12 * rim
	# thin, it is yellow; deep, it goes green and dark
	thin, dark = np.array([0.68, 0.64, 0.17]), np.array([0.36, 0.45, 0.1])
	c = thin[None, None] * (1 - deep[..., None]) + dark[None, None] * deep[..., None]
	c = np.clip(c * lum[..., None], 0, 1)
	save("bile_%d" % i, c, a * (0.8 + 0.17 * deep), h, n / 40.0)
	# its faint glow, brightest at the rim: a decal's glow is not cut by its alpha, so it is black outside
	g = c * (a * (0.45 + 0.55 * np.maximum(rim, 1 - deep)))[..., None]
	Image.fromarray((np.clip(g, 0, 1) * 255).astype(np.uint8), "RGB").resize((256, 256), Image.BOX).save(os.path.join(OUT, "bile_%d_e.png" % i))


def liquid_noise():
	rng = np.random.default_rng(9)
	n = 256
	broad = noise(rng, n, 4, 4)
	fine = noise(rng, n, 14, 3)
	broad = (broad - broad.min()) / (broad.max() - broad.min())
	fine = (fine - fine.min()) / (fine.max() - fine.min())
	gx = (np.roll(fine, -1, 1) - np.roll(fine, 1, 1)) * 5.0
	gy = (np.roll(fine, -1, 0) - np.roll(fine, 1, 0)) * 5.0
	out = np.dstack([broad, fine, np.clip(gx * 0.5 + 0.5, 0, 1), np.clip(gy * 0.5 + 0.5, 0, 1)])
	Image.fromarray((out * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "liquid_noise.png"))


for i in range(1, 5):
	splat_relief(i)
	drip(i)
for i in range(1, 4):
	pool(i)
	wound(i)
for i in range(1, 3):
	bile(i)
liquid_noise()
print("done")
