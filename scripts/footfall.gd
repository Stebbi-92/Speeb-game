class_name Footfall
extends RefCounted
## When a body's feet meet the ground, so a footstep is heard as the foot shown comes down and not by the
## ground covered. Read from the clip itself: each foot's height over one loop, and the moments it comes down
## onto its lowest (measured once for each clip and rig, the clip sampled on the body's own player, which is then
## put back as it was). While the clip plays, crossed() gives the feet set down since the last look, whatever
## speed it is played at.
##
## For any body that walks: one played by clips gives its skeleton and player to plants() and asks crossed() each
## frame; one whose legs are stepped in code (Stepper) says so itself (Stepper's foot_down signal). Either way,
## the sound goes where the foot lands.

static var _cache := {}   ## "<clip's id>:<rig>" -> [[phase 0..1, foot bone, hind?], ...] in the order they fall


## The moments in one loop of the clip that a foot comes down, as [phase (0..1), foot bone, hind?], earliest
## first; none when the clip has no step in it (a pose held).
static func plants(sk: Skeleton3D, ap: AnimationPlayer, clip: String) -> Array:
	if sk == null or ap == null or not ap.has_animation(clip) or not sk.is_inside_tree():
		return []
	var an := ap.get_animation(clip)
	var key := "%d:%s" % [an.get_instance_id(), Stride._rig(sk)]
	if not _cache.has(key):
		_cache[key] = _measure(sk, ap, clip)
	return _cache[key]


## The feet set down between two looks at the clip (its phase then and now, 0..1, gone forward and round at
## the end of the loop): [[foot bone, hind?], ...]. A look that has gone back (the clip changed) gives none.
static func crossed(fall: Array, was: float, now: float) -> Array:
	var out := []
	if fall.is_empty() or was == now:
		return out
	for f in fall:
		var p: float = f[0]
		var hit := (p > was and p <= now) if now > was else (p > was or p <= now)
		if hit:
			out.append([f[1], f[2]])
	return out


## The legs a body stands on, each as [the bone heard for it (its foot or hand), the bones that touch the ground
## (toes, claws, the foot itself)]: the feet named for the rig (Stride.set_feet), each a leg; else every bone near
## the ground at rest (not a tail's), gathered by the first bone above them up the limb (the shin, the forearm), so
## a paw of five toes is one leg, heard once, and comes down when the lowest of its toes does.
static func feet(sk: Skeleton3D) -> Array:
	var named: Array = Stride.named_feet(sk)
	if not named.is_empty():
		return named.map(func(b): return [b, [b]])
	var up := Vector3.UP
	var low := 1e9
	var top := -1e9
	for i in sk.get_bone_count():
		var y := sk.get_bone_global_rest(i).origin.dot(up)
		low = minf(low, y)
		top = maxf(top, y)
	var H := maxf(top - low, 1e-4)
	var groups := {}   ## the limb's bone above the ground -> [the bones near the ground under it]
	for i in sk.get_bone_count():
		if sk.get_bone_global_rest(i).origin.dot(up) > low + H * 0.15 or _tail(sk, i):
			continue
		var g := i
		while g >= 0 and sk.get_bone_global_rest(g).origin.dot(up) <= low + H * 0.3:
			g = sk.get_bone_parent(g)
		if g < 0:
			continue
		if not groups.has(g):
			groups[g] = []
		groups[g].append(i)
	var out := []
	for g in groups:
		# heard at the topmost of its low bones (the hand or foot the toes hang from)
		var bones: Array = groups[g]
		var rep: int = bones[0]
		for b in bones:
			if sk.get_bone_global_rest(b).origin.dot(up) > sk.get_bone_global_rest(rep).origin.dot(up):
				rep = b
		out.append([rep, bones])
	return out


static func _tail(sk: Skeleton3D, b: int) -> bool:
	while b >= 0:
		var nm := sk.get_bone_name(b).to_lower()
		if "tail" in nm or "wing" in nm or "weapon" in nm:
			return true
		b = sk.get_bone_parent(b)
	return false


static func _measure(sk: Skeleton3D, ap: AnimationPlayer, clip: String) -> Array:
	var ft := feet(sk)
	if ft.is_empty():
		return []
	var was := ap.current_animation
	var was_t := ap.current_animation_position if was != "" else 0.0
	var was_sp := ap.speed_scale
	var was_on := ap.is_playing()
	var up := (sk.global_basis.inverse() * Vector3.UP).normalized()
	var an := ap.get_animation(clip)
	var n := 120
	var dt := an.length / n
	if dt <= 0.0:
		return []
	var top := -1e9
	var low := 1e9
	for bi in sk.get_bone_count():
		var y := sk.get_bone_global_rest(bi).origin.dot(up)
		top = maxf(top, y)
		low = minf(low, y)
	var H := maxf(top - low, 1e-4)
	var hs := {}
	var along := {}   ## each leg's place ahead or behind, at rest: the hind ones are behind the middle of them all
	for l in ft:
		hs[l[0]] = []
	ap.play(clip, 0.0)
	for k in n:
		ap.seek(k * dt, true)
		for l in ft:
			var h := 1e9
			for b in l[1]:
				h = minf(h, sk.get_bone_global_pose(b).origin.dot(up))
			hs[l[0]].append(h)
	var ahead := Vector3.ZERO
	if Stride.of(sk, ap, clip) > 0.0:
		ahead = sk.global_basis.inverse() * Stride.ahead(sk, ap, clip)
	if ahead.length() < 1e-6:
		ahead = Vector3(0, 0, 1)
	var mid := 0.0
	for l in ft:
		along[l[0]] = sk.get_bone_global_rest(l[0]).origin.dot(ahead.normalized())
		mid += float(along[l[0]]) / ft.size()
	# put the player back as it was
	if was != "":
		ap.play(was, 0.0)
		ap.seek(was_t, true)
		ap.speed_scale = was_sp
		if not was_on:
			ap.pause()
	# For each foot: down once it is within a tenth of its lift of the ground, after it was up past a third
	# (so a foot that wavers on the ground is heard once); the moment found between the two samples
	var out := []
	for l in ft:
		var b: int = l[0]
		var a: Array = hs[b]
		var mn := 1e9
		var mx := -1e9
		for h in a:
			mn = minf(mn, h)
			mx = maxf(mx, h)
		if mx - mn < 0.02 * H:
			continue   # it does not lift: no step
		var lo := mn + (mx - mn) * 0.1
		var hi := mn + (mx - mn) * 0.33
		# start from its highest, so a step across the end of the loop is found
		var k0 := a.find(mx)
		var lifted := true
		for j in n:
			var k := (k0 + j + 1) % n
			var h: float = a[k]
			if h > hi:
				lifted = true
			elif lifted and h <= lo:
				lifted = false
				var hp: float = a[(k - 1 + n) % n]
				var f := clampf((hp - lo) / maxf(hp - h, 1e-6), 0.0, 1.0)
				out.append([fposmod((k - 1 + f) / n, 1.0), b, float(along[b]) < mid])
	out.sort_custom(func(x, y): return x[0] < y[0])
	return out
