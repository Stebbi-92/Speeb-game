"""Makes the Rust Dunes' sound bed: sand hissing over sand in the wind (assets/audio/amb_sand.ogg).

Run: python3 tools/make_sand_bed.py
Made in code, no recording: two channels of noise, each shaped to the dry high hiss of blown grains and a
soft low rush under it, swelling in slow gusts that differ left and right. 48 seconds, looping without a seam
(the gusts and the noise both wrap). Heard in the Rust Dunes as hard as the wind blows (world/wasteland.gd).
"""
import os, subprocess
import numpy as np

SR = 44100
SECS = 48
N = SR * SECS
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "amb_sand.ogg")
rng = np.random.default_rng(1771)


def band(n, lo, hi, tilt=0.0):
	"""Noise of exactly n samples with only lo..hi Hz in it, made in the frequency domain so it wraps round."""
	spec = rng.normal(size=n // 2 + 1) + 1j * rng.normal(size=n // 2 + 1)
	f = np.fft.rfftfreq(n, 1.0 / SR)
	shape = np.clip((f - lo * 0.7) / (lo * 0.3 + 1e-9), 0, 1) * np.clip((hi * 1.4 - f) / (hi * 0.4), 0, 1)
	shape *= np.where(f > 1, (np.maximum(f, 1.0) / max(lo, 1.0)) ** tilt, 0.0)
	x = np.fft.irfft(spec * shape, n)
	return x / (np.abs(x).max() + 1e-9)


def gusts(n, seed):
	"""A slow swell, 0.25 to 1, made of a few whole cycles over the loop so it wraps."""
	r = np.random.default_rng(seed)
	t = np.arange(n) / n
	g = np.zeros(n)
	for cyc in (2, 3, 5, 7, 11):
		g += r.uniform(0.4, 1.0) / cyc ** 0.6 * np.sin(2 * np.pi * cyc * t + r.uniform(0, 2 * np.pi))
	g = (g - g.min()) / (g.max() - g.min())
	return 0.25 + 0.75 * g ** 1.6


chans = []
for c in range(2):
	g = gusts(N, 40 + c)
	hiss = band(N, 2500, 9000, -0.6)
	# The grains come in fizzing runs, not a flat hiss: a fast flutter laid on the gusts
	flutter = 0.6 + 0.4 * np.abs(band(N, 3, 18))
	rush = band(N, 120, 900, -1.0)
	x = hiss * g * flutter * 0.55 + rush * (0.3 + 0.7 * g) * 0.35
	chans.append(x)
mix = np.stack(chans, 1)
mix = mix / np.abs(mix).max() * 0.27   # sits with the forest and night beds (about -29 dB on the mean)
pcm = (mix * 32767).astype("<i2").tobytes()
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
	"-c:a", "libvorbis", "-q:a", "3", OUT], input=pcm, check=True)
print("amb_sand", os.path.getsize(OUT))
