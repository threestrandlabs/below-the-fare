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
	var opp_collector := _build_opponent_token(&"debt_collector")
	opp_collector.save_png("res://assets/sprites/token_debt_collector.png")
	var opp_rider := _build_opponent_token(&"rival_rider")
	opp_rider.save_png("res://assets/sprites/token_rival_rider.png")
	var opp_uncle := _build_opponent_token(&"suspicious_uncle")
	opp_uncle.save_png("res://assets/sprites/token_suspicious_uncle.png")

	var err := _save_tileset(floors_img, props_img)
	print("Generated art & tileset: ", error_string(err))
	quit(0 if err == OK else 1)


func _build_floors_atlas() -> Image:
	var cols := 6
	var img := Image.create(cols * 64, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# 0: Wet street asphalt (subtle rain sheen + faint lane dash)
	_fill_iso_diamond(img, 0, 0, Color("#504e58"), Color("#45434c"))
	_draw_iso_edge_outline(img, 0, 0, Color("#292730"))
	_draw_2to1_segment(img, 18, 14, 6, 1, Color("#62606e"))
	_draw_2to1_segment(img, 36, 18, -5, 1, Color("#3a3842"))

	# 1: Void deck concrete slab
	_fill_iso_diamond(img, 64, 0, Color("#96928b"), Color("#837f78"))
	_draw_iso_edge_outline(img, 64, 0, Color("#3c3a37"))
	_draw_2to1_segment(img, 80, 8, 15, 1, Color("#6e6b64"))
	_draw_2to1_segment(img, 112, 8, -15, 1, Color("#6e6b64"))

	# 2: Hawker centre tiled floor
	_fill_iso_diamond(img, 128, 0, Color("#aba499"), Color("#8f887e"))
	_draw_iso_checker(img, 128, 0, Color("#aba499"), Color("#8f887e"))
	_draw_iso_edge_outline(img, 128, 0, Color("#3d3a36"))

	# 3: Roadside storm drain grate (walkable concrete kerb + parallel cast-iron bars)
	_fill_iso_diamond(img, 192, 0, Color("#5b5962"), Color("#4b4952"))
	_draw_iso_edge_outline(img, 192, 0, INK_SOFT)
	_fill_sub_diamond(img, 192 + 32, 16, 11, Color("#19181f"), Color("#787682"))
	for g in range(4):
		var bx := 192 + 16 + g * 5
		var by := 16 - g * 2
		_draw_2to1_segment(img, bx, by, 6, 1, Color("#858390"))
		_draw_2to1_segment(img, bx, by - 1, 6, 1, Color("#b0aeb9"))

	# 4: Noodle stall rest spot (warm plaza + orange mat accent)
	_fill_iso_diamond(img, 256, 0, Color("#a39a8c"), Color("#8d8477"))
	_draw_iso_edge_outline(img, 256, 0, INK_SOFT)
	_fill_sub_diamond(img, 256 + 32, 16, 14, ORANGE_MID, ORANGE_HI)
	_fill_sub_diamond(img, 256 + 32, 16, 8, Color("#c7bfb2"), Color("#ded8cc"))

	# 5: Lift lobby threshold (metal plate + orange floor arrow)
	_fill_iso_diamond(img, 320, 0, Color("#74737b"), Color("#5f5e66"))
	_draw_iso_edge_outline(img, 320, 0, INK)
	_fill_sub_diamond(img, 320 + 32, 16, 10, ORANGE_MID, ORANGE_HI)
	_fill_sub_diamond(img, 320 + 32, 16, 4, Color("#ffe3b8"), ORANGE_HI)

	return img


func _build_props_atlas() -> Image:
	var cols := 8
	var img := Image.create(cols * 64, 80, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# 0: Shophouse front (tall 3-tone iso prism, awning ledge, shutters, orange neon sign)
	_draw_iso_box(img, 0, 80, 44, WALL_TOP, WALL_LEFT, WALL_RIGHT, INK)
	_draw_shophouse_details(img, 0, 80)

	# 1: Void deck concrete pillar (slimmer column on flared plinth + block number)
	_draw_void_deck_pillar(img, 64, 80)

	# 2: Hawker food stall with orange-trimmed awning & glowing lantern sign
	_draw_iso_box(img, 128, 80, 18, Color("#beb9b0"), Color("#8e8a82"), Color("#63605a"), INK)
	_draw_hawker_awning(img, 128, 80)

	# 3: Late-night noodle stall (orange lantern + steam pot + stools)
	_draw_iso_box(img, 192, 80, 18, Color("#c0b7aa"), Color("#8e867c"), Color("#635c55"), INK)
	_draw_noodle_stall_details(img, 192, 80)

	# 4: Lift lobby wall + metal doors + orange call indicator
	_draw_iso_box(img, 256, 80, 42, Color("#c2c1c7"), Color("#908f97"), Color("#605f68"), INK)
	_draw_lift_lobby_details(img, 256, 80)

	# 5: Potted fern (terracotta pot + connected arching fronds)
	_draw_potted_fern(img, 320, 80)

	# 6: Street bollard + delivery crates with orange tape
	_draw_crates_and_bollard(img, 384, 80)

	# 7: Bicycle rack with parked delivery bicycle
	_draw_bicycle_rack(img, 448, 80)

	return img


func _build_ren_token() -> Image:
	var img := Image.create(48, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Ground contact shadow (1-tile footprint anchor)
	_fill_ellipse(img, 24, 57, 13, 5, SHADOW_CAST)

	# Staggered walking/riding stance (dark trousers + boots with pale sole trim)
	_fill_rect_outlined(img, 17, 42, 6, 12, Color("#242632"), INK)
	_fill_rect_outlined(img, 25, 43, 6, 12, Color("#2f3140"), INK)
	_fill_rect_outlined(img, 16, 51, 7, 5, Color("#1b1a22"), INK)
	_fill_rect(img, 17, 54, 5, 1, Color("#c8c3b8"))
	_fill_rect_outlined(img, 25, 52, 8, 5, Color("#25242e"), INK)
	_fill_rect(img, 26, 55, 6, 1, Color("#dcd7cc"))

	# 3D isometric orange delivery box strapped on Ren's back-left
	_draw_small_iso_box(img, 13, 42, 8, 12, ORANGE_HI, ORANGE_MID, ORANGE_DARK, INK)
	_draw_2to1_segment(img, 7, 33, 3, 1, Color("#f5f0e6"))

	# Dark rider jacket torso + orange crossbody bag strap + front arm
	_fill_rect_outlined(img, 18, 26, 14, 18, Color("#36333f"), INK)
	_fill_rect(img, 19, 27, 6, 15, Color("#464354"))
	_fill_rect(img, 26, 27, 5, 16, Color("#26242e"))
	for s in range(6):
		_fill_rect(img, 20 + s * 2, 28 + s * 2, 2, 2, ORANGE_MID)
	_fill_rect(img, 21, 29, 2, 2, ORANGE_HI)
	# Front bent sleeve & dark glove
	_fill_rect_outlined(img, 28, 29, 6, 10, Color("#3b3948"), INK)
	_fill_rect_outlined(img, 30, 38, 4, 4, Color("#1d1c24"), INK)

	# Rounded open-face riding helmet (curved dome + tapered jaw, matches PortraitCanvas)
	_fill_rounded_head(img, 16, 8, 17, 17, Color("#dcd7cc"), Color("#a6a197"), INK)
	# Taper jaw corners so helmet + chin read as rounded head, not a box
	for erase_pt in [
		Vector2i(16, 8), Vector2i(17, 8), Vector2i(31, 8), Vector2i(32, 8),
		Vector2i(16, 9), Vector2i(32, 9),
		Vector2i(16, 23), Vector2i(16, 24), Vector2i(32, 23), Vector2i(32, 24),
	]:
		img.set_pixel(erase_pt.x, erase_pt.y, Color(0, 0, 0, 0))
	for edge_pt in [
		Vector2i(18, 9), Vector2i(30, 9),
		Vector2i(17, 23), Vector2i(31, 23),
	]:
		img.set_pixel(edge_pt.x, edge_pt.y, INK)
	_fill_rect(img, 19, 10, 7, 4, Color("#eeeae1"))
	# Signature orange center helmet stripe
	_fill_rect(img, 22, 9, 5, 5, ORANGE_MID)
	_fill_rect(img, 23, 9, 3, 2, ORANGE_HI)
	# Tinted wrap-around visor across upper brow
	_fill_rect(img, 21, 14, 11, 5, Color("#1d1c26"))
	_fill_rect(img, 23, 15, 4, 1, Color("#7c8ba6"))
	_fill_rect(img, 28, 16, 2, 1, Color("#5b6880"))
	# Warm face visible below visor inside open helmet
	_fill_rect(img, 21, 19, 7, 5, Color("#cfc7ba"))
	_fill_rect(img, 28, 19, 3, 4, Color("#a89e90"))
	img.set_pixel(24, 21, INK)
	img.set_pixel(28, 21, INK)
	_fill_rect(img, 24, 23, 3, 1, INK_SOFT)
	# Neck / jacket collar connecting head cleanly to torso
	_fill_rect(img, 21, 24, 8, 2, Color("#2a2834"))
	_fill_rect(img, 23, 24, 4, 2, Color("#b8afa2"))

	return img


func _build_opponent_token(kind: StringName) -> Image:
	var img := Image.create(48, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_ellipse(img, 24, 57, 13, 5, SHADOW_CAST)

	# Boots / stance
	_fill_rect_outlined(img, 17, 43, 6, 12, Color("#24222c"), INK)
	_fill_rect_outlined(img, 25, 43, 6, 12, Color("#1b1922"), INK)
	_fill_rect_outlined(img, 16, 52, 7, 4, Color("#4a4854"), INK)
	_fill_rect_outlined(img, 25, 52, 7, 4, Color("#35333d"), INK)

	match kind:
		&"debt_collector":
			# Trench coat + orange tie + metal clipboard
			_fill_rect_outlined(img, 15, 25, 18, 20, Color("#2e2c38"), INK)
			_fill_rect(img, 21, 27, 5, 14, Color("#d8d3c8"))
			_fill_rect(img, 22, 29, 3, 7, ORANGE_MID)
			_fill_rect_outlined(img, 30, 30, 7, 10, Color("#8b7f70"), INK)
			_fill_rect(img, 31, 31, 5, 2, ORANGE_HI)
			_fill_rounded_head(img, 18, 11, 13, 14, Color("#cfc7ba"), Color("#a69d90"), INK)
			_fill_rect(img, 19, 11, 11, 4, INK)
			_fill_rect(img, 20, 17, 9, 2, Color("#2a2834"))
			img.set_pixel(22, 17, Color("#dcd7cc"))
			img.set_pixel(27, 17, Color("#dcd7cc"))
		&"rival_rider":
			# Street jacket + orange scarf + dark rounded helmet with goggles
			_fill_rect_outlined(img, 16, 26, 16, 18, Color("#33313d"), INK)
			_fill_rect(img, 17, 25, 14, 4, ORANGE_MID)
			_fill_rounded_head(img, 16, 9, 16, 16, Color("#444252"), Color("#2c2a36"), INK)
			_fill_rect(img, 19, 12, 11, 3, ORANGE_HI)
			_fill_rect(img, 20, 16, 11, 5, Color("#18171f"))
			_fill_rect(img, 21, 19, 7, 4, Color("#bfb7aa"))
		_:
			# Hawker stall uncle: singlet, apron, orange shoulder towel
			_fill_rect_outlined(img, 16, 26, 16, 18, Color("#8d8880"), INK)
			_fill_rect(img, 18, 30, 12, 12, Color("#d8d3c8"))
			_fill_rect(img, 15, 25, 6, 10, ORANGE_HI)
			_fill_rounded_head(img, 18, 11, 13, 14, Color("#c7bdb0"), Color("#9f9588"), INK)
			_fill_rect(img, 19, 11, 11, 4, Color("#76727a"))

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
	# Cornice trim along top edge (2:1)
	_draw_2to1_segment(img, ox + 2, bottom_y - 59, 14, 1, Color("#8a5d4b"))
	_draw_2to1_segment(img, ox + 32, bottom_y - 45, 14, -1, Color("#634135"))
	# Upper louvered shuttered windows on left face (with warm interior slit)
	for s in range(7):
		var wx := ox + 7 + s * 2
		var wy := bottom_y - 54 + s
		_fill_rect(img, wx, wy, 2, 11, Color("#2a2832"))
		if s >= 1 and s <= 5:
			_fill_rect(img, wx, wy + 2, 2, 7, Color("#494452") if s % 2 == 0 else Color("#6e533d"))
	# Five-foot-way awning ledge separating upper & ground floor
	for s in range(15):
		_fill_rect(img, ox + 1 + s * 2, bottom_y - 36 + s, 2, 4, Color("#8f563d"))
		_fill_rect(img, ox + 1 + s * 2, bottom_y - 36 + s, 2, 1, Color("#b87556"))
	# Ground-floor corrugated roll-up shutter
	for s in range(9):
		var sx := ox + 7 + s * 2
		var sy := bottom_y - 26 + s
		_fill_rect(img, sx, sy, 2, 13, Color("#3a3843") if s % 2 == 0 else Color("#2a2831"))
	# Hanging orange neon shop signboard projecting on left face
	_fill_rect_outlined(img, ox + 10, bottom_y - 42, 12, 6, ORANGE_MID, INK)
	_fill_rect(img, ox + 12, bottom_y - 40, 8, 2, ORANGE_HI)
	# Right-face shutter slats + side window
	for s in range(6):
		var rx := ox + 38 + s * 2
		var ry := bottom_y - 47 - s
		_fill_rect(img, rx, ry, 2, 10, Color("#292730"))
	for s in range(7):
		_fill_rect(img, ox + 37 + s * 2, bottom_y - 22 - s, 2, 10, Color("#24222b"))


func _draw_void_deck_pillar(img: Image, ox: int, bottom_y: int) -> void:
	# Grounded contact shadow on floor diamond
	_fill_ellipse(img, ox + 32, bottom_y - 16, 20, 10, SHADOW_CAST)
	# Wide flared concrete plinth base
	_draw_small_iso_box(
		img, ox + 32, bottom_y - 6, 20, 8,
		Color("#8d8a83"), Color("#6d6a64"), Color("#4b4945"), INK
	)
	# Slim architectural HDB void-deck column shaft rising from plinth
	_draw_small_iso_box(
		img, ox + 32, bottom_y - 13, 14, 36,
		CONCRETE_TOP, CONCRETE_LEFT, CONCRETE_RIGHT, INK
	)
	# Dark grey painted dado band + orange HDB block number placard
	for s in range(7):
		_fill_rect(img, ox + 18 + s * 2, bottom_y - 22 + s, 2, 6, Color("#494745"))
		_fill_rect(img, ox + 32 + s * 2, bottom_y - 16 - s, 2, 6, Color("#353332"))
	for s in range(4):
		_fill_rect(img, ox + 21 + s * 2, bottom_y - 38 + s, 2, 6, ORANGE_MID)
	_fill_rect(img, ox + 22, bottom_y - 36, 4, 2, Color("#ffe3b8"))


func _draw_hawker_awning(img: Image, ox: int, bottom_y: int) -> void:
	# Support poles + corrugated awning with orange front trim & hanging glowing lantern
	_fill_rect(img, ox + 4, bottom_y - 46, 2, 24, INK)
	_fill_rect(img, ox + 58, bottom_y - 46, 2, 24, INK)
	_draw_iso_box(
		img, ox, bottom_y - 24, 6, Color("#d4cfc6"), ORANGE_MID, ORANGE_DARK, INK
	)
	# Striped awning bands & hanging orange hawker lantern sign
	for s in range(4):
		_draw_2to1_segment(img, ox + 10 + s * 10, bottom_y - 44 + s * 2, 4, 1, Color("#b6b0a6"))
	_fill_rect_outlined(img, ox + 18, bottom_y - 28, 7, 8, ORANGE_HI, INK)
	_fill_rect(img, ox + 20, bottom_y - 26, 3, 4, Color("#fff0c4"))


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


func _draw_bicycle_rack(img: Image, ox: int, bottom_y: int) -> void:
	# Grounded contact shadow & concrete anchor kerb
	_fill_ellipse(img, ox + 32, bottom_y - 13, 22, 9, SHADOW_CAST)
	_draw_small_iso_box(
		img, ox + 32, bottom_y - 6, 19, 3,
		Color("#8d8a83"), Color("#6b6862"), Color("#4b4945"), INK
	)
	# Two brushed-steel U-hoop racks aligned on 2:1 axis
	for hoop in range(2):
		var hx := ox + 19 + hoop * 16
		var hy := bottom_y - 15 - hoop * 4
		_fill_rect_outlined(img, hx, hy - 14, 3, 14, Color("#9a9da8"), INK)
		_fill_rect_outlined(img, hx + 8, hy - 11, 3, 13, Color("#757884"), INK)
		_draw_2to1_segment(img, hx + 1, hy - 15, 4, 1, Color("#c2c5d0"))
	# Parked bicycle leaning on the front hoop (clean wheels, frame, handlebar, orange basket)
	_fill_ellipse(img, ox + 21, bottom_y - 16, 5, 6, INK)
	_fill_ellipse(img, ox + 21, bottom_y - 16, 3, 4, Color("#6c6f7a"))
	_fill_ellipse(img, ox + 21, bottom_y - 16, 1, 2, Color("#3a3c44"))
	_fill_ellipse(img, ox + 41, bottom_y - 23, 5, 6, INK)
	_fill_ellipse(img, ox + 41, bottom_y - 23, 3, 4, Color("#6c6f7a"))
	_fill_ellipse(img, ox + 41, bottom_y - 23, 1, 2, Color("#3a3c44"))
	# Frame diamond + handlebar + orange rear delivery basket
	_draw_2to1_segment(img, ox + 21, bottom_y - 17, 9, -1, Color("#dcd7cc"))
	_draw_2to1_segment(img, ox + 25, bottom_y - 25, 6, -1, Color("#a39e95"))
	_fill_rect_outlined(img, ox + 25, bottom_y - 31, 5, 2, INK, INK)
	_fill_rect_outlined(img, ox + 36, bottom_y - 31, 8, 6, ORANGE_MID, INK)
	_fill_rect(img, ox + 37, bottom_y - 30, 6, 2, ORANGE_HI)


func _fill_rounded_head(
	img: Image, x: int, y: int, w: int, h: int, fill: Color, shade: Color, border: Color
) -> void:
	for py in range(h):
		for px in range(w):
			# Chamfer the 4 corners for a rounded silhouette instead of a flat box
			var corner := (
				(px == 0 and py <= 1)
				or (px == 1 and py == 0)
				or (px == w - 1 and py <= 1)
				or (px == w - 2 and py == 0)
				or (px == 0 and py >= h - 2)
				or (px == w - 1 and py >= h - 2)
			)
			if corner:
				continue
			var on_edge := (
				px == 0
				or px == w - 1
				or py == 0
				or py == h - 1
				or (px == 1 and py <= 1)
				or (px == w - 2 and py <= 1)
				or (px == 1 and py == h - 2)
				or (px == w - 2 and py == h - 2)
			)
			var col := border if on_edge else (shade if px >= w * 2 / 3 else fill)
			img.set_pixel(x + px, y + py, col)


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
