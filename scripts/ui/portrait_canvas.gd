class_name PortraitCanvas
extends Control
## Comic-noir character portrait panel. Busts are pre-painted ink-and-wash
## textures (tools/inkart/portraits.py), one per character and expression.

const INK := Color("#121016")
const PANEL_BG := Color("#1f1d26")
const PORTRAIT_DIR := "res://assets/portraits/"
const BACKDROP := preload("res://assets/portraits/backdrop.png")
## Portrait textures are painted in a 220x220 design space; this design-space
## y lands on the panel's focal line (56% down), matching the original layout.
const DESIGN_SIZE := 220.0
const DESIGN_FOCUS_Y := 123.0
## Face and upper-bust crop inside the 600x600 portrait texture for compact mobile panels.
const PORTRAIT_CROP_RECT := Rect2(50.0, 64.0, 500.0, 460.0)

static var _cache: Dictionary = {}

@export var character_id: StringName = &"ren":
	set(value):
		character_id = value
		queue_redraw()

@export var expression: StringName = &"neutral":
	set(value):
		expression = value
		queue_redraw()

var portrait_crop: bool = false:
	set(value):
		if portrait_crop != value:
			portrait_crop = value
			queue_redraw()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func set_portrait(p_character_id: StringName, p_expression: StringName = &"neutral") -> void:
	character_id = p_character_id
	expression = p_expression
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 16.0 or h < 16.0:
		return

	draw_rect(Rect2(Vector2.ZERO, size), PANEL_BG, true)
	_draw_cover(BACKDROP)

	var tex := _portrait_texture(character_id, expression)
	if tex != null:
		if portrait_crop:
			var ts := tex.get_size()
			var src := PORTRAIT_CROP_RECT.intersection(Rect2(Vector2.ZERO, ts))
			if src.size.x > 0.0 and src.size.y > 0.0:
				var scale_f := maxf(w / src.size.x, h / src.size.y)
				var draw_size := src.size * scale_f
				var origin := Vector2(
					(w - draw_size.x) * 0.5,
					minf(0.0, (h - draw_size.y) * 0.10)
				)
				draw_texture_rect_region(tex, Rect2(origin, draw_size), src)
		else:
			var side := minf(w, h)
			var k := side / DESIGN_SIZE
			var pos := Vector2(w * 0.5 - side * 0.5, h * 0.56 - DESIGN_FOCUS_Y * k)
			draw_texture_rect(tex, Rect2(pos, Vector2(side, side)), false)

	# Comic panel border
	var sc := minf(w, h) / DESIGN_SIZE
	draw_rect(Rect2(Vector2.ZERO, size), INK, false, maxf(2.0, 4.0 * sc))
	draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color("#4e4a59"), false, 1.5)


func _draw_cover(tex: Texture2D) -> void:
	# Scale the backdrop to cover the panel, cropping the overflow.
	var ts := tex.get_size()
	var s := maxf(size.x / ts.x, size.y / ts.y)
	var src_size := size / s
	var src := Rect2((ts - src_size) * 0.5, src_size)
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src)


static func _portrait_texture(char_id: StringName, expr: StringName) -> Texture2D:
	var key := "%s_%s" % [char_id, expr]
	if _cache.has(key):
		return _cache[key]
	var path := PORTRAIT_DIR + key + ".png"
	if not ResourceLoader.exists(path):
		path = PORTRAIT_DIR + "%s_neutral.png" % char_id
	if not ResourceLoader.exists(path):
		path = PORTRAIT_DIR + "suspicious_uncle_neutral.png"
	var tex := load(path) as Texture2D
	_cache[key] = tex
	return tex
