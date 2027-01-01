#!/usr/bin/env python3
"""Pictures drawn on things in the world are held on the graphics card compressed, with mipmaps (0.53, 4 GB cards).

Godot marks a picture for VRAM compression only when the editor sees it drawn in 3D ("detect_3d"); pictures read out
of a .glb, or handed to a material in code, were never seen there, so they sat on the card as raw RGBA8: four bytes a
pixel, about 0.8 GB of gun, foe, mount and prop pictures. Compressed (BC1/BC3, BC5 for normal maps) they take a quarter
to an eighth of that, and mipmaps stop far pictures shimmering and let the card read less.

  python3 tools/vram_textures.py          set the 3D pictures below to VRAM compressed with mipmaps (then reimport)
  python3 tools/vram_textures.py --check  print one VRAMTEX line: how many 3D pictures are still raw, and the estimate
                                          of all pictures' card memory before and after, in MB

Only the folders in DIRS are touched: the menus' pictures, emoji, icons, loading screens and blood stay lossless.
"""
import glob
import os
import re
import struct
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DIRS = [
	"assets/models/**/",          # pictures out of every .glb: guns, foes, mounts, hands, isles, airships, builds
	"assets/textures/props/",     # the drawn props' wood, stone, cloth (PBR sets, had no mipmaps)
	"assets/textures/towns/rugs/",
	"assets/textures/vessels/",
	"assets/textures/ground/",
]
NORMAL = re.compile(r"(_normal|_nrm|_n)\.(png|jpg|jpeg|webp)$", re.I)


def size(path):
	try:
		with open(path, "rb") as f:
			head = f.read(32)
		if head[:8] == b"\x89PNG\r\n\x1a\n":
			return struct.unpack(">II", head[16:24])
		with open(path, "rb") as f:   # JPEG: walk to the first frame marker
			data = f.read()
		i = 2
		while i < len(data):
			if data[i] != 0xFF:
				i += 1
				continue
			m = data[i + 1]
			if m in (0xC0, 0xC1, 0xC2):
				h, w = struct.unpack(">HH", data[i + 5:i + 9])
				return w, h
			i += 2 + struct.unpack(">H", data[i + 2:i + 4])[0]
	except Exception:
		pass
	return 0, 0


def card_bytes(w, h, mode, mips, normal):
	"""What Godot puts on the card for one picture: RGBA8 raw (modes 0, 1), BC1/BC3 (about 0.75 byte a pixel as an
	average of the two), BC5 for a normal map (1 byte); a third more with mipmaps."""
	bpp = 4.0 if mode in (0, 1) else (1.0 if normal else 0.75)
	return w * h * bpp * (4.0 / 3.0 if mips else 1.0)


def targets():
	seen = set()
	for d in DIRS:
		for imp in glob.glob(os.path.join(ROOT, d, "*.import"), recursive=True):
			if imp in seen:
				continue
			seen.add(imp)
			t = open(imp, encoding="utf-8").read()
			if 'importer="texture"' in t:
				yield imp, t


def main():
	check = "--check" in sys.argv
	raw = changed = 0
	before = after = 0.0
	for imp, t in targets():
		src = imp[:-len(".import")]
		w, h = size(src)
		mode = int(re.search(r"compress/mode=(\d)", t).group(1))
		mips = "mipmaps/generate=true" in t
		normal = bool(NORMAL.search(src)) or "compress/normal_map=1" in t
		before += card_bytes(w, h, mode, mips, normal)
		after += card_bytes(w, h, 2, True, normal)
		if mode == 2 and mips:
			continue
		raw += 1
		if check:
			continue
		t = re.sub(r"compress/mode=\d", "compress/mode=2", t)
		t = t.replace("mipmaps/generate=false", "mipmaps/generate=true")
		if normal:
			t = re.sub(r"compress/normal_map=\d", "compress/normal_map=1", t)
		t = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", t)
		t = t.replace('"vram_texture": false', '"vram_texture": true')
		open(imp, "w", encoding="utf-8", newline="\n").write(t)
		changed += 1
	if check:
		print("VRAMTEX raw=%d now_mb=%d compressed_mb=%d ok=%s" % (raw, before / 2**20, after / 2**20, str(raw == 0).lower()))
	else:
		print("VRAMTEX set %d pictures to VRAM compressed with mipmaps; card memory of these pictures %d MB -> %d MB" % (changed, before / 2**20, after / 2**20))


if __name__ == "__main__":
	main()
