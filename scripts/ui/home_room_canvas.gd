class_name HomeRoomCanvas
extends Control
## Procedural 2:1 isometric comic-noir room renderer for Ren's cramped flat at night.

const ROOM_W := 230
const ROOM_H := 185

const INK := Color("#16141a")
const INK_LINE := Color("#25222d")
const SHADOW_FLOOR := Color(0.06, 0.05, 0.08, 0.50)

const WALL_LEFT := Color("#4b4958")
const WALL_RIGHT := Color("#373542")
const WALL_TRIM := Color("#272530")
const WALL_TOP_CAP := Color("#666375")

const FLOOR_A := Color("#302a30")
const FLOOR_B := Color("#29242a")
const FLOOR_LINE := Color("#1f1b21")

const ORANGE_HI := Color("#f59d56")
const ORANGE_MID := Color("#e8792b")
const ORANGE_DARK := Color("#b35215")

var rent_paid: bool = false:
	set(value):
		if rent_paid != value:
			rent_paid = value
			_rebuild_room()
			queue_redraw()

var _room_tex: ImageTexture
var _ren_tex: Texture2D
var _rain_phase: float = 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ren_tex = load("res://assets/sprites/ren_token.png") as Texture2D
	_rebuild_room()


func _process(delta: float) -> void:
	if not visible or GameState.debug_shot_mode:
		return
	_rain_phase = fmod(_rain_phase + delta * 18.0, 18.0)
	queue_redraw()


func _draw() -> void:
	if _room_tex == null:
		return
	var panel_rect := Rect2(Vector2.ZERO, size)
	draw_rect(panel_rect, Color("#111016"), true)

	var scale_f := floorf(minf(size.x / float(ROOM_W), size.y / float(ROOM_H)))
	if scale_f < 1.0:
		scale_f = minf(size.x / float(ROOM_W), size.y / float(ROOM_H))
	var draw_size := Vector2(float(ROOM_W), float(ROOM_H)) * scale_f
	var origin := (size - draw_size) * 0.5
	draw_texture_rect(_room_tex, Rect2(origin, draw_size), false)

	# Subtle animated rain glint clipped strictly inside the sloped window glass
	for i in range(4):
		var s := 3 + i * 4
		var gx := 42.0 + float(s * 2)
		var gy_top := 68.0 - float(s) + 3.0
		var drop_y := fmod(_rain_phase + float(i) * 5.0, 16.0)
		var p0 := origin + Vector2(gx, gy_top + drop_y) * scale_f
		var p1 := p0 + Vector2(-1.5 * scale_f, 3.5 * scale_f)
		draw_line(p0, p1, Color(0.75, 0.85, 0.96, 0.35), maxf(1.0, scale_f * 0.5))

	# Place Ren standing in the clear floor lane beside the table & mattress
	if _ren_tex != null:
		var ren_size := Vector2(48.0, 64.0) * (scale_f * 0.78)
		var ren_anchor := origin + Vector2(108.0, 144.0) * scale_f
		var ren_pos := ren_anchor - Vector2(ren_size.x * 0.5, ren_size.y * 0.88)
		draw_texture_rect(_ren_tex, Rect2(ren_pos, ren_size), false)

	# Crisp comic panel border
	draw_rect(panel_rect, INK, false, 4.0)
	draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color("#4e4a59"), false, 1.5)


func _rebuild_room() -> void:
	var img := Image.create(ROOM_W, ROOM_H, false, Image.FORMAT_RGBA8)
	img.fill(Color("#111016"))

	# Room origin: top vertex of 4x4 iso floor (each tile = 48x24 px -> 2:1)
	var top_x := 115
	var top_y := 76
	var half_w := 96  # 4 tiles * 24
	var half_h := 48  # 4 tiles * 12
	var wall_h := 66

	_draw_room_walls(img, top_x, top_y, half_w, half_h, wall_h)
	_draw_room_floor(img, top_x, top_y, half_w, half_h)
	_draw_window_rain_neon(img, top_x, top_y)
	_draw_fridge_with_notice(img, top_x + 44, top_y + 27)
	_draw_mattress(img, top_x - 44, top_y + 49)
	_draw_table_with_coins(img, top_x + 28, top_y + 62)

	_room_tex = ImageTexture.create_from_image(img)


func _draw_room_walls(
	img: Image, top_x: int, top_y: int, half_w: int, half_h: int, wall_h: int
) -> void:
	for dx in range(half_w):
		var x := top_x - half_w + dx
		var y_bot := top_y + half_h - int(dx / 2)
		var y_top := y_bot - wall_h
		for y in range(y_top, y_bot):
			var col := WALL_LEFT
			if y >= y_bot - 5:
				col = WALL_TRIM
			elif y < y_top + 2:
				col = WALL_TOP_CAP
			img.set_pixel(x, y, col)
		img.set_pixel(x, y_top, INK)
		img.set_pixel(x, y_bot, INK)

	for dx in range(half_w):
		var x := top_x + dx
		var y_bot := top_y + int(dx / 2)
		var y_top := y_bot - wall_h
		for y in range(y_top, y_bot):
			var col := WALL_RIGHT
			if y >= y_bot - 5:
				col = WALL_TRIM.darkened(0.2)
			elif y < y_top + 2:
				col = WALL_TOP_CAP.darkened(0.2)
			img.set_pixel(x, y, col)
		img.set_pixel(x, y_top, INK)
		img.set_pixel(x, y_bot, INK)

	for y in range(top_y - wall_h, top_y + 1):
		img.set_pixel(top_x, y, INK_LINE)
	for y in range(top_y + half_h - wall_h, top_y + half_h + 1):
		img.set_pixel(top_x - half_w, y, INK)
		img.set_pixel(top_x + half_w - 1, y, INK)


func _draw_room_floor(
	img: Image, top_x: int, top_y: int, half_w: int, half_h: int
) -> void:
	for dy in range(half_h * 2):
		var y := top_y + dy
		var span := (dy + 1) * 2 if dy < half_h else (half_h * 2 - dy) * 2
		for dx in range(-span, span):
			var x := top_x + dx
			var u := int(floor(float(dx) / 24.0 + float(dy) / 12.0))
			var v := int(floor(float(dy) / 12.0 - float(dx) / 24.0))
			var col := FLOOR_A if ((u + v) % 2 == 0) else FLOOR_B
			if (u + v) % 4 == 0 and (dy % 6 == 0):
				col = FLOOR_LINE
			img.set_pixel(x, y, col)

	for i in range(half_h):
		var lx := top_x - half_w + i * 2
		var ly := top_y + half_h + i
		var rx := top_x + i * 2
		var ry := top_y + half_h * 2 - 1 - i
		for k in range(2):
			_fill_rect(img, lx + k, ly, 1, 6, Color("#201c24"))
			_fill_rect(img, rx + k, ry, 1, 6, Color("#17141a"))
			img.set_pixel(lx + k, ly + 6, INK)
			img.set_pixel(rx + k, ry + 6, INK)

	# Warm woven rug under the table area
	_fill_iso_diamond(
		img, top_x + 4, top_y + half_h + 6, 26, Color("#46393c"), Color("#63463d")
	)


func _draw_window_rain_neon(img: Image, top_x: int, top_y: int) -> void:
	var wx0 := top_x - 74
	var wy0 := top_y - 10
	var steps := 18
	var win_h := 32

	for s in range(-1, steps + 1):
		var x := wx0 + s * 2
		var y_top := wy0 - s
		_fill_rect(img, x, y_top - 2, 2, win_h + 5, Color("#262430"))
		_fill_rect(img, x, y_top + win_h + 1, 2, 2, Color("#6a6878"))

	for s in range(steps):
		var x := wx0 + s * 2
		var y_top := wy0 - s
		for py in range(win_h):
			var col := Color("#161b2a")
			if py > win_h - 10:
				col = Color("#2e2128")
			if s >= 11 and s <= 15 and py >= 16 and py <= 26:
				col = ORANGE_MID if (py % 3 != 0) else ORANGE_HI
			elif s == 8 or py == 15:
				col = Color("#2b2936")
			img.set_pixel(x, y_top + py, col)
			img.set_pixel(x + 1, y_top + py, col)

	for r in range(5):
		var rx := wx0 + 4 + r * 6
		var ry := wy0 - 2 - r * 2 + (r % 2) * 5
		for k in range(5):
			var px := rx - k
			var py := ry + k * 2
			if py >= wy0 - 16 and py < wy0 + 26:
				img.set_pixel(px, py, Color("#7387a6"))

	for s in range(steps):
		var x := wx0 + s * 2
		var y_base := wy0 - s + win_h + 4
		_fill_rect(img, x, y_base, 2, 4, Color(0.55, 0.34, 0.25, 0.55))


func _draw_fridge_with_notice(img: Image, cx: int, bottom_y: int) -> void:
	_fill_iso_diamond(img, cx + 2, bottom_y + 2, 14, SHADOW_FLOOR, SHADOW_FLOOR)
	_draw_small_iso_box(
		img, cx, bottom_y, 14, 46,
		Color("#d6d3cb"), Color("#a6a39d"), Color("#72706c"), INK
	)
	_draw_2to1_segment(img, cx - 1, bottom_y - 46 - 7, -6, 1, Color("#eeebe4"))
	for s in range(6):
		var sx := cx - 12 + s * 2
		var sy := bottom_y - 34 + s
		_fill_rect(img, sx, sy, 2, 1, INK_LINE)
	_fill_rect(img, cx - 4, bottom_y - 29, 2, 8, Color("#565864"))
	_fill_rect(img, cx - 4, bottom_y - 41, 2, 5, Color("#565864"))

	# Orange Rent Notice pinned on the fridge door
	for s in range(4):
		var nx := cx - 11 + s * 2
		var ny := bottom_y - 26 + s
		var paper_col := Color("#a8a39a") if rent_paid else ORANGE_MID
		_fill_rect(img, nx, ny, 2, 9, paper_col)
		_fill_rect(img, nx, ny, 2, 2, Color("#dcd7cc") if rent_paid else ORANGE_HI)
	_fill_rect(img, cx - 8, bottom_y - 25, 2, 2, INK)
	if rent_paid:
		_fill_rect(img, cx - 10, bottom_y - 21, 6, 2, Color("#3a6e4c"))
	else:
		_fill_rect(img, cx - 10, bottom_y - 21, 5, 1, INK)


func _draw_mattress(img: Image, cx: int, bottom_y: int) -> void:
	_fill_iso_diamond(img, cx + 2, bottom_y + 2, 24, SHADOW_FLOOR, SHADOW_FLOOR)
	_draw_small_iso_box(
		img, cx, bottom_y, 22, 4,
		Color("#5a473a"), Color("#47362c"), Color("#33261f"), INK
	)
	_draw_small_iso_box(
		img, cx, bottom_y - 4, 21, 6,
		Color("#c7c2b7"), Color("#979288"), Color("#6b6760"), INK
	)
	_draw_small_iso_box(
		img, cx + 6, bottom_y - 5, 13, 4,
		Color("#46495c"), Color("#343747"), Color("#242632"), INK
	)
	_draw_small_iso_box(
		img, cx - 9, bottom_y - 10, 8, 4,
		Color("#e8e4da"), Color("#bdb8ae"), Color("#8e8a82"), INK
	)


func _draw_table_with_coins(img: Image, cx: int, bottom_y: int) -> void:
	_fill_iso_diamond(img, cx + 3, bottom_y + 2, 16, SHADOW_FLOOR, SHADOW_FLOOR)
	var leg_col := Color("#4d382b")
	var leg_dark := Color("#36261d")
	_fill_rect_outlined(img, cx - 12, bottom_y - 16, 3, 14, leg_col, INK)
	_fill_rect_outlined(img, cx + 9, bottom_y - 16, 3, 14, leg_dark, INK)
	_fill_rect_outlined(img, cx - 1, bottom_y - 11, 3, 13, leg_col, INK)

	_draw_small_iso_box(
		img, cx, bottom_y - 14, 16, 4,
		Color("#9c724d"), Color("#785538"), Color("#543a26"), INK
	)
	_draw_2to1_segment(img, cx - 1, bottom_y - 26, -7, 1, Color("#bc8e63"))

	# Coins & notepad on tabletop (completely visible beside Ren)
	_fill_rect_outlined(img, cx - 6, bottom_y - 22, 5, 3, ORANGE_HI, INK)
	_fill_rect_outlined(img, cx - 6, bottom_y - 24, 5, 2, Color("#ffe3b8"), INK)
	_fill_rect(img, cx + 2, bottom_y - 20, 3, 2, ORANGE_MID)
	_fill_rect(img, cx + 6, bottom_y - 22, 3, 2, ORANGE_HI)
	_fill_rect_outlined(img, cx - 1, bottom_y - 25, 5, 4, Color("#dcd7cc"), INK)
	_fill_rect(img, cx, bottom_y - 24, 3, 1, ORANGE_MID)


func _fill_iso_diamond(
	img: Image, cx: int, cy: int, half_h: int, fill: Color, rim: Color
) -> void:
	for dy in range(-half_h, half_h):
		var row := dy + half_h
		var hw := (row + 1) * 2 if dy < 0 else (half_h * 2 - row) * 2
		for dx in range(-hw, hw):
			var px := cx + dx
			var py := cy + dy
			if px < 0 or py < 0 or px >= img.get_width() or py >= img.get_height():
				continue
			var is_rim := (dy < -half_h + 2 or dx <= -hw + 1 or dx >= hw - 2)
			var dst := img.get_pixel(px, py)
			var src := rim if is_rim else fill
			img.set_pixel(px, py, dst.blend(src) if src.a < 1.0 else src)


func _draw_2to1_segment(
	img: Image, x0: int, y0: int, steps: int, dy_dir: int, col: Color
) -> void:
	var dir_x := 1 if steps >= 0 else -1
	for s in range(absi(steps)):
		var px := x0 + s * 2 * dir_x
		var py := y0 + s * dy_dir
		if px >= 0 and px + 1 < img.get_width() and py >= 0 and py < img.get_height():
			img.set_pixel(px, py, col)
			img.set_pixel(px + dir_x, py, col)


func _draw_small_iso_box(
	img: Image,
	cx: int,
	bottom_y: int,
	half_w: int,
	height_px: int,
	top_col: Color,
	left_col: Color,
	right_col: Color,
	outline: Color
) -> void:
	var half_h := half_w / 2
	var top_cy := bottom_y - half_h - height_px
	for i in range(half_h):
		var lx_a := cx - half_w + i * 2
		var lx_b := lx_a + 1
		var y_top_l := top_cy + i
		for x in [lx_a, lx_b]:
			for y in range(y_top_l, y_top_l + height_px):
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					img.set_pixel(x, y, left_col)
			if x >= 0 and y_top_l + height_px - 1 < img.get_height():
				img.set_pixel(x, y_top_l + height_px - 1, outline)
			if i == 0:
				for y in range(y_top_l, y_top_l + height_px):
					if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
						img.set_pixel(x, y, outline)
		var rx_a := cx + i * 2
		var rx_b := rx_a + 1
		var y_top_r := top_cy + half_h - 1 - i
		for x in [rx_a, rx_b]:
			for y in range(y_top_r, y_top_r + height_px):
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					img.set_pixel(x, y, right_col)
			if x >= 0 and y_top_r + height_px - 1 < img.get_height():
				img.set_pixel(x, y_top_r + height_px - 1, outline)
			if i == half_h - 1:
				for y in range(y_top_r, y_top_r + height_px):
					if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
						img.set_pixel(x, y, outline)
	_fill_iso_diamond(img, cx, top_cy, half_h, top_col, outline)


func _fill_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for py in range(maxi(0, y), mini(img.get_height(), y + h)):
		for px in range(maxi(0, x), mini(img.get_width(), x + w)):
			var dst := img.get_pixel(px, py)
			img.set_pixel(px, py, dst.blend(col) if col.a < 1.0 else col)


func _fill_rect_outlined(
	img: Image, x: int, y: int, w: int, h: int, fill: Color, border: Color
) -> void:
	_fill_rect(img, x, y, w, h, border)
	if w > 2 and h > 2:
		_fill_rect(img, x + 1, y + 1, w - 2, h - 2, fill)
