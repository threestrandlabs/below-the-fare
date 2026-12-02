extends Node
## Root scene router, encounter push/pop flow, and CLI screenshot/seed hook.

const SCENE_MAP := {
	"menu": "res://scenes/main_menu.tscn",
	"district": "res://scenes/district.tscn",
	"home": "res://scenes/home.tscn",
	"encounter": "res://scenes/encounter.tscn",
}

var _current_scene: Node = null
var _district_scene: Node = null


func _ready() -> void:
	GameState.encounter_requested.connect(_on_encounter_requested)
	GameState.encounter_completed.connect(_on_encounter_completed)
	GameState.scene_requested.connect(_on_scene_requested)

	var args := _parse_user_args()
	var seed_val := int(args.get("seed", "0"))
	if seed_val != 0:
		seed(seed_val)
		GameState.reset_run(seed_val)

	if args.has("opponent"):
		GameState.active_opponent_id = StringName(String(args.get("opponent")))

	var shot_path := String(args.get("shot", ""))
	GameState.debug_shot_mode = not shot_path.is_empty()

	var autoplay_mode := String(args.get("autoplay", ""))
	if OS.is_debug_build() and not autoplay_mode.is_empty():
		if autoplay_mode == "full":
			SaveManager.delete_save()
		_load_scene("menu")
		var shots_dir := String(args.get("shots-dir", "/workspace/below-the-fare-notes/shots"))
		var driver := AutoplayDriver.new(self, shots_dir)
		var code := await driver.run(autoplay_mode)
		get_tree().quit(code)
		return

	var scene_key := String(args.get("scene", "menu")).to_lower()
	_load_scene(scene_key)

	var open_view := String(args.get("open", "")).to_lower()
	if not open_view.is_empty():
		_apply_open_view(scene_key, open_view)

	if not shot_path.is_empty():
		var frames := maxi(1, int(args.get("frames", "10")))
		await _capture_and_quit(shot_path, frames)


func _load_scene(scene_key: String) -> void:
	if _current_scene != null and _current_scene != _district_scene:
		_current_scene.queue_free()
		_current_scene = null
	if _district_scene != null:
		_district_scene.queue_free()
		_district_scene = null

	var path: String = SCENE_MAP.get(scene_key, SCENE_MAP["menu"])
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("Main: failed to load scene %s" % path)
		return
	var inst := packed.instantiate()
	add_child(inst)
	_current_scene = inst
	if scene_key == "district":
		_district_scene = inst


func _on_scene_requested(scene_name: String) -> void:
	_load_scene(scene_name.to_lower())


func _apply_open_view(scene_key: String, open_view: String) -> void:
	if _current_scene == null:
		return
	if _current_scene.has_method("open_debug_view"):
		_current_scene.call("open_debug_view", open_view)
		return
	if open_view == "notebook":
		if scene_key == "district":
			var hud_node: Node = _current_scene.get("hud")
			if hud_node != null and hud_node.has_method("_on_notebook_pressed"):
				hud_node.call("_on_notebook_pressed")
		elif _current_scene.has_method("_on_notebook_pressed"):
			_current_scene.call("_on_notebook_pressed")


func _on_encounter_requested(_opponent_id: StringName) -> void:
	if _district_scene != null and is_instance_valid(_district_scene):
		if _district_scene.has_method("set_paused_for_encounter"):
			_district_scene.set_paused_for_encounter(true)
		else:
			_district_scene.visible = false
			_district_scene.process_mode = Node.PROCESS_MODE_DISABLED
	get_viewport().canvas_transform = Transform2D.IDENTITY
	var packed := load(SCENE_MAP["encounter"]) as PackedScene
	if packed == null:
		push_error("Main: failed to load encounter scene")
		return
	var enc := packed.instantiate()
	add_child(enc)
	_current_scene = enc


func _on_encounter_completed(opponent_id: StringName, outcome: int) -> void:
	if _current_scene != null and _current_scene != _district_scene:
		_current_scene.queue_free()
		_current_scene = null

	if _district_scene != null and is_instance_valid(_district_scene):
		if _district_scene.has_method("set_paused_for_encounter"):
			_district_scene.set_paused_for_encounter(false)
		else:
			_district_scene.visible = true
			_district_scene.process_mode = Node.PROCESS_MODE_INHERIT
		_current_scene = _district_scene
		if _district_scene.has_method("on_encounter_returned"):
			_district_scene.on_encounter_returned(opponent_id, outcome)
		return

	_load_scene("district")


func _capture_and_quit(shot_path: String, frames: int) -> void:
	for _i in range(frames):
		await get_tree().process_frame
	if not is_inside_tree():
		return
	var base_dir := shot_path.get_base_dir()
	if not base_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(base_dir)
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(shot_path)
	if err != OK:
		push_error("Main: failed saving screenshot %s (%s)" % [shot_path, error_string(err)])
	get_tree().quit(0 if err == OK else 1)


func _parse_user_args() -> Dictionary:
	var out: Dictionary = {}
	for raw in OS.get_cmdline_user_args():
		var arg := String(raw)
		if not arg.begins_with("--"):
			continue
		var eq := arg.find("=")
		if eq > 2:
			var key := arg.substr(2, eq - 2)
			var val := arg.substr(eq + 1)
			out[key] = val
		else:
			out[arg.substr(2)] = "true"
	return out
