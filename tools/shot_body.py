#!/usr/bin/env python3
"""The shot's body, brought up to where the ear hears it (0.51.1).

A code-made take is written peak-normalised, and a shot is a spike some 20 dB over the body that follows it: played
in the game with its peak at full scale, one's own rifle measured only -22 LUFS at its loudest moment and a beast's
growl 10 m off -30, so a gunshot stood a few dB over a cry where a real ear hears 60 dB and more. The game cannot
play louder than full scale, so the loudness has to come from the body: this brings every part of a shot that is
under its peak up by LIFT of the way (a peak follower, instant on the rise and RELEASE_MS on the fall), at most
MOST_DB, and not what is more than FLOOR_DB down (the silence before a far shot, the very end of a tail). The peak
itself is not touched, so GunSim.REF, which maps a take's peak to its heard level, still holds.

bake_gunsynth.py runs every shot take through body() as it writes it; run this alone to bring up the takes already
in assets/audio (each only once: tools/shot_body.done lists those done):
  python3 tools/shot_body.py
"""
import glob
import os
import subprocess
import sys

import numpy as np

SR = 48000
LIFT = 0.8          ## the share of each dB under the peak given back
MOST_DB = 20.0      ## and never more than this
RELEASE_MS = 15.0   ## how fast the follower lets go
FLOOR_DB = 55.0     ## nothing further under the peak than this is lifted (faded in over the last 10 dB)
DONE = os.path.join(os.path.dirname(__file__), "shot_body.done")   ## the takes already brought up


def body(x, sr=SR):
	"""x: (channels, samples) floats. Returns it with its body brought up, its peak where it was."""
	x = np.atleast_2d(np.asarray(x, dtype=np.float64))
	a = np.max(np.abs(x), 0)
	pk = float(np.max(a))
	if pk <= 0.0:
		return x
	k = np.exp(-1.0 / (sr * RELEASE_MS / 1000.0))
	env = np.empty_like(a)
	e = 0.0
	for i, v in enumerate(a):   # (a peak follower: up at once, down by the release)
		e = v if v > e else e * k
		env[i] = e
	under = 20.0 * np.log10(pk / np.maximum(env, pk * 1e-9))
	g = np.minimum(LIFT * under, MOST_DB)
	g *= np.clip((FLOOR_DB - under) / 10.0, 0.0, 1.0)
	y = x * 10.0 ** (g / 20.0)
	m = float(np.max(np.abs(y)))
	return y * (pk / m) if m > pk else y


def _load(path):
	raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"], capture_output=True, check=True).stdout
	info = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels,sample_rate", "-of", "csv=p=0", path],
		capture_output=True, text=True, check=True).stdout.strip().split(",")
	sr, ch = int(info[0]), int(info[1])
	return np.frombuffer(raw, np.float32).reshape(-1, ch).T, sr


def _save(x, sr, path):
	x = np.ascontiguousarray(np.clip(x, -1, 1).astype(np.float32).T)
	subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(sr), "-ac", str(x.shape[1]), "-i", "-",
		"-c:a", "libvorbis", "-q:a", "6", path], input=x.tobytes(), check=True)


GUNS = ["pistol", "pistol9", "smg", "revolver", "shotgun", "autoshotgun", "hand_cannon", "machine_gun", "carbine", "lmg",
	"minigun", "sniper"]


def is_shot(name):
	"""Whether a take's name (gs_<gun>_N or gs_<gun>_<brake|supp|room|near|far>_N, no .ogg) is a shot's."""
	for g in GUNS:
		if not name.startswith("gs_%s_" % g):
			continue
		parts = name[len("gs_%s_" % g):].split("_")
		if len(parts) == 1 and parts[0].isdigit() or len(parts) == 2 and parts[0] in ["brake", "supp", "room", "near", "far"] and parts[1].isdigit():
			return True
	return False


def mark(names):
	"""Notes takes as brought up (bake_gunsynth.py writes them so)."""
	done = set(open(DONE).read().split()) if os.path.exists(DONE) else set()
	done |= set(names)
	open(DONE, "w").write("\n".join(sorted(done)) + "\n")
	return done


def main():
	root = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
	done = set(open(DONE).read().split()) if os.path.exists(DONE) else set()
	n = 0
	for f in sorted(glob.glob(os.path.join(root, "gs_*.ogg"))):
		name = os.path.basename(f)
		if not is_shot(name[:-4]) or name in done:
			continue
		x, sr = _load(f)
		_save(body(x, sr), sr, f)
		done.add(name)
		n += 1
	done = mark(done)
	print("brought up %d takes (%d done in all)" % (n, len(done)))


if __name__ == "__main__":
	sys.exit(main())
