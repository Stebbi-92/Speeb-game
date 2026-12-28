class_name WChart
extends RefCounted
## The cartography table: the fellowship's own chart, drawn by everyone who walks the waste.
##
## Each pilgrim's map is their own (Wasteland.revealed, kept with the character). A Cartography Table holds one
## chart for the whole world, shared by every table in it. At a table a pilgrim inks in the ground they have
## walked and copies onto their own map everything the others have inked. So the fog over the chart lifts a
## little each time someone comes back from the road, and one who joins late reads at once what the fellowship
## has charted before them.
##
## The host keeps the chart: a pilgrim sends their map (_rq_chart), the host adds what is new to it and tells
## everyone only the new ground (_w_chart), then answers the one who asked (_w_chart_read). The chart goes with
## the world (world_data "chart"), so a joiner is given it with the rest of the world.

const PIECE := "chart_table"
## Inked ground and unknown ground on the table's sheet
const INKED := Color(0.87, 0.8, 0.63)
const BLANK := Color(0.33, 0.28, 0.22)

var w
var cells := PackedByteArray()   ## one byte a cell, laid as Wasteland.revealed: 1 where anyone has inked it
var inked_by := {}               ## pilgrim's name -> cells of the chart they inked first
var _img: Image
var _tex: ImageTexture
var _mat: ShaderMaterial


func _init(world) -> void:
	w = world
	clear()


func clear() -> void:
	cells.resize(Wasteland.REVEAL_N * Wasteland.REVEAL_N)
	cells.fill(0)
	inked_by = {}
	_redraw()


## A map (one byte a cell) packed small to go over the wire: it is mostly runs of nothing and of everything.
static func pack(raw: PackedByteArray) -> PackedByteArray:
	return raw.compress(FileAccess.COMPRESSION_ZSTD)


## A packed map back as one byte a cell, or empty if it is not a whole map of this world's size.
static func unpack(packed) -> PackedByteArray:
	var n: int = Wasteland.REVEAL_N * Wasteland.REVEAL_N
	if not packed is PackedByteArray or (packed as PackedByteArray).is_empty() or (packed as PackedByteArray).size() > n:
		return PackedByteArray()
	var raw: PackedByteArray = (packed as PackedByteArray).decompress(n, FileAccess.COMPRESSION_ZSTD)
	return raw if raw.size() == n else PackedByteArray()


## How much of the land the chart shows, counted as the map's own share is (Wasteland.map_pct).
func pct() -> int:
	var seen := cells.size() - cells.count(0)
	return mini(100, int(100.0 * seen / (cells.size() * 0.33)))


func inked() -> int:
	return cells.size() - cells.count(0)


# ------------------------------------------------------------------ a pilgrim at the table

## This pilgrim, at a table: ink in their road and read the chart.
func use() -> void:
	w.shared("_rq_chart", [Net.me(), pack(w.revealed)])


## Held at a table: who has inked the chart, and how much.
func who() -> void:
	if inked_by.is_empty():
		w.hud.notify("The chart is blank. Ink in the ground you have walked, and it is there for all who come to a table.")
		return
	var names := inked_by.keys()
	names.sort_custom(func(a, b): return int(inked_by[a]) > int(inked_by[b]))
	var total := maxi(1, inked())
	var parts := []
	for nm in names.slice(0, 6):
		parts.append("%s %d%%" % [nm, roundi(100.0 * int(inked_by[nm]) / total)])
	w.hud.notify("The chart shows %d%% of the land. Inked by %s." % [pct(), ", ".join(parts)])


# ------------------------------------------------------------------ the host

func host_ink(by: int, packed) -> void:
	var given := unpack(packed)
	if given.is_empty():
		return
	var fresh := PackedByteArray()
	fresh.resize(cells.size())
	fresh.fill(0)
	var n := 0
	for i in cells.size():
		if given[i] != 0 and cells[i] == 0:
			fresh[i] = 1
			n += 1
	if n > 0:
		w.shared("_w_chart", [pack(fresh), Net.my_name() if by == Net.me() else Net.name_of(by)])
	Net.call_peer(by, "_w_chart_read", [n])


# ------------------------------------------------------------------ everyone

## What the host has added to the chart, and whose road it was.
func on_inked(packed, by_name: String) -> void:
	var fresh := unpack(packed)
	if fresh.is_empty():
		return
	var n := 0
	for i in cells.size():
		if fresh[i] != 0 and cells[i] == 0:
			cells[i] = 1
			n += 1
	if n == 0:
		return
	inked_by[by_name] = int(inked_by.get(by_name, 0)) + n
	_redraw()
	if Net.authority():
		w.autosave_soon(5.0)
	if not Net.dedicated and by_name != Net.my_name():
		w.hud.notify("%s inked new ground onto the fellowship's chart. Read it at a cartography table." % by_name)


## The one at the table, once the host has their road: copy the chart onto their own map.
func read(added: int) -> int:
	var copied := 0
	var rv: PackedByteArray = w.revealed
	if rv.size() == cells.size():
		for i in cells.size():
			if cells[i] != 0 and rv[i] == 0:
				rv[i] = 1
				copied += 1
		w.revealed = rv
	if copied > 0 and w.ui:
		w.ui.map_dirty = true
	if Net.dedicated:
		return copied
	var shows := "The chart shows %d%% of the land." % pct()
	if added > 0 and copied > 0:
		w.hud.notify("You ink in the ground you have walked, and copy what the others charted onto your map. " + shows)
	elif added > 0:
		w.hud.notify("You ink in the ground you have walked. " + shows + " Nothing else on it is new to you.")
	elif copied > 0:
		w.hud.notify("You copy what the others charted onto your map. " + shows)
	else:
		w.hud.notify("The chart holds nothing you have not seen, and you have walked nowhere it lacks. " + shows)
	w.sfx("page", -8)
	return copied


# ------------------------------------------------------------------ saving

func to_data() -> Dictionary:
	return {"cells": Marshalls.raw_to_base64(pack(cells)), "by": inked_by}


func from_data(d) -> void:
	clear()
	if not d is Dictionary:
		return   # (older worlds: a blank chart)
	var raw := unpack(Marshalls.base64_to_raw(str(d.get("cells", ""))) if d.get("cells") is String else null)
	if not raw.is_empty():
		cells = raw
	if d.get("by") is Dictionary:
		for k in d.by:
			inked_by[Net.clean_name(str(k))] = int(d.by[k])
	_redraw()


# ------------------------------------------------------------------ the sheet on the table

## The sheet every table shows: the chart itself, inked where it is known.
func sheet_material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D chart : filter_linear, repeat_disable;
uniform vec3 inked : source_color;
uniform vec3 blank : source_color;
void fragment() {
	float k = smoothstep(0.0, 0.004, texture(chart, UV).r);
	ALBEDO = mix(blank, inked, k);
	ROUGHNESS = 0.95;
}
"""
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("inked", INKED)
		_mat.set_shader_parameter("blank", BLANK)
		_redraw()
	return _mat


func _redraw() -> void:
	if _mat == null or Net.dedicated:
		return
	var n: int = Wasteland.REVEAL_N
	if cells.size() != n * n:
		return
	if _img == null:
		_img = Image.create_from_data(n, n, false, Image.FORMAT_L8, cells)
		_tex = ImageTexture.create_from_image(_img)
		_mat.set_shader_parameter("chart", _tex)
		return
	_img.set_data(n, n, false, Image.FORMAT_L8, cells)
	_tex.update(_img)
