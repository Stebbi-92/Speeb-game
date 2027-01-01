#!/usr/bin/env python3
"""Bakes only the suppressed own-shot takes (gs_<gun>_supp_1..2) and their rows in scripts/gun_sim.gd: the take's
reference (REF), the gun's "supp" level and its heavy_suppressor dB. The rest of the table is left as
tools/bake_gunsynth.py last wrote it. For a change to the can alone (0.53: a supersonic rifle's bullet heard
back off the ground, and the blast less dull). Run from the repository root: python3 tools/bake_supp.py [gun ...]
"""
import os
import re
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import bake_gunsynth as B  # noqa: E402
import gunsynth as G  # noqa: E402


def main():
	guns = sys.argv[1:] or B.GUNS
	src = open(B.OUT_GD).read()
	for g in guns:
		Lk = []
		for k in range(2):
			x, L = B.own(g, 21 + k, device="suppressor")
			B.write(x, "gs_%s_supp_%d" % (g, k + 1))
			Lk.append(L)
		L_own = float(re.search(r'"%s": \{"ear": ([0-9.]+)' % g, src).group(1))
		ref = round(B.heard(float(np.mean(Lk))) - G.FS_EAR, 2)
		supp = round(float(np.mean(Lk)), 1)
		_, info, _ = G.render(g, device="heavy_suppressor", dur=0.4, brass=False)
		heavy = round(info["peak_db"] - L_own, 1)
		src = re.sub(r'("gs_%s_supp": )-?[0-9.]+' % g, lambda m: m.group(1) + "%.2f" % ref, src)
		src = re.sub(r'("%s": \{"ear": [0-9.]+, "brake": [0-9.]+, "supp": )[0-9.]+' % g, lambda m: m.group(1) + "%.1f" % supp, src)
		i = src.index('"%s": {"ear"' % g)
		j = src.index('"heavy_suppressor": ', i)
		e = src.index("}", j)
		src = src[:j] + '"heavy_suppressor": %.1f' % heavy + src[e:]
		print(g, "supp", supp, "ref", ref, "heavy", heavy, flush=True)
	open(B.OUT_GD, "w").write(src)


if __name__ == "__main__":
	main()
