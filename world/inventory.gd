class_name Inventory
extends RefCounted
## A pack of so many slots. Each slot holds one kind of thing, up to its stack.
## The pilgrim's own pack also has a pouch at its end (see make_pouch): two places kept for smokes, two
## for matches and lighters, and one for hearing protection. They take only those, and those go there first.

signal changed

const POUCH := ["smoke", "smoke", "light", "light", "ears"]

## A first aid kit carried in the pack holds small things for wounds, apart from the pack's places: KIT_ROOM in all.
## What is picked up goes there first, up to KIT_EACH of a kind so one kind does not fill it. It counts as carried
## everywhere (count, take). With the kit gone, what is left in it stays with the pilgrim until used or moved.
const KIT := "first_aid_kit"
const KIT_ITEMS := ["bandage", "tourniquet", "ash_moss", "splint", "wax_patch"]
const KIT_ROOM := 12
const KIT_EACH := 4
var kit := {}   ## id -> how many (only ever in the pilgrim's own pack, the one with a pouch)

var slots: Array = []
var pouch := 0   ## how many places at the end are the pouch's


func _init(n := 24) -> void:
	slots.resize(n)
	slots.fill(null)


## Gives this pack its pouch (once), or the places it gained since (the earpro place, 0.45).
func make_pouch() -> void:
	if pouch < POUCH.size():
		for i in POUCH.size() - pouch:
			slots.append(null)
		pouch = POUCH.size()
		changed.emit()


## The pack's own places, not counting the pouch.
func general_size() -> int:
	return slots.size() - pouch


## What a place holds only, or "" for an ordinary place.
func place_kind(i: int) -> String:
	var p := i - general_size()
	return POUCH[p] if pouch > 0 and p >= 0 and p < POUCH.size() else ""


## Which pouch place a thing belongs in: "smoke", "light", "ears", or "".
static func pouch_kind_of(id: String) -> String:
	if WArms.WEAR.has(id) and WArms.WEAR[id].slot == "ears":
		return "ears"
	var info: Dictionary = Items.info(id)
	if info.get("kind", "") == "smoke":
		return "smoke"
	if info.get("light", false):
		return "light"
	return ""


## May this thing lie in this place?
func fits(i: int, id: String) -> bool:
	var k := place_kind(i)
	return k == "" or pouch_kind_of(id) == k


func count(id: String) -> int:
	var n := 0
	for s in slots:
		if s != null and s.id == id:
			n += int(s.n)
	return n + int(kit.get(id, 0))


func has_kit() -> bool:
	return pouch > 0 and slots.any(func(s): return s != null and s.id == KIT)


func kit_count() -> int:
	var n := 0
	for k in kit:
		n += int(kit[k])
	return n


## How many more of a thing the kit takes.
func kit_room(id: String) -> int:
	if not id in KIT_ITEMS or not has_kit():
		return 0
	return maxi(0, mini(KIT_ROOM - kit_count(), KIT_EACH - int(kit.get(id, 0))))


## Moves all the kit's things of one kind to the pack's own places. False when there was not room for any.
func kit_out(id: String) -> bool:
	var n := int(kit.get(id, 0))
	var left := _add_slots(id, n)
	_kit_set(id, left)
	changed.emit()
	return left < n


func _kit_set(id: String, n: int) -> void:
	if n > 0:
		kit[id] = n
	else:
		kit.erase(id)


## A kit newly carried takes in what lies loose in the pack.
func _kit_fill() -> void:
	for i in general_size():
		var s = slots[i]
		if s == null:
			continue
		var put := mini(kit_room(s.id), int(s.n))
		if put > 0:
			kit[s.id] = int(kit.get(s.id, 0)) + put
			s.n -= put
			if int(s.n) <= 0:
				slots[i] = null


func kit_data() -> Dictionary:
	return kit.duplicate()


## (Older saves: none.)
func kit_from(d) -> void:
	kit = {}
	if d is Dictionary:
		for k in d:
			if str(k) in KIT_ITEMS and int(d[k]) > 0:
				kit[str(k)] = mini(int(d[k]), KIT_ROOM)
	changed.emit()


func has_all(cost: Dictionary) -> bool:
	for k in cost:
		if count(k) < int(cost[k]):
			return false
	return true


## The order empty places are filled for a thing: its pouch places first, then the pack's own.
func _empty_order(id: String) -> Array:
	var out: Array = []
	var pk := pouch_kind_of(id)
	if pk != "":
		for i in range(general_size(), slots.size()):
			if place_kind(i) == pk:
				out.append(i)
	for i in general_size():
		out.append(i)
	return out


## Adds what fits; returns what did not.
func add(id: String, n: int) -> int:
	var aid := mini(kit_room(id), n)
	if aid > 0:
		kit[id] = int(kit.get(id, 0)) + aid
		n -= aid
	n = _add_slots(id, n)
	if id == KIT and has_kit():
		_kit_fill()
	changed.emit()
	return n


func _add_slots(id: String, n: int) -> int:
	var cap := Items.stack_of(id)
	for s in slots:
		if n <= 0:
			break
		if s != null and s.id == id and s.n < cap:
			var put := mini(cap - int(s.n), n)
			s.n += put
			n -= put
	for i in _empty_order(id):
		if n <= 0:
			break
		if slots[i] == null:
			var put := mini(cap, n)
			slots[i] = {"id": id, "n": put}
			n -= put
	return n


func room_for(id: String, n: int) -> bool:
	n -= kit_room(id)
	if n <= 0:
		return true
	var cap := Items.stack_of(id)
	for i in slots.size():
		var s = slots[i]
		if s == null:
			if fits(i, id):
				n -= cap
		elif s.id == id:
			n -= cap - int(s.n)
		if n <= 0:
			return true
	return n <= 0


## Takes up to n; returns how many were taken.
func take(id: String, n: int) -> int:
	var got := 0
	for i in range(slots.size() - 1, -1, -1):
		var s = slots[i]
		if got >= n:
			break
		if s != null and s.id == id:
			var t := mini(int(s.n), n - got)
			s.n -= t
			got += t
			if s.n <= 0:
				slots[i] = null
	if got < n and kit.has(id):
		var k := mini(int(kit[id]), n - got)
		_kit_set(id, int(kit[id]) - k)
		got += k
	changed.emit()
	return got


func pay(cost: Dictionary) -> bool:
	if not has_all(cost):
		return false
	for k in cost:
		take(k, int(cost[k]))
	return true


func take_slot(i: int) -> Variant:
	var s = slots[i]
	slots[i] = null
	changed.emit()
	return s


func is_empty() -> bool:
	for s in slots:
		if s != null:
			return false
	return kit.is_empty()


## Makes room for more (never less): a deeper pack. The pouch stays at the end.
func grow(n: int) -> void:
	if n > general_size():
		for i in n - general_size():
			slots.insert(general_size(), null)
		changed.emit()


## A copy, pouch and all (to try what would fit).
func copy() -> Inventory:
	var c := Inventory.new(general_size())
	if pouch > 0:
		c.make_pouch()
	for i in slots.size():
		c.slots[i] = null if slots[i] == null else {"id": slots[i].id, "n": int(slots[i].n)}
	c.kit = kit.duplicate()
	return c


## The pack's own places (the pouch is kept apart: see pouch_data).
func to_data() -> Array:
	var out: Array = []
	for i in general_size():
		var s = slots[i]
		out.append(null if s == null else [s.id, int(s.n)])
	return out


func from_data(d: Array) -> void:
	for i in general_size():
		slots[i] = null
	for i in mini(d.size(), general_size()):
		if d[i] != null and d[i] is Array and d[i].size() == 2:
			slots[i] = {"id": str(d[i][0]), "n": int(d[i][1])}
	settle_pouch()
	changed.emit()


func pouch_data() -> Array:
	var out: Array = []
	for i in range(general_size(), slots.size()):
		var s = slots[i]
		out.append(null if s == null else [s.id, int(s.n)])
	return out


func pouch_from(d: Array) -> void:
	for i in pouch:
		slots[general_size() + i] = null
	for i in mini(d.size(), pouch):
		if d[i] != null and d[i] is Array and d[i].size() == 2 and fits(general_size() + i, str(d[i][0])):
			slots[general_size() + i] = {"id": str(d[i][0]), "n": int(d[i][1])}
	changed.emit()


## Smokes and lights lying in the pack move to empty pouch places (an older save, or a full pouch since
## emptied).
func settle_pouch() -> void:
	if pouch == 0:
		return
	for i in general_size():
		var s = slots[i]
		if s == null or pouch_kind_of(s.id) == "":
			continue
		for j in range(general_size(), slots.size()):
			if slots[j] != null and slots[j].id == s.id and int(slots[j].n) < Items.stack_of(s.id):
				var put := mini(Items.stack_of(s.id) - int(slots[j].n), int(s.n))
				slots[j].n += put
				s.n -= put
			if int(s.n) <= 0:
				break
		if int(s.n) <= 0:
			slots[i] = null
			continue
		for j in range(general_size(), slots.size()):
			if slots[j] == null and fits(j, s.id):
				slots[j] = s
				slots[i] = null
				break
