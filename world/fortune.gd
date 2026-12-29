class_name WFortune
extends RefCounted
## The town's fortune, seen in the street (bible: Gameplay, 15, "The town's fortune is visible"; Day books, each town's
## Fortune table). Two things so far:
##
## - **Homecomings.** A band ended well into a town (WBands.ENDS, "goes": "in") brings its people in to live there:
##   the Cold Pans' Garrow and Lem Pike dig the pans at Cinderwick again, the Widows settle at Gallowmere, and so on.
##   They are written residents like the roll folk (WResidents), with a day of their trade and a few words of their
##   own, put in their town when it is settled, or at once if it is already about the pilgrim.
## - **Dark houses.** Most towns keep one dark house with a reason (Day books, rule 8): the Pike house at Cinderwick,
##   Annet's at the Well, the apprentices' at the Kiln. Its windows stay dark at every hour, until what darkened it
##   is undone: the Pike house is lit again when the Pikes come home.
##
## Everything here follows from the world's flags (the band ends are flags), so every co-op machine sees the same
## town without being told, and nothing new goes into the save.

## band end flag -> [town, people]: each person {id, name, trade, sex, age, lines: [[words, when]]}.
const HOMECOMINGS := {
	"bandend_cold_pans_inside": ["cinderwick", [
		{"id": "cinderwick.garrow_pike", "name": "Garrow Pike", "trade": "digger", "sex": "m", "age": 46, "lines": [
			["Nine years outside the wall. The pans haven't changed.", ""], ["Maud nods at me now. That's enough.", ""],
			["Dusk. I'm in before it, these days.", "dusk"]]},
		{"id": "cinderwick.lem_pike", "name": "Lem Pike", "trade": "digger", "sex": "m", "age": 16, "lines": [
			["I sleep under a roof. A real one.", ""], ["Aunt Jessa sings over the pans. I'd forgotten.", ""],
			["You brought us in. I won't forget it.", "trusted"]]}]],
	# (Gallowmere's day book: "Seven women take the empty end of the lane... Two of them work the tar pits." Davey with his mother.)
	"bandend_gallows_widows_davey": ["gallowmere", [
		{"id": "gallowmere.brenna_stook", "name": "Brenna Stook", "trade": "carter", "sex": "f", "age": 48, "lines": [
			["Davey eats at my table again. I watch him do it.", ""], ["This town needed hands. We have hands.", ""]]},
		{"id": "gallowmere.davey_stook", "name": "Davey Stook", "trade": "digger", "sex": "m", "age": 19, "lines": [
			["Mum says I'm not to go near the barracks. I don't.", ""], ["I dig now. Nobody shouts.", ""]]},
		{"id": "gallowmere.gert", "name": "Gert", "trade": "carter", "sex": "f", "age": 52, "lines": [
			["My man drove this road. Now I do.", ""], ["The mule knows the way better than I do.", ""]]},
		{"id": "gallowmere.sal", "name": "Sal", "trade": "day watch", "sex": "f", "age": 34, "lines": [
			["Quickest shot on the gallows road. Now I watch a gate.", ""], ["Quiet out there today. I don't trust it.", ""]]},
		{"id": "gallowmere.old_wyn", "name": "Old Wyn", "trade": "the old widow", "sex": "f", "age": 71, "lines": [
			["Six of us came in with me. Six of us stayed.", ""], ["A roof. At my age. Imagine.", ""]]},
		{"id": "gallowmere.hollis_elder", "name": "Hollis the elder", "trade": "tar-boiler", "sex": "f", "age": 41, "lines": [
			["Tar's hot work. Better than the road.", ""], ["My sister talks for both of us.", ""]]},
		{"id": "gallowmere.hollis_younger", "name": "Hollis the younger", "trade": "tar-boiler", "sex": "f", "age": 38, "lines": [
			["We stir the pits together. We always did everything together.", ""], ["The pits smell like the road did. I don't mind.", ""]]},
		{"id": "gallowmere.fae", "name": "Fae", "trade": "water-drawer", "sex": "f", "age": 30, "lines": [
			["I sing at the well. They let me.", ""], ["The inn's louder since we came. That's us.", ""]]}]],
	"bandend_unhearthed_named": ["hearthholm", [
		{"id": "hearthholm.bjarni", "name": "Bjarni", "trade": "fisher", "sex": "m", "age": 50, "lines": [
			["Bjarni's hearth, named at the Thing. I say it every morning.", ""], ["A hearth is a name you can warm your hands at.", ""]]},
		{"id": "hearthholm.asta", "name": "Asta", "trade": "fisher", "sex": "f", "age": 47, "lines": [
			["The boys were born outlaw. Now they are only boys.", ""], ["Sigrun spoke for us. We will speak for her.", ""]]}]],
	"bandend_grey_mares_herders": ["hornring", [
		{"id": "hornring.kasim", "name": "Kasim the Laughing", "trade": "herder", "sex": "m", "age": 44, "lines": [
			["Herders now. The horses don't know the difference.", ""], ["Yeva counts my horses. I let her.", ""]]},
		{"id": "hornring.esen", "name": "Esen", "trade": "herder", "sex": "f", "age": 15, "lines": [
			["I ride the herd at dawn. Better than any of them.", ""], ["The cats like me. The horses like me more.", ""]]}]],
}

## town -> {why (a writer's note), lit: the flag that lights it again ("" for none yet)}
const DARK_HOUSES := {
	"cinderwick": {"why": "the Pike house, dark since Maud cast Garrow Pike out", "lit": "bandend_cold_pans_inside"},
	"lanternwell": {"why": "Annet's house, dark since she left with the Lampless", "lit": ""},
	"kiln": {"why": "the apprentices' house: Hal lets no one live there", "lit": ""},
}

var w
var came: Dictionary = {}   ## resident id -> their townsperson, put in town (this machine's)
var _t := 2.0


func _init(world) -> void:
	w = world


## The people a town has gained so far: [{id, name, ...}] of the homecomings whose flags are set.
func gained(k: String) -> Array:
	var out: Array = []
	if w.get("flags") == null:
		return out
	for f in HOMECOMINGS:
		if str(HOMECOMINGS[f][0]) == k and w.flags.has(f):
			out.append_array(HOMECOMINGS[f][1])
	return out


## (WDayBook.settle) The homecomers of town k, put in it with the roll folk.
func settle(k: String) -> void:
	for r in gained(k):
		_bring(k, r)


func _bring(k: String, r: Dictionary) -> void:
	if came.has(str(r.id)) and is_instance_valid(came[str(r.id)]):
		return
	var tr: Array = WResidents.trade_of(r)
	var f = w.day_book._resident(k, r, str(tr[0]), w.day_book.residents.size())
	f.set_meta("came_home", true)
	came[str(r.id)] = f


## Now and then: a band ended into a town already settled about the pilgrim brings its people in at once.
func tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 2.0
	for f in HOMECOMINGS:
		if not w.flags.has(f):
			continue
		var k := str(HOMECOMINGS[f][0])
		if not w.day_book.has_method("settled") or not w.day_book.settled(k):
			continue
		for r in HOMECOMINGS[f][1]:
			_bring(k, r)


## Whether town k's dark house is dark now (it stays dark at every hour until what darkened it is undone).
func house_dark(k: String) -> bool:
	if not DARK_HOUSES.has(k):
		return false
	var lit := str(DARK_HOUSES[k].lit)
	return lit == "" or w.get("flags") == null or not w.flags.has(lit)


## Which of a town's n ordinary houses (in the order they were built) is its dark house: the same on every machine.
static func dark_index(k: String, n: int) -> int:
	return posmod(hash(k + ":dark"), maxi(1, n))
