extends Node2D
## Isometric Singapore-inspired district scene ("Lorong Kabus") with turn-based grid
## movement, AStarGrid2D click/keyboard navigation, smooth camera, ink-wash fog,
## job targets, clues, and depth exits.

signal tile_stepped(cell: Vector2i)
signal rest_spot_reached(cell: Vector2i)
signal exit_reached(cell: Vector2i)
signal job_completed(amount: int)
signal clue_found(clue_id: StringName)
signal encounter_triggered(opponent_id: StringName)

const MAP_WIDTH := 24
const MAP_HEIGHT := 24
const STEP_DURATION := 0.15
## Taps on fog or walls walk to the closest reachable explored cell within this radius.
const TAP_SNAP_RADIUS := 4
const FOG_RADIUS := 5

const FLOOR_SOURCE_ID := 0
const PROP_SOURCE_ID := 1
## Rows of hand-varied art per floor type in the floors atlas (see tools/inkart).
const FLOOR_VARIANTS := 3
## World units per original 64x32 tile unit; art is drawn at 2x for crisp ink lines.
const ART_SCALE := 2.0
const TILE_WORLD_WIDTH := 128.0
const PORTRAIT_TILES_ACROSS := 5.5
const LANDSCAPE_CAMERA_ZOOM := Vector2(0.75, 0.75)
const LANDSCAPE_CAMERA_OFFSET := Vector2(112.0, 16.0)

const TILE_FLOOR_STREET := Vector2i(0, 0)
const TILE_FLOOR_VOID_DECK := Vector2i(1, 0)
const TILE_FLOOR_HAWKER := Vector2i(2, 0)
const TILE_FLOOR_ALLEY := Vector2i(3, 0)
const TILE_FLOOR_REST := Vector2i(4, 0)
const TILE_FLOOR_EXIT := Vector2i(5, 0)

const TILE_PROP_SHOPHOUSE := Vector2i(0, 0)
const TILE_PROP_PILLAR := Vector2i(1, 0)
const TILE_PROP_HAWKER := Vector2i(2, 0)
const TILE_PROP_NOODLE := Vector2i(3, 0)
const TILE_PROP_LIFT := Vector2i(4, 0)
const TILE_PROP_FERN := Vector2i(5, 0)
const TILE_PROP_CRATES := Vector2i(6, 0)
const TILE_PROP_BICYCLE := Vector2i(7, 0)

const FLOOR_CHARS := {
	",": TILE_FLOOR_VOID_DECK,
	"P": TILE_FLOOR_VOID_DECK,
	"B": TILE_FLOOR_VOID_DECK,
	":": TILE_FLOOR_HAWKER,
	"H": TILE_FLOOR_HAWKER,
	"N": TILE_FLOOR_HAWKER,
	";": TILE_FLOOR_ALLEY,
	"R": TILE_FLOOR_REST,
	"E": TILE_FLOOR_EXIT,
	"L": TILE_FLOOR_EXIT,
}

const PROP_CHARS := {
	"#": TILE_PROP_SHOPHOUSE,
	"P": TILE_PROP_PILLAR,
	"H": TILE_PROP_HAWKER,
	"N": TILE_PROP_NOODLE,
	"L": TILE_PROP_LIFT,
	"F": TILE_PROP_FERN,
	"C": TILE_PROP_CRATES,
	"B": TILE_PROP_BICYCLE,
}

const DISTRICT_MAP: PackedStringArray = [
	"########################",
	"#;;;#....#:::::F::H#E..#",
	"#;C;#.##.#H:H::H:::#L#.#",
	"#;;;..##.#:::::::::#...#",
	"###;####.#:::H::H::#.###",
	"#;;;;;...::::::::::..C.#",
	"#;F#;###.::::::::::::###",
	"#;;;.C...H:::N:::::..F.#",
	"###.####.###:R::###.####",
	"#.;.;....:..::::..:.;.;#",
	"#.##.###..B.C..F..B###.#",
	"#.##.,,,,,,..S...,,,,,##",
	"#;...,,P,,,......,,P,,;#",
	"#.##.,,,,,,......,B,,,##",
	"#;##.,,P,,,.,,P,,.,,,,.#",
	"#;C..,,,,,,.,,,,,,F,,,.#",
	"#;;;;,,,,P,,B,,,,,P,,,.#",
	"####;,,,,,,.;..;.,,,,,##",
	"#;;;;;;....#.##.#......#",
	"#;F#;;#.##.#.##.#.###.##",
	"#;;;;;..##........#C..;#",
	"#.##;#####.######.#.##;#",
	"#....;;;;;...B....;;;;;#",
	"########################",
]

var navigator: GridNavigator
var fog: FogGrid
var ren_cell: Vector2i = Vector2i(13, 11)
var start_cell: Vector2i = Vector2i(13, 11)
var rest_cell: Vector2i = Vector2i(13, 8)
var exit_cell: Vector2i = Vector2i(20, 1)
var job_target_cell: Vector2i = Vector2i(-1, -1)

var _pending_path: Array[Vector2i] = []
var _is_stepping: bool = false
var _hovered_cell: Vector2i = Vector2i(-1, -1)
var _preview_path: Array[Vector2i] = []
var _rested_this_visit: bool = false
var _fog_image: Image
var _fog_texture: ImageTexture
var _move_tween: Tween
var _pop_tween: Tween
var _opponent_tokens: Dictionary = {}
var _clues: Array[Dictionary] = []
var _is_portrait: bool = false

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var walls_layer: TileMapLayer = $WallsLayer
@onready var path_overlay: Node2D = $PathOverlay
@onready var ren_token: Node2D = $WallsLayer/RenToken
@onready var ren_sprite: Sprite2D = $WallsLayer/RenToken/Sprite2D
@onready var camera: Camera2D = $Camera2D
@onready var fog_rect: ColorRect = $FogLayer/FogRect
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	GameState.current_location = "district"
	if GameState.current_job == null:
		var jobs := RunRules.load_all_jobs()
		if not jobs.is_empty():
			GameState.set_current_job(jobs[0])

	navigator = GridNavigator.new(MAP_WIDTH, MAP_HEIGHT)
	fog = FogGrid.new(MAP_WIDTH, MAP_HEIGHT, FOG_RADIUS)

	var gen := DistrictGenerator.generate(
		DISTRICT_MAP, GameState.run_seed, GameState.district_depth
	)
	_build_district_map(gen["map_rows"])
	start_cell = gen["start_cell"]
	ren_cell = start_cell
	rest_cell = gen["rest_cell"]
	exit_cell = gen["exit_cell"]
	_clues = gen["clues"]
	_resolve_job_target_cell(gen["job_targets"])
	_spawn_opponent_tokens(gen["opponent_spawns"])

	_setup_fog_shader()
	_place_ren_instant(ren_cell)
	fog.reveal_around(ren_cell)
	_refresh_fog_texture()

	camera.position = ren_token.position
	Responsive.layout_changed.connect(_on_layout_changed)
	get_viewport().size_changed.connect(_apply_camera_framing)
	hud.map_viewport_area.item_rect_changed.connect(_apply_camera_framing)
	_apply_layout(Responsive.portrait)
	camera.reset_smoothing()
	call_deferred("_sync_initial_camera_framing")

	path_overlay.draw.connect(_on_path_overlay_draw)
	hud.end_turn_requested.connect(_on_hud_end_turn)
	hud.go_home_confirmed.connect(_on_go_home_confirmed)
	hud.go_deeper_confirmed.connect(_on_go_deeper_confirmed)
	hud.district_item_used.connect(_on_district_item_used)

	if GameState.current_job != null and not GameState.job_completed:
		hud.set_status_hint(
			"Depth %d  •  Active job: %s ($%d)" % [
				GameState.district_depth,
				GameState.current_job.title,
				RunRules.calculate_job_payout(GameState.current_job, GameState.district_depth),
			]
		)


func _unhandled_input(event: InputEvent) -> void:
	if hud.info_popup.visible:
		return
	if event is InputEventMouseMotion:
		_update_hover((event as InputEventMouseMotion).position)
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_handle_click(mb.position)
			return

	if event is InputEventKey and event.pressed and not event.echo:
		var dir := _key_to_direction((event as InputEventKey).keycode)
		if dir != Vector2i.ZERO:
			_pending_path.clear()
			_try_single_step(dir)


func _build_district_map(rows: PackedStringArray) -> void:
	floor_layer.clear()
	walls_layer.clear()

	for y in range(MAP_HEIGHT):
		var row := rows[y]
		for x in range(MAP_WIDTH):
			var cell := Vector2i(x, y)
			var ch := row[x]
			var floor_atlas := _char_to_floor_atlas(ch) + Vector2i(0, _floor_variant(cell))
			floor_layer.set_cell(cell, FLOOR_SOURCE_ID, floor_atlas)

			var prop_atlas := _char_to_prop_atlas(ch)
			if prop_atlas.x >= 0:
				walls_layer.set_cell(cell, PROP_SOURCE_ID, prop_atlas)
				navigator.set_blocked(cell, true)
				if ch in ["#", "P", "H", "L"]:
					fog.set_opaque(cell, true)


func _resolve_job_target_cell(targets: Dictionary) -> void:
	if GameState.current_job == null:
		job_target_cell = Vector2i(-1, -1)
		return
	var ttype := GameState.current_job.target_type
	job_target_cell = targets.get(ttype, exit_cell)


func _char_to_floor_atlas(ch: String) -> Vector2i:
	return FLOOR_CHARS.get(ch, TILE_FLOOR_STREET)


func _floor_variant(cell: Vector2i) -> int:
	# Stable per-cell pick so the same district always looks the same.
	var h := (cell.x * 73856093) ^ (cell.y * 19349663) ^ (GameState.district_depth * 83492791)
	return absi(h) % FLOOR_VARIANTS


func _char_to_prop_atlas(ch: String) -> Vector2i:
	return PROP_CHARS.get(ch, Vector2i(-1, -1))


func _setup_fog_shader() -> void:
	_fog_image = Image.create(MAP_WIDTH, MAP_HEIGHT, false, Image.FORMAT_R8)
	_fog_texture = ImageTexture.create_from_image(_fog_image)

	var mat := fog_rect.material as ShaderMaterial
	if mat == null:
		return
	var origin := floor_layer.to_global(floor_layer.map_to_local(Vector2i.ZERO))
	var axis_x := floor_layer.to_global(floor_layer.map_to_local(Vector2i(1, 0))) - origin
	var axis_y := floor_layer.to_global(floor_layer.map_to_local(Vector2i(0, 1))) - origin
	var det := axis_x.x * axis_y.y - axis_x.y * axis_y.x
	var inv_x := Vector2(axis_y.y, -axis_y.x) / det
	var inv_y := Vector2(-axis_x.y, axis_x.x) / det
	mat.set_shader_parameter("fog_mask", _fog_texture)
	mat.set_shader_parameter("grid_size", Vector2(MAP_WIDTH, MAP_HEIGHT))
	mat.set_shader_parameter("inv_x", inv_x)
	mat.set_shader_parameter("inv_y", inv_y)
	mat.set_shader_parameter("map_origin_offset", origin)


func _refresh_fog_texture() -> void:
	var bytes := fog.to_mask_bytes()
	_fog_image.set_data(MAP_WIDTH, MAP_HEIGHT, false, Image.FORMAT_R8, bytes)
	_fog_texture.update(_fog_image)
	_refresh_opponent_tokens()
	path_overlay.queue_redraw()


func _spawn_opponent_tokens(spawns: Array[Dictionary]) -> void:
	for spawn in spawns:
		var opp_id: StringName = spawn["id"]
		var cell: Vector2i = spawn["cell"]
		var holder := Node2D.new()
		holder.name = "Opponent_%s" % String(opp_id)
		holder.position = walls_layer.map_to_local(cell)

		var sprite := Sprite2D.new()
		sprite.position = Vector2(0, -18) * ART_SCALE
		sprite.texture = load(String(spawn["sprite"])) as Texture2D
		holder.add_child(sprite)

		walls_layer.add_child(holder)
		_opponent_tokens[opp_id] = {"node": holder, "cell": cell, "label": String(spawn["label"])}


func _refresh_opponent_tokens() -> void:
	for opp_id in _opponent_tokens.keys():
		var info: Dictionary = _opponent_tokens[opp_id]
		var node: Node2D = info["node"]
		var cell: Vector2i = info["cell"]
		var resolved := GameState.is_opponent_resolved(opp_id)
		node.visible = (not resolved) and fog.is_entity_visible(cell)


func _place_ren_instant(cell: Vector2i) -> void:
	ren_cell = cell
	ren_token.position = walls_layer.map_to_local(cell)


func open_debug_view(view_name: String) -> void:
	match view_name:
		"notebook", "info":
			hud.call("_on_notebook_pressed")
		"bag":
			hud.call("_on_bag_pressed")
		"go_home":
			hud.call("_on_go_home_pressed")
		"exit":
			hud.show_exit_choices(GameState.district_depth)


func _on_layout_changed(is_portrait: bool) -> void:
	_apply_layout(is_portrait)


func _apply_layout(is_portrait: bool) -> void:
	_is_portrait = is_portrait
	_apply_camera_framing()


func _sync_initial_camera_framing() -> void:
	if not is_inside_tree():
		return
	_apply_camera_framing()
	camera.reset_smoothing()


func _apply_camera_framing() -> void:
	if not is_inside_tree() or camera == null:
		return
	if not _is_portrait:
		camera.zoom = LANDSCAPE_CAMERA_ZOOM
		camera.offset = LANDSCAPE_CAMERA_OFFSET
		camera.force_update_scroll()
		return

	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return

	var map_rect: Rect2 = hud.get_map_viewport_rect()
	var map_w := map_rect.size.x if map_rect.size.x > 0.0 else vp_size.x
	var z := clampf(map_w / (PORTRAIT_TILES_ACROSS * TILE_WORLD_WIDTH), 0.35, 0.75)
	camera.zoom = Vector2(z, z)
	if map_rect.has_area():
		camera.offset = (vp_size * 0.5 - map_rect.get_center()) / z
	else:
		camera.offset = Vector2.ZERO
	camera.force_update_scroll()


func screen_to_cell(screen_pos: Vector2) -> Vector2i:
	var local_pos := floor_layer.get_global_transform_with_canvas().affine_inverse() * screen_pos
	return floor_layer.local_to_map(local_pos)


func _is_screen_pos_in_map(screen_pos: Vector2) -> bool:
	var map_rect: Rect2 = hud.get_map_viewport_rect()
	if map_rect.has_area():
		return map_rect.has_point(screen_pos)
	return true


func _update_hover(screen_pos: Vector2) -> void:
	if not _is_screen_pos_in_map(screen_pos):
		if _hovered_cell != Vector2i(-1, -1) or not _preview_path.is_empty():
			_hovered_cell = Vector2i(-1, -1)
			_preview_path.clear()
			path_overlay.queue_redraw()
		return
	var cell := screen_to_cell(screen_pos)
	if cell == _hovered_cell:
		return
	_hovered_cell = cell
	if navigator.is_walkable(cell) and fog.is_explored(cell):
		_preview_path = navigator.find_path(ren_cell, cell)
	else:
		_preview_path.clear()
	path_overlay.queue_redraw()


func _handle_click(screen_pos: Vector2) -> void:
	if not _is_screen_pos_in_map(screen_pos):
		return
	var target := _nearest_reachable_cell(screen_to_cell(screen_pos))
	if target == Vector2i(-1, -1):
		return
	var path := navigator.find_path(ren_cell, target)
	if path.is_empty():
		return
	_pending_path = path
	# Keep the destination and route visible while walking (touch has no hover).
	_hovered_cell = target
	_preview_path = path.duplicate()
	path_overlay.queue_redraw()
	if not _is_stepping:
		_advance_path_queue()


func _nearest_reachable_cell(target: Vector2i) -> Vector2i:
	if navigator.is_walkable(target) and fog.is_explored(target) and target != ren_cell:
		return target
	var best := Vector2i(-1, -1)
	var best_d := INF
	for dy in range(-TAP_SNAP_RADIUS, TAP_SNAP_RADIUS + 1):
		for dx in range(-TAP_SNAP_RADIUS, TAP_SNAP_RADIUS + 1):
			var c := target + Vector2i(dx, dy)
			if c == ren_cell or not navigator.is_walkable(c) or not fog.is_explored(c):
				continue
			var d := Vector2(c - target).length_squared()
			if d < best_d and not navigator.find_path(ren_cell, c).is_empty():
				best_d = d
				best = c
	return best


func _try_single_step(direction: Vector2i) -> void:
	if _is_stepping:
		return
	var next_cell := navigator.step_in_direction(ren_cell, direction)
	if next_cell == ren_cell:
		return
	await _step_to(next_cell)


func _advance_path_queue() -> void:
	while not _pending_path.is_empty():
		var next_cell: Vector2i = _pending_path[0]
		_pending_path.remove_at(0)
		await _step_to(next_cell)
		if not is_inside_tree():
			return
	if _hovered_cell == ren_cell:
		_hovered_cell = Vector2i(-1, -1)
		path_overlay.queue_redraw()


func _step_to(next_cell: Vector2i) -> void:
	_is_stepping = true
	ren_cell = next_cell
	var target_pos := walls_layer.map_to_local(next_cell)

	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = create_tween()
	# Mid-route steps glide at constant speed; only the last one eases to a stop.
	var final_step := _pending_path.is_empty()
	_move_tween.tween_property(ren_token, "position", target_pos, STEP_DURATION) \
		.set_trans(Tween.TRANS_QUAD if final_step else Tween.TRANS_LINEAR) \
		.set_ease(Tween.EASE_OUT)

	_play_step_squash()
	AudioManager.play_step()

	camera.position = target_pos
	fog.reveal_around(ren_cell)
	_refresh_fog_texture()
	_preview_path = _pending_path.duplicate()
	path_overlay.queue_redraw()

	GameState.advance_turn()
	tile_stepped.emit(ren_cell)

	await _move_tween.finished
	_is_stepping = false
	_check_tile_interaction()


func _play_step_squash() -> void:
	if _pop_tween and _pop_tween.is_valid():
		_pop_tween.kill()
	ren_sprite.scale = Vector2(1.16, 0.86)
	_pop_tween = create_tween()
	_pop_tween.tween_property(ren_sprite, "scale", Vector2.ONE, STEP_DURATION) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _check_tile_interaction() -> void:
	for opp_id in _opponent_tokens.keys():
		if GameState.is_opponent_resolved(opp_id):
			continue
		var info: Dictionary = _opponent_tokens[opp_id]
		var opp_cell: Vector2i = info["cell"]
		if navigator.get_manhattan_distance(ren_cell, opp_cell) <= 1:
			_pending_path.clear()
			hud.set_status_hint("Blocked by %s — entering encounter." % info["label"])
			encounter_triggered.emit(opp_id)
			GameState.request_encounter(opp_id)
			return

	for clue in _clues:
		var c_id: StringName = clue["id"]
		if not (c_id in GameState.collected_clues) and ren_cell == clue["cell"]:
			GameState.record_clue(c_id, String(clue["text"]))
			AudioManager.play_payout()
			clue_found.emit(c_id)
			path_overlay.queue_redraw()
			hud.set_status_hint("Clue logged to Notebook: %s" % clue["label"])
			return

	if (
		GameState.current_job != null
		and not GameState.job_completed
		and ren_cell == job_target_cell
	):
		var paid := GameState.complete_current_job()
		AudioManager.play_payout()
		job_completed.emit(paid)
		path_overlay.queue_redraw()
		hud.set_status_hint(
			"Job complete (+$%d)! Reach Lift Lobby B4 to go deeper or head home." % paid
		)
		if ren_cell == exit_cell:
			_pending_path.clear()
			exit_reached.emit(ren_cell)
			hud.show_exit_choices(GameState.district_depth)
		return

	if ren_cell == rest_cell:
		if not _rested_this_visit:
			_rested_this_visit = true
			GameState.change_composure(2)
			hud.set_status_hint(
				"Noodle stall rest spot: hot broth restores +2 Composure."
			)
		else:
			hud.set_status_hint("Noodle stall: quiet steam rises under the orange lantern.")
		rest_spot_reached.emit(ren_cell)
		return

	_rested_this_visit = false
	if ren_cell == exit_cell:
		_pending_path.clear()
		exit_reached.emit(ren_cell)
		hud.show_exit_choices(GameState.district_depth)
		return

	hud.set_status_hint(
		"Turn %d  •  Click a lit tile or press WASD / Arrows to step." % GameState.turn_count
	)


func set_paused_for_encounter(paused: bool) -> void:
	visible = not paused
	hud.visible = not paused
	camera.enabled = not paused
	if not paused:
		camera.make_current()
		hud.refresh_from_state()
		_apply_layout(Responsive.portrait)
		camera.reset_smoothing()
	process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT


func on_encounter_returned(opp_id: StringName, outcome: int) -> void:
	_pending_path.clear()
	_is_stepping = false
	if outcome == EncounterState.Outcome.LOST:
		GameState.return_home(true)
		SaveManager.autosave("home")
		GameState.scene_requested.emit("home")
		return
	if outcome == EncounterState.Outcome.WON_SNEAK:
		hud.set_status_hint("Slipped past %s without a scratch." % String(opp_id).replace("_", " "))
	else:
		hud.set_status_hint("Cleared the way past %s." % String(opp_id).replace("_", " "))
	_refresh_fog_texture()


func _on_district_item_used(item: ItemData) -> void:
	if item.effect_type == &"composure":
		GameState.change_composure(item.effect_amount)
		hud.set_status_hint("Drank %s: +%d Composure." % [item.item_name, item.effect_amount])
	elif item.effect_type == &"reveal":
		fog.reveal_around(ren_cell, item.effect_amount)
		_refresh_fog_texture()
		hud.set_status_hint("%s beam cleared nearby fog!" % item.item_name)


func _on_go_home_confirmed() -> void:
	GameState.return_home(false)
	SaveManager.autosave("home")
	GameState.scene_requested.emit("home")


func _on_go_deeper_confirmed() -> void:
	GameState.go_deeper()
	SaveManager.autosave("district")
	GameState.scene_requested.emit("district")


func _on_hud_end_turn() -> void:
	_pending_path.clear()


func _on_path_overlay_draw() -> void:
	# Draw revealed clue markers
	for clue in _clues:
		var c_id: StringName = clue["id"]
		var cell: Vector2i = clue["cell"]
		if not (c_id in GameState.collected_clues) and fog.is_entity_visible(cell):
			var p := floor_layer.map_to_local(cell)
			var note_poly := PackedVector2Array([
				p + Vector2(0, -6) * ART_SCALE,
				p + Vector2(10, 0) * ART_SCALE,
				p + Vector2(0, 6) * ART_SCALE,
				p + Vector2(-10, 0) * ART_SCALE,
			])
			path_overlay.draw_colored_polygon(note_poly, Color("#dcd7cc"))
			path_overlay.draw_polyline(
				PackedVector2Array([
					note_poly[0], note_poly[1], note_poly[2], note_poly[3], note_poly[0]
				]),
				Color("#e8792b"),
				2.0 * ART_SCALE
			)

	# Draw revealed job target marker once explored
	if (
		GameState.current_job != null
		and not GameState.job_completed
		and navigator.is_in_bounds(job_target_cell)
		and fog.is_entity_visible(job_target_cell)
	):
		var jt := floor_layer.map_to_local(job_target_cell)
		var ring := PackedVector2Array([
			jt + Vector2(0, -13) * ART_SCALE,
			jt + Vector2(26, 0) * ART_SCALE,
			jt + Vector2(0, 13) * ART_SCALE,
			jt + Vector2(-26, 0) * ART_SCALE,
		])
		path_overlay.draw_colored_polygon(ring, Color(0.91, 0.475, 0.169, 0.30))
		path_overlay.draw_polyline(
			PackedVector2Array([ring[0], ring[1], ring[2], ring[3], ring[0]]),
			Color("#f59d56"),
			2.5 * ART_SCALE
		)
		# Floating orange diamond pin
		var pin := PackedVector2Array([
			jt + Vector2(0, -34) * ART_SCALE,
			jt + Vector2(7, -25) * ART_SCALE,
			jt + Vector2(0, -16) * ART_SCALE,
			jt + Vector2(-7, -25) * ART_SCALE,
		])
		path_overlay.draw_colored_polygon(pin, Color("#e8792b"))
		path_overlay.draw_polyline(
			PackedVector2Array([pin[0], pin[1], pin[2], pin[3], pin[0]]),
			Color("#16141a"),
			2.0 * ART_SCALE
		)

	if not navigator.is_walkable(_hovered_cell) or not fog.is_explored(_hovered_cell):
		return
	var c := floor_layer.map_to_local(_hovered_cell)
	var diamond := PackedVector2Array([
		c + Vector2(0, -15) * ART_SCALE,
		c + Vector2(30, 0) * ART_SCALE,
		c + Vector2(0, 15) * ART_SCALE,
		c + Vector2(-30, 0) * ART_SCALE,
	])
	path_overlay.draw_colored_polygon(diamond, Color(0.91, 0.475, 0.169, 0.22))
	var closed := PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]])
	path_overlay.draw_polyline(closed, Color("#e8792b"), 2.0 * ART_SCALE)
	for step_cell in _preview_path:
		var pt := floor_layer.map_to_local(step_cell)
		path_overlay.draw_circle(pt, 3.0 * ART_SCALE, Color("#f59d56"))


func _key_to_direction(keycode: int) -> Vector2i:
	match keycode:
		KEY_W, KEY_UP:
			return Vector2i(0, -1)
		KEY_S, KEY_DOWN:
			return Vector2i(0, 1)
		KEY_A, KEY_LEFT:
			return Vector2i(-1, 0)
		KEY_D, KEY_RIGHT:
			return Vector2i(1, 0)
		_:
			return Vector2i.ZERO
