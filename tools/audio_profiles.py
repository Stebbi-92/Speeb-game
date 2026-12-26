#!/usr/bin/env python3
"""Plays scenes through every audio profile (scripts/audio_profiles.gd) in Godot itself, headless, and keeps what comes
out: the listening set for the profiles, exactly as the game sounds. The scenes are the game's own takes, the world
under them as loud as the game plays it beside the shots.

Run: python3 tools/audio_profiles.py <out folder> [profile ids...]   (GODOT=/path/to/godot)
Writes <scene>_<profile>.mp3 and data.js.
"""
import json
import os
import re
import subprocess
import sys
import tempfile
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gunsynth as G  # noqa: E402

SR = G.SR
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/profiles"
GODOT = os.environ.get("GODOT", "/home/user/godot/Godot_v4.6.3-stable_linux.x86_64")
HERE = os.path.dirname(os.path.abspath(__file__))
AUDIO = os.path.join(HERE, "..", "assets", "audio")
WORLD_DB = -15.0     # as Game.SIM_WORLD_DB


def stereo(name):
	raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(AUDIO, name), "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
	return np.frombuffer(raw, np.float32).astype(float).reshape(-1, 2).T


def lay(out, x, at, db=0.0):
	i = int(at * SR)
	m = min(x.shape[1], out.shape[1] - i)
	if m > 0:
		out[:, i:i + m] += x[:, :m] * 10 ** (db / 20)


SCENES = [
	("pistol", "9 mm pistol, two shots", 3.2, [("gs_pistol9_1", 0.5, 0), ("gs_pistol9_2", 1.0, 0)]),
	("hk", "HK416, a single shot, then a burst", 4.2, [("gs_machine_gun_1", 0.5, 0)] + [("gs_machine_gun_%d" % (1 + k % 3), 1.8 + 0.07 * k, 0) for k in range(8)]),
	("mosin_steel", "Mosin at steel 60 m off: shot, then the hit", 3.2, [("gs_sniper_2", 0.5, 0), ("gs_hit_iron_l_far", 0.77, -24)]),
	("room", "HK416 in a concrete room", 3.2, [("gs_machine_gun_room_1", 0.5, 0), ("gs_machine_gun_room_2", 1.4, 0)]),
	("hits", "Impacts near you: stone, wood, iron, earth", 4.0, [("gs_hit_stone_m_1", 0.4, -16), ("gs_hit_wood_m_1", 1.2, -19), ("gs_hit_iron_m_1", 2.0, -12), ("gs_hit_earth_m_1", 2.9, -24)]),
	("frag", "Frag grenade 10 m off", 3.8, [("gs_blast_frag_near_1", 0.5, 0)]),
	("rpg", "You fire the RPG at something 80 m off", 4.2, "rpg"),
	("apache", "The Apache circling, its cannon, a Hellfire", 7.0, "apache"),
]


def scene(k):
	"""A scene's two lines: the shots, and the world under them."""
	name, title, dur, what = SCENES[k]
	n = int(dur * SR)
	bed, x = np.zeros((2, n)), np.zeros((2, n))
	lay(bed, stereo("amb_desert_night.ogg"), 0, -10 + WORLD_DB)
	for j in range(int(dur / 0.55)):
		lay(bed, stereo("step_%d.ogg" % (1 + j % 5)), 0.1 + j * 0.55, -10 + WORLD_DB)
	if isinstance(what, str):
		import blastsynth_preview as P
		if what == "rpg":
			st, _ = P.rpg((-0.5, 0.0), 80.0, dur - 0.4, True)
		else:
			st, _ = P.heli(P.orbit(26.0, 30.0), P.inward(26.0, 30.0), dur=dur - 0.4, bursts=(1.6,), land_r=22.0, missiles=((4.0, 60.0, (5.0, 40.0), 45.0),))
		lay(x, st / G.pa(G.FS_EAR), 0.4)
	else:
		for f, at, db in what:
			lay(x, stereo(f + ".ogg"), at, db)
	return G.limiter(x, 0.94, 1.0, 60.0)[0], bed     # (the guns' line has its limiter)


def wav(path, x):
	with wave.open(path, "wb") as w:
		w.setnchannels(2)
		w.setsampwidth(2)
		w.setframerate(SR)
		w.writeframes((np.clip(x, -1, 1).T * 32767).astype("<i2").tobytes())


PLAYER = """extends Node
# Plays guns.wav and world.wav together through one profile after another and records the Master line.
func _ready() -> void:
	AudioProfiles.lay(AudioProfiles.at(0))
	for k in ["Guns", "World"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, k)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Field")
	var guard := AudioEffectHardLimiter.new()
	guard.ceiling_db = -0.3
	AudioServer.add_bus_effect(0, guard)
	for id in OS.get_cmdline_user_args():
		var p := AudioProfiles.at(AudioProfiles.find(id))
		AudioProfiles.lay(p)
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Guns"), float(p.get("guns", 0.0)))
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("World"), float(p.get("world", 0.0)))
		var cap := AudioEffectCapture.new()
		cap.buffer_length = 16.0
		var ps: Array = []
		for k in ["guns", "world"]:
			var a := AudioStreamPlayer.new()
			a.stream = AudioStreamWAV.load_from_file("res://%s.wav" % k)
			a.bus = k.capitalize()
			add_child(a)
			ps.append(a)
		AudioServer.lock()
		AudioServer.add_bus_effect(0, cap)
		for a in ps:
			a.play()
		AudioServer.unlock()
		await ps[1].finished
		await get_tree().create_timer(0.15).timeout
		var f := FileAccess.open("res://%s.f32" % id, FileAccess.WRITE)
		f.store_buffer(cap.get_buffer(cap.get_frames_available()).to_byte_array())
		f.close()
		AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
		await get_tree().create_timer(0.6).timeout
	get_tree().quit()
"""


def play(k, ids):
	name = SCENES[k][0]
	d = tempfile.mkdtemp()
	guns, bed = scene(k)
	wav(os.path.join(d, "guns.wav"), guns)
	wav(os.path.join(d, "world.wav"), bed)
	src = open(os.path.join(HERE, "..", "scripts", "audio_profiles.gd")).read()
	open(os.path.join(d, "audio_profiles.gd"), "w").write(src)
	open(os.path.join(d, "player.gd"), "w").write(PLAYER.replace("AudioProfiles.", "P.").replace("extends Node", "extends Node\nconst P = preload(\"res://audio_profiles.gd\")", 1))
	open(os.path.join(d, "m.tscn"), "w").write('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://player.gd" id="1"]\n[node name="M" type="Node"]\nscript = ExtResource("1")\n')
	open(os.path.join(d, "project.godot"), "w").write('config_version=5\n[application]\nconfig/name="p"\nrun/main_scene="res://m.tscn"\n[audio]\ndriver/mix_rate=48000\n')
	r = subprocess.run([GODOT, "--headless", "--path", d, "--"] + ids, capture_output=True, text=True, timeout=200)
	if "ERROR" in r.stdout + r.stderr:
		print((r.stdout + r.stderr)[-1500:])
	n = guns.shape[1]
	raw = guns + bed
	for i in ids:
		y = np.fromfile(os.path.join(d, i + ".f32"), "<f4").astype(float).reshape(-1, 2).T
		# (the line's own few hundredths of a second taken off, so all start together)
		m = min(y.shape[1], n)
		e = lambda z: np.convolve(np.abs(z[0][:m]), np.ones(240) / 240, "same")[::24]
		c = np.correlate(e(y), e(raw[:, :m]), "full")
		lag = max(0, (int(np.argmax(c)) - (len(e(raw)) - 1)) * 24)
		y = y[:, lag:lag + n]
		G.save(y * 0.9, os.path.join(OUT, "%s_%s.mp3" % (name, i)))
		l = lambda q: 20 * np.log10(np.sqrt(np.mean(q ** 2)) + 1e-9)
		on = np.max(np.abs(y), 0)
		w = np.sqrt(np.convolve(np.mean(y ** 2, 0), np.ones(4800) / 4800, "same"))
		print("%-10s %-7s peak %.2f loudest 0.1 s %.1f, typical %.1f, all %.1f dB (lag %d)" % (name, i, on.max(), 20 * np.log10(w.max()), 20 * np.log10(np.median(w)), l(y), lag), flush=True)


if __name__ == "__main__":
	from multiprocessing.pool import ThreadPool
	os.makedirs(OUT, exist_ok=True)
	src = open(os.path.join(HERE, "..", "scripts", "audio_profiles.gd")).read()
	known = re.findall(r'"id": "(\w+)", "name": "([^"]+)", "text": "([^"]+)"', src)
	ids = sys.argv[2:] or [k[0] for k in known]
	with ThreadPool(3) as p:
		p.map(lambda k: play(k, ids), [k for k in range(len(SCENES)) if os.environ.get("ONLY", "") in SCENES[k][0]], chunksize=1)
	with open(os.path.join(OUT, "data.js"), "w") as f:
		f.write("const PROFILES=" + json.dumps([{"id": a, "name": b, "text": c} for a, b, c in known]) + ";\nconst SCENES=" + json.dumps([{"name": s[0], "title": s[1]} for s in SCENES]) + ";\n")
