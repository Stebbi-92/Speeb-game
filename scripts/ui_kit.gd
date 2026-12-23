class_name UiKit
extends RefCounted
## The UI kit (overhaul Phase 1, art bible section 8): one type scale, one set of colours and one frame for
## every screen. New screens take their sizes and frames from here; older ones move over a screen at a time.
## The frames and the divider are Kenney's Fantasy UI Borders (CC0), drawn in white and tinted here.

## The five sizes of the type scale, at 1080p.
const TITLE := 36    ## the title of a screen
const HEAD := 26     ## a section heading
const BODY := 20     ## body text and dialogue
const LABEL := 17    ## labels and buttons
const SMALL := 14    ## small print: keys, counts

const GOLD := Color(0.86, 0.80, 0.66)
const INK := Color(0.93, 0.92, 0.88)     ## words on a dark panel
const DIM := Color(0.62, 0.60, 0.56)
const LOSS := Color(0.78, 0.28, 0.22)    ## madder: danger and loss
const GAIN := Color(0.30, 0.72, 0.68)    ## turquoise: gain
const FILL := Color(0.07, 0.065, 0.06, 0.97)

const FRAME_HEAVY := "res://assets/ui/frame_heavy.png"
const FRAME_LIGHT := "res://assets/ui/frame_light.png"
const DIVIDER := "res://assets/ui/divider.png"


## The size on the scale nearest a size asked for (screens moving over keep their layout close to what it was).
static func snap(size: int) -> int:
	var best := BODY
	for s in [TITLE, HEAD, BODY, LABEL, SMALL]:
		if absi(s - size) < absi(best - size):
			best = s
	return best


## The ornamented edge of a menu (heavy) or a tooltip (light): a nine-slice over the panel, tinted gold.
static func frame(heavy := true, alpha := 0.6) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = load(FRAME_HEAVY if heavy else FRAME_LIGHT)
	n.patch_margin_left = 16
	n.patch_margin_right = 16
	n.patch_margin_top = 16
	n.patch_margin_bottom = 16
	n.draw_center = false
	n.modulate = Color(GOLD, alpha)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return n


## A line between parts of a screen, fading at both ends.
static func divider(width := 0.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(DIVIDER)
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(width, 12)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.modulate = Color(GOLD, 0.45)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## The same edge as a style box, for a panel to draw on itself under its contents (see frame()).
static func frame_box(heavy := true, alpha := 0.6) -> StyleBoxTexture:
	var b := StyleBoxTexture.new()
	b.texture = load(FRAME_HEAVY if heavy else FRAME_LIGHT)
	b.texture_margin_left = 16
	b.texture_margin_right = 16
	b.texture_margin_top = 16
	b.texture_margin_bottom = 16
	b.draw_center = false
	b.modulate_color = Color(GOLD, alpha)
	return b


## Puts the ornamented edge on a panel, set in from its border by inset pixels.
static func ornament(panel: Control, heavy := true, inset := 7.0, alpha := 0.6) -> void:
	var box := frame_box(heavy, alpha)
	panel.draw.connect(func(): panel.draw_style_box(box, Rect2(Vector2(inset, inset), panel.size - Vector2(inset, inset) * 2.0)))
