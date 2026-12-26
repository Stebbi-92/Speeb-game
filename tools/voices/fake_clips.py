"""Fills assets/voice with stand-in clips the size of a stage's recordings, to test a release with them
(tools/update_test.sh, CASES=voices): fake.v<k>/<clip id of "line <n>">.ogg, noise of about 4 s each.
  python3 tools/voices/fake_clips.py [VOICES [LINES]]    (default 60 x 55: about 135 MB, like stage 1)
  python3 tools/voices/fake_clips.py clean
"""
import hashlib, os, shutil, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VOICE = os.path.join(ROOT, "assets", "voice")


def clip_id(voice, text):
	return hashlib.md5(("%s\n%s" % (voice, text)).encode("utf-8")).hexdigest()[:16]


def main():
	if sys.argv[1:2] == ["clean"]:
		for d in os.listdir(VOICE):
			if d.startswith("fake.v"):
				shutil.rmtree(os.path.join(VOICE, d))
		return
	import numpy as np, soundfile as sf
	nv = int(sys.argv[1]) if len(sys.argv) > 1 else 60
	nl = int(sys.argv[2]) if len(sys.argv) > 2 else 55
	tmp = os.path.join(VOICE, "_fake.ogg")
	x = (np.random.default_rng(1).standard_normal(48000 * 4) * 0.1).astype("float32")
	sf.write(tmp, x, 48000, format="OGG", subtype="VORBIS")
	for k in range(nv):
		d = os.path.join(VOICE, "fake.v%d" % k)
		os.makedirs(d, exist_ok=True)
		for n in range(nl):
			shutil.copyfile(tmp, os.path.join(d, clip_id("fake.v%d" % k, "line %d" % n) + ".ogg"))
	os.remove(tmp)
	print("%d clips in %d voices" % (nv * nl, nv))


main()
