extends SceneTree
## Checks that the making recipes (Items.RECIPES) agree with each other. Where one thing has more than one
## recipe, the one that makes more must cost more in all, but less for each piece made: so a bigger batch
## is never cheaper outright, and a book, bench or better station always pays for itself. Costs are weighed
## by each good's worth (Items.DB value, salt = 1).
## Run: godot --headless --path . -s tools/recipe_check.gd      Prints RECIPECHECK ok=true/false and each fault.


func _worth(cost: Dictionary) -> float:
	var t := 0.0
	for k in cost:
		t += float(Items.info(k).get("value", 0)) * float(cost[k])
	return t


func _init() -> void:
	var by_id := {}
	for r in Items.RECIPES:
		if not by_id.has(r.id):
			by_id[r.id] = []
		by_id[r.id].append(r)
	var bad: Array = []
	for id in by_id:
		var rs: Array = by_id[id]
		for a in rs:
			for b in rs:
				if int(b.n) <= int(a.n):
					continue
				var wa := _worth(a.cost)
				var wb := _worth(b.cost)
				if wb <= wa:
					bad.append("%s: %d for %.0f is no dearer than %d for %.0f" % [id, b.n, wb, a.n, wa])
				if wb / float(b.n) > wa / float(a.n) + 0.001:
					bad.append("%s: %d cost %.2f each, more than %d at %.2f each" % [id, b.n, wb / float(b.n), a.n, wa / float(a.n)])
	for f in bad:
		print("RECIPECHECK fault ", f)
	print("RECIPECHECK ok=%s recipes=%d faults=%d" % [bad.is_empty(), Items.RECIPES.size(), bad.size()])
	quit(0 if bad.is_empty() else 1)
