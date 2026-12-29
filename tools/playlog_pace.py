"""Reads the local playtest logs (user://playtest/*.log, see world/playlog.gd) and prints the foes' pace: when each
new form was first slain, how full the bestiary was by each hour of play, and where the pilgrim fell, by land, danger
and fires lit. Use it beside debug_foecurve (tools/test.sh foecurve) to see whether the curve the check models is the
one a player meets.

Run: python3 tools/playlog_pace.py [log or folder ...]
  (with nothing given it reads the game's own playtest folder for this user: on Linux
  ~/.local/share/godot/app_userdata/Brelm: The Hermit of Nine Visions/playtest, on Windows %APPDATA%/Godot/app_userdata/Brelm: The Hermit of Nine Visions/playtest)
"""
import glob, os, re, sys
from collections import Counter, defaultdict

LINE = re.compile(r"^\[(\d+):(\d\d):(\d\d)\] (.*)$")
WHERE = re.compile(r"\[land=(\w+) danger=(\d) fires=(\d+)\]")
FIRST = re.compile(r"First (.+?) slain \((\d+) of (\d+) known\)")


def default_dirs():
	home = os.path.expanduser("~")
	return [os.path.join(home, ".local/share/godot/app_userdata/Brelm: The Hermit of Nine Visions/playtest"),
		os.path.join(os.environ.get("APPDATA", ""), "Godot/app_userdata/Brelm: The Hermit of Nine Visions/playtest")]


def logs(args):
	out = []
	for a in args or default_dirs():
		out += sorted(glob.glob(os.path.join(a, "*.log"))) if os.path.isdir(a) else ([a] if os.path.exists(a) else [])
	return out


def main():
	files = logs(sys.argv[1:])
	if not files:
		print("No playtest logs found.")
		return
	offset = 0.0   # sittings follow one another: hours are counted across them
	firsts = []
	falls = Counter()
	by_hour = {}
	for f in files:
		last = 0.0
		for line in open(f, encoding="utf-8", errors="replace"):
			m = LINE.match(line.strip())
			if not m:
				continue
			t = offset + int(m.group(1)) + int(m.group(2)) / 60 + int(m.group(3)) / 3600
			last = t
			what = m.group(4)
			w = WHERE.search(what)
			fm = FIRST.search(what)
			if fm:
				firsts.append((t, fm.group(1), int(fm.group(2)), int(fm.group(3)), w.groups() if w else ("?", "?", "?")))
				by_hour[int(t)] = (int(fm.group(2)), int(fm.group(3)))
			elif what.startswith("Fell:") and w:
				falls[w.groups()] += 1
		offset = last
	print("First kills (hours, form, known, where):")
	for t, name, n, total, (land, d, fires) in firsts:
		print(f"  {t:6.2f} h  {name:26s} {n:3d}/{total:<3d} ({100 * n / total:3.0f}%)  {land} danger {d}, {fires} fires")
	print("\nThe bestiary by the hour:")
	for h in sorted(by_hour):
		n, total = by_hour[h]
		print(f"  hour {h + 1:3d}: {n:3d}/{total} ({100 * n / total:3.0f}%)")
	print("\nFalls (land, danger, fires):")
	for (land, d, fires), n in sorted(falls.items(), key=lambda x: (-x[1], x[0])):
		print(f"  {n:3d}  {land} danger {d}, {fires} fires")


if __name__ == "__main__":
	main()
