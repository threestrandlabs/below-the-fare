extends SceneTree
## Generates original 2:1 isometric ink-wash tiles, Ren token, and surface_tileset.tres.
## Run: godot --headless --path . --script res://tools/generate_art.gd

const INK := Color("#16141a")
const INK_SOFT := Color("#2a2730")
const SHADOW_CAST := Color(0.08, 0.07, 0.10, 0.42)

const ORANGE_HI := Color("#f59d56")
const ORANGE_MID := Color("#e8792b")
const ORANGE_DARK := Color("#b35215")
const ORANGE_LINE := Color("#5e290c")

const WALL_TOP := Color("#dad6ce")
const WALL_LEFT := Color("#aca8a0")
const WALL_RIGHT := Color("#787570")

const CONCRETE_TOP := Color("#c6c2ba")
const CONCRETE_LEFT := Color("#96938c")
const CONCRETE_RIGHT := Color("#666460")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/tiles"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/sprites"))

	var floors_img := _build_floors_atlas()
	var props_img := _build_props_atlas()
	var ren_img := _build_ren_token()

	floors_img.save_png("res://assets/tiles/surface_floors.png")
	props_img.save_png("res://assets/tiles/surface_props.png")
	ren_img.save_png("res://assets/sprites/ren_token.png")
	_build_opponent_token(&"debt_collector").save_png("res://assets/sprites/token_debt_collector.png")
	_build_opponent_token(&"rival_rider").save_png("res://assets/sprites/token_rival_rider.png")
	_build_opponent_token(&"suspicious_uncle").save_png("res://assets/sprites/token_suspicious_uncle.png")

	var err := _save_tileset(floors_img, props_img)
	print("Generated art & tileset: ", error_string(err))
	quit(0 if err == OK else 1)


func _build_floors_atlas() -> Image:
	var cols := 6
	var img := Image.create(cols * 64, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# 0: Wet street asphalt (subtle rain sheen, no repetitive stamped blobs)
	_fill_iso_diamond(img, 0, 0, Color("#49474f"), Color("#3e3c44"))
	_draw_iso_edge_outline(img, 0, 0, Color("#2a2830"))
	_draw_2to1_segment(img, 20, 14, 5, 1, Color("#575560"))
	_draw_2to1_segment(img, 36, 18, -4, 1, Color("#35333a"))

	# 1: Void deck concrete slab
	_fill_iso_diamond(img, 64, 0, Color("#8f8c85"), Color("#7c7972"))
	_draw_iso_edge_outline(img, 64, 0, Color("#3a3836"))
	_draw_2to1_segment(img, 80, 8, 15, 1, Color("#67645e"))
	_draw_2to1_segment(img, 112, 8, -15, 1, Color("#67645e"))

	# 2: Hawker centre tiled floor
	_fill_iso_diamond(img, 128, 0, Color("#a09a90"), Color("#878177"))
	_draw_iso_checker(img, 128, 0, Color("#a09a90"), Color("#878177"))
	_draw_iso_edge_outline(img, 128, 0, Color("#3d3a36"))

	# 3: Narrow alley / storm drain
	_fill_iso_diamond(img, 192, 0, Color("#403e44"), Color("#323036"))
	_draw_iso_edge_outline(img, 192, 0, INK_SOFT)
	for g in range(3):
		_draw_2to1_segment(img, 214 + g * 4, 14 + g * 2, 6, 1, Color("#1f1e24"))

	# 4: Noodle stall rest spot (warm plaza + orange mat accent)
	_fill_iso_diamond(img, 256, 0, Color("#9c9386"), Color("#877e72"))
	_draw_iso_edge_outline(img, 256, 0, INK_SOFT)
	_fill_sub_diamond(img, 256 + 32, 16, 14, ORANGE_MID, ORANGE_HI)
	_fill_sub_diamond(img, 256 + 32, 16, 8, Color("#c7bfb2"), Color("#ded8cc"))

	# 5: Lift lobby threshold (metal plate + orange floor arrow)
	_fill_iso_diamond(img, 320, 0, Color("#6a6970"), Color("#56555c"))
	_draw_iso_edge_outline(img, 320, 0, INK)
	_fill_sub_diamond(img, 320 + 32, 16, 10, ORANGE_MID, ORANGE_HI)
	_fill_sub_diamond(img, 320 + 32, 16, 4, Color("#ffe3b8"), ORANGE_HI)

	return img


func _build_props_atlas() -> Image:
	var cols := 7
	var img := Image.create(cols * 64, 80, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# 0: Shophouse block (tall 3-tone iso prism + shuttered windows)
	_draw_iso_box(img, 0, 80, 44, WALL_TOP, WALL_LEFT, WALL_RIGHT, INK)
	_draw_shophouse_details(img, 0, 80)

	# 1: Void deck concrete pillar + half-wall
	_draw_iso_box(img, 64, 80, 38, CONCRETE_TOP, CONCRETE_LEFT, CONCRETE_RIGHT, INK)
	_draw_pillar_details(img, 64, 80)

	# 2: Hawker food stall with orange-trimmed awning
	_draw_iso_box(img, 128, 80, 18, Color("#b5b0a8"), Color("#86827b"), Color("#5c5954"), INK)
	_draw_hawker_awning(img, 128, 80)

	# 3: Late-night noodle stall (orange lantern + steam bowl sign)
	_draw_iso_box(img, 192, 80, 18, Color("#b8afa2"), Color("#877f75"), Color("#5c564f"), INK)
	_draw_noodle_stall_details(img, 192, 80)

	# 4: Lift lobby wall + metal doors + orange call indicator
	_draw_iso_box(img, 256, 80, 42, Color("#b9b8be"), Color("#88878f"), Color("#5a5961"), INK)
	_draw_lift_lobby_details(img, 256, 80)

	# 5: Potted fern (terracotta pot + connected arching fronds)
	_draw_potted_fern(img, 320, 80)

	# 6: Street bollard + delivery crates with orange tape
	_draw_crates_and_bollard(img, 384, 80)

	return img


func _build_ren_token() -> Image:
	var img := Image.create(48, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Ground contact shadow
	_fill_ellipse(img, 24, 56, 13, 6, SHADOW_CAST)

	# Legs and sneakers (staggered iso stance)
	_fill_rect_outlined(img, 17, 43, 6, 12, Color("#2a2c38"), INK)
	_fill_rect_outlined(img, 25, 43, 6, 12, Color("#20222c"), INK)
	_fill_rect_outlined(img, 16, 52, 7, 4, Color("#dcd8cf"), INK)
	_fill_rect_outlined(img, 25, 52, 7, 4, Color("#b8b4ac"), INK)

	# Orange delivery backpack on back-left (visible in 3/4 iso)
	_fill_rect_outlined(img, 9, 25, 11, 16, ORANGE_MID, INK)
	_fill_rect(img, 10, 26, 9, 4, ORANGE_HI)
	_fill_rect(img, 10, 36, 9, 4, ORANGE_DARK)
	_fill_rect(img, 11, 31, 7, 2, Color("#f2ede4"))

	# Rider jacket torso
	_fill_rect_outlined(img, 17, 26, 15, 18, Color("#3a3946"), INK)
	_fill_rect(img, 18, 27, 6, 14, Color("#4b4a5a"))
	_fill_rect(img, 25, 27, 6, 15, Color("#2b2a34"))
	# Reflective chest strip
	_fill_rect(img, 24, 31, 7, 2, ORANGE_HI)

	# Head + Helmet (slightly chamfered silhouette)
	_fill_rect_outlined(img, 16, 10, 17, 16, Color("#dcd8cf"), INK)
	img.set_pixel(16, 10, Color(0, 0, 0, 0))
	img.set_pixel(32, 10, Color(0, 0, 0, 0))
	img.set_pixel(17, 11, INK)
	img.set_pixel(31, 11, INK)
	_fill_rect(img, 17, 11, 8, 6, Color("#eeebe3"))
	_fill_rect(img, 26, 12, 6, 12, Color("#b2aea6"))
	# Helmet stripe + dark visor
	_fill_rect(img, 20, 11, 7, 3, ORANGE_MID)
	_fill_rect(img, 22, 17, 10, 6, Color("#1c1b24"))
	_fill_rect(img, 23, 18, 4, 2, Color("#6a7388"))

	return img


func _build_opponent_token(kind: StringName) -> Image:
	var img := Image.create(48, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_ellipse(img, 24, 56, 13, 6, SHADOW_CAST)

	# Boots / stance
	_fill_rect_outlined(img, 17, 43, 6, 12, Color("#24222c"), INK)
	_fill_rect_outlined(img, 25, 43, 6, 12, Color("#1b1922"), INK)
	_fill_rect_outlined(img, 16, 52, 7, 4, Color("#4a4854"), INK)
	_fill_rect_outlined(img, 25, 52, 7, 4, Color("#35333d"), INK)

	match kind:
		&"debt_collector":
			# Trench coat + clipboard
			_fill_rect_outlined(img, 15, 25, 18, 20, Color("#2e2c38"), INK)
			_fill_rect(img, 21, 27, 5, 14, Color("#d8d3c8"))
			_fill_rect(img, 22, 29, 3, 7, ORANGE_MID)
			_fill_rect_outlined(img, 30, 30, 7, 10, Color("#8b7f70"), INK)
			_fill_rect(img, 31, 31, 5, 2, ORANGE_HI)
			_fill_rect_outlined(img, 18, 12, 12, 13, Color("#cfc7ba"), INK)
			_fill_rect(img, 18, 11, 12, 4, INK)
			_fill_rect(img, 20, 17, 9, 2, Color("#2a2834"))
		&"rival_rider":
			# Street jacket + orange scarf + dark visor helmet
			_fill_rect_outlined(img, 16, 26, 16, 18, Color("#33313d"), INK)
			_fill_rect(img, 17, 25, 14, 4, ORANGE_MID)
			_fill_rect_outlined(img, 16, 10, 16, 15, Color("#3c3a48"), INK)
			_fill_rect(img, 18, 12, 12, 3, ORANGE_HI)
			_fill_rect(img, 19, 17, 11, 5, Color("#18171f"))
		_:
			# Hawker stall uncle: singlet, apron, shoulder towel
			_fill_rect_outlined(img, 16, 26, 16, 18, Color("#8d8880"), INK)
			_fill_rect(img, 18, 30, 12, 12, Color("#d8d3c8"))
			_fill_rect(img, 15, 25, 6, 10, ORANGE_HI)
			_fill_rect_outlined(img, 18, 12, 13, 13, Color("#c7bdb0"), INK)
			_fill_rect(img, 18, 11, 13, 4, Color("#76727a"))

	return img


func _save_tileset(floors_img: Image, props_img: Image) -> Error:
	var tile_set := TileSet.new()
	tile_set.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	tile_set.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	tile_set.tile_size = Vector2i(64, 32)

	var floor_source := TileSetAtlasSource.new()
	floor_source.texture = load("res://assets/tiles/surface_floors.png")
	floor_source.texture_region_size = Vector2i(64, 32)
	tile_set.add_source(floor_source, 0)
	var floor_cols := floors_img.get_width() / 64
	for col in range(floor_cols):
		floor_source.create_tile(Vector2i(col, 0))

	var prop_source := TileSetAtlasSource.new()
	prop_source.texture = load("res://assets/tiles/surface_props.png")
	prop_source.texture_region_size = Vector2i(64, 80)
	tile_set.add_source(prop_source, 1)
	var prop_cols := props_img.get_width() / 64
	for col in range(prop_cols):
		prop_source.create_tile(Vector2i(col, 0))
		var data := prop_source.get_tile_data(Vector2i(col, 0), 0)
		data.texture_origin = Vector2i(0, 24)

	return ResourceSaver.save(tile_set, "res://assets/tiles/surface_tileset.tres")


func _fill_iso_diamond(img: Image, ox: int, oy: int, col_a: Color, col_b: Color) -> void:
	for y in range(32):
		var half_w := (y + 1) * 2 if y < 16 else (32 - y) * 2
		var x_start := 32 - half_w
		var x_end := 32 + half_w - 1
		for x in range(x_start, x_end + 1):
			var dither := ((x + y * 2) % 7 == 0)
			img.set_pixel(ox + x, oy + y, col_b if dither else col_a)


func _draw_iso_checker(img: Image, ox: int, oy: int, col_a: Color, col_b: Color) -> void:
	for y in range(32):
		var half_w := (y + 1) * 2 if y < 16 else (32 - y) * 2
		for x in range(32 - half_w, 32 + half_w):
			var u := int(floor((float(x - 32) / 32.0 + float(y) / 16.0)))
			var v := int(floor((float(y) / 16.0 - float(x - 32) / 32.0)))
			var c := col_a if ((u + v) % 2 == 0) else col_b
			img.set_pixel(ox + x, oy + y, c)


func _draw_iso_edge_outline(img: Image, ox: int, oy: int, line_col: Color) -> void:
	for i in range(16):
		var dx := i * 2
		img.set_pixel(ox + 30 - dx, oy + i, line_col)
		img.set_pixel(ox + 31 - dx, oy + i, line_col)
		img.set_pixel(ox + 32 + dx, oy + i, line_col)
		img.set_pixel(ox + 33 + dx, oy + i, line_col)
		img.set_pixel(ox + dx, oy + 16 + i, line_col)
		img.set_pixel(ox + dx + 1, oy + 16 + i, line_col)
		img.set_pixel(ox + 62 - dx, oy + 16 + i, line_col)
		img.set_pixel(ox + 63 - dx, oy + 16 + i, line_col)


func _fill_sub_diamond(
	img: Image, cx: int, cy: int, half_h: int, fill: Color, rim: Color
) -> void:
	for dy in range(-half_h, half_h):
		var row := dy + half_h
		var hw := (row + 1) * 2 if dy < 0 else (half_h * 2 - row) * 2
		for dx in range(-hw, hw):
			var is_rim := (dy < -half_h + 2 or dx <= -hw + 1 or dx >= hw - 2)
			img.set_pixel(cx + dx, cy + dy, rim if is_rim else fill)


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


func _draw_iso_box(
	img: Image,
	ox: int,
	bottom_y: int,
	height_px: int,
	top_col: Color,
	left_col: Color,
	right_col: Color,
	outline: Color
) -> void:
	var top_base_y := bottom_y - 32 - height_px
	# Contact shadow on floor edge
	for y in range(bottom_y - 32, bottom_y):
		var ly := y - (bottom_y - 32)
		var hw := (ly + 1) * 2 if ly < 16 else (32 - ly) * 2
		for x in range(32 - hw, 32 + hw):
			var px := ox + x
			if px >= 0 and px < img.get_width() and y < img.get_height():
				if ly >= 16:
					img.set_pixel(px, y, SHADOW_CAST)

	# Left and right extruded faces
	for i in range(16):
		var lx_a := i * 2
		var lx_b := i * 2 + 1
		var y_top_l := top_base_y + 16 + i
		for x in [lx_a, lx_b]:
			for y in range(y_top_l, y_top_l + height_px):
				img.set_pixel(ox + x, y, left_col)
			# Left outer edge and bottom edge
			img.set_pixel(ox + x, y_top_l + height_px - 1, outline)
			if i == 0:
				for y in range(y_top_l, y_top_l + height_px):
					img.set_pixel(ox + x, y, outline)

		var rx_a := 32 + i * 2
		var rx_b := 33 + i * 2
		var y_top_r := top_base_y + 31 - i
		for x in [rx_a, rx_b]:
			for y in range(y_top_r, y_top_r + height_px):
				img.set_pixel(ox + x, y, right_col)
			img.set_pixel(ox + x, y_top_r + height_px - 1, outline)
			if i == 15:
				for y in range(y_top_r, y_top_r + height_px):
					img.set_pixel(ox + x, y, outline)

	# Top diamond face
	_fill_iso_diamond(img, ox, top_base_y, top_col, top_col.darkened(0.05))
	_draw_iso_edge_outline(img, ox, top_base_y, outline)
	# Subtle 1px rim highlight on top-left crest
	_draw_2to1_segment(img, ox + 30, top_base_y + 1, -14, 1, top_col.lightened(0.18))


func _draw_shophouse_details(img: Image, ox: int, bottom_y: int) -> void:
	# Left-face upper louvered shuttered window & lower shopfront shutter
	for s in range(6):
		var wx := ox + 8 + s * 2
		var wy := bottom_y - 50 + s
		_fill_rect(img, wx, wy, 2, 10, Color("#3a3842"))
		if s % 2 == 0:
			_fill_rect(img, wx, wy + 2, 2, 6, Color("#565362"))
	# Orange neon signboard on left face
	for s in range(5):
		_fill_rect(img, ox + 10 + s * 2, bottom_y - 31 + s, 2, 5, ORANGE_MID)
	_fill_rect(img, ox + 12, bottom_y - 29, 6, 2, ORANGE_HI)
	# Right-face shutter slats
	for s in range(6):
		var rx := ox + 40 + s * 2
		var ry := bottom_y - 45 - s
		_fill_rect(img, rx, ry, 2, 10, Color("#2b2932"))


func _draw_pillar_details(img: Image, ox: int, bottom_y: int) -> void:
	# Concrete void-deck pillar: stepped base plinth + dark recessed notch + orange block number
	for s in range(16):
		_fill_rect(img, ox + s * 2, bottom_y - 20 + s, 2, 5, Color("#494745"))
		_fill_rect(img, ox + 32 + s * 2, bottom_y - 5 - s, 2, 5, Color("#363433"))
		_fill_rect(img, ox + s * 2, bottom_y - 48 + s, 2, 3, Color("#62605b"))
		_fill_rect(img, ox + 32 + s * 2, bottom_y - 33 - s, 2, 3, Color("#464440"))
	for s in range(4):
		_fill_rect(img, ox + 12 + s * 2, bottom_y - 36 + s, 2, 6, ORANGE_MID)


func _draw_hawker_awning(img: Image, ox: int, bottom_y: int) -> void:
	# Support poles + sloped corrugated awning with orange accent trim
	_fill_rect(img, ox + 4, bottom_y - 46, 2, 24, INK)
	_fill_rect(img, ox + 58, bottom_y - 46, 2, 24, INK)
	_draw_iso_box(
		img, ox, bottom_y - 24, 6, Color("#d4cfc6"), ORANGE_MID, ORANGE_DARK, INK
	)


func _draw_noodle_stall_details(img: Image, ox: int, bottom_y: int) -> void:
	_fill_rect(img, ox + 4, bottom_y - 46, 2, 24, INK)
	_fill_rect(img, ox + 58, bottom_y - 46, 2, 24, INK)
	_draw_iso_box(
		img, ox, bottom_y - 24, 7, ORANGE_HI, ORANGE_MID, ORANGE_DARK, INK
	)
	# Glowing hanging lantern
	_fill_rect_outlined(img, ox + 28, bottom_y - 28, 8, 9, ORANGE_HI, INK)
	_fill_rect(img, ox + 30, bottom_y - 26, 4, 5, Color("#fff0c4"))
	# Two small hawker stools in front
	_fill_rect_outlined(img, ox + 16, bottom_y - 11, 5, 5, Color("#857b70"), INK)
	_fill_rect_outlined(img, ox + 42, bottom_y - 11, 5, 5, Color("#70675e"), INK)


func _draw_lift_lobby_details(img: Image, ox: int, bottom_y: int) -> void:
	# Metallic lift double doors on left face
	for s in range(8):
		var dx := ox + 8 + s * 2
		var dy := bottom_y - 44 + s
		_fill_rect(img, dx, dy, 2, 24, Color("#4c4c56") if s != 4 else INK)
	# Orange illuminated floor indicator / button panel
	_fill_rect_outlined(img, ox + 27, bottom_y - 31, 4, 6, ORANGE_MID, INK)
	_fill_rect(img, ox + 28, bottom_y - 30, 2, 2, Color("#ffe3b8"))


func _draw_potted_fern(img: Image, ox: int, bottom_y: int) -> void:
	# Grounded contact shadow + compact half-tile terracotta planter
	_fill_ellipse(img, ox + 32, bottom_y - 14, 15, 7, SHADOW_CAST)
	_draw_small_iso_box(
		img, ox + 32, bottom_y - 4, 14, 12,
		Color("#4a3a30"), Color("#9a654a"), Color("#6d4534"), INK
	)
	# Lighter rim on planter
	_draw_2to1_segment(img, ox + 31, bottom_y - 30, -6, 1, Color("#be8162"))
	_draw_2to1_segment(img, ox + 32, bottom_y - 30, 6, 1, Color("#be8162"))
	# Connected arching fern fronds (guide.md 8.12: no detached cubes!)
	var cx := ox + 32
	var base_y := bottom_y - 28
	var frond_offsets := [
		[-18, -5], [-14, -12], [-8, -17], [0, -20], [8, -17], [14, -12], [18, -5],
		[-11, -3], [11, -3], [-4, -9], [4, -9]
	]
	for off in frond_offsets:
		var tx: int = off[0]
		var ty: int = off[1]
		for step in range(11):
			var t := float(step) / 10.0
			var fx := int(round(cx + tx * t))
			var arch := sin(t * PI) * 6.0
			var fy := int(round(base_y + ty * t - arch + t * t * 7.0))
			var leaf_col := Color("#466e4c") if t > 0.35 else Color("#2f4e37")
			if t > 0.7:
				leaf_col = Color("#6a9a65")
			_fill_rect(img, fx - 1, fy - 1, 3, 3, leaf_col)
			img.set_pixel(fx, fy - 2, Color("#1d2f22"))


func _draw_crates_and_bollard(img: Image, ox: int, bottom_y: int) -> void:
	_fill_ellipse(img, ox + 32, bottom_y - 14, 18, 9, SHADOW_CAST)
	# Compact delivery crate with orange parcel tape
	_draw_small_iso_box(
		img, ox + 26, bottom_y - 6, 14, 14,
		Color("#b2a28c"), Color("#8d7f6b"), Color("#615648"), INK
	)
	for s in range(5):
		_fill_rect(img, ox + 16 + s * 2, bottom_y - 23 + s, 2, 3, ORANGE_MID)
	# Slim street bollard with glowing orange cap beside it
	_fill_rect_outlined(img, ox + 41, bottom_y - 36, 8, 20, Color("#494952"), INK)
	_fill_rect(img, ox + 42, bottom_y - 34, 3, 16, Color("#63626e"))
	_fill_rect(img, ox + 42, bottom_y - 33, 6, 4, ORANGE_MID)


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
				img.set_pixel(x, y, left_col)
			img.set_pixel(x, y_top_l + height_px - 1, outline)
			if i == 0:
				for y in range(y_top_l, y_top_l + height_px):
					img.set_pixel(x, y, outline)
		var rx_a := cx + i * 2
		var rx_b := rx_a + 1
		var y_top_r := top_cy + half_h - 1 - i
		for x in [rx_a, rx_b]:
			for y in range(y_top_r, y_top_r + height_px):
				img.set_pixel(x, y, right_col)
			img.set_pixel(x, y_top_r + height_px - 1, outline)
			if i == half_h - 1:
				for y in range(y_top_r, y_top_r + height_px):
					img.set_pixel(x, y, outline)
	_fill_sub_diamond(img, cx, top_cy, half_h, top_col, outline)


func _fill_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for py in range(maxi(0, y), mini(img.get_height(), y + h)):
		for px in range(maxi(0, x), mini(img.get_width(), x + w)):
			img.set_pixel(px, py, col)


func _fill_rect_outlined(
	img: Image, x: int, y: int, w: int, h: int, fill: Color, border: Color
) -> void:
	_fill_rect(img, x, y, w, h, border)
	if w > 2 and h > 2:
		_fill_rect(img, x + 1, y + 1, w - 2, h - 2, fill)


func _fill_ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, col: Color) -> void:
	for dy in range(-ry, ry + 1):
		for dx in range(-rx, rx + 1):
			var nx := float(dx) / float(maxi(1, rx))
			var ny := float(dy) / float(maxi(1, ry))
			if nx * nx + ny * ny <= 1.0:
				var px := cx + dx
				var py := cy + dy
				if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
					img.set_pixel(px, py, col)
