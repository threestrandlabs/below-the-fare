extends Node
## Root scene router and CLI screenshot/seed hook.

const SCENE_MAP := {
	"district": "res://scenes/district.tscn",
	"home": "res://scenes/home.tscn",
	"encounter": "res://scenes/encounter.tscn",
}

var _current_scene: Node = null


func _ready() -> void:
	var args := _parse_user_args()
	var seed_val := int(args.get("seed", "0"))
	if seed_val != 0:
		seed(seed_val)
		GameState.reset_run(seed_val)

	var scene_key := String(args.get("scene", "district")).to_lower()
	_load_scene(scene_key)

	var shot_path := String(args.get("shot", ""))
	if not shot_path.is_empty():
		var frames := maxi(1, int(args.get("frames", "10")))
		await _capture_and_quit(shot_path, frames)


func _load_scene(scene_key: String) -> void:
	if _current_scene != null:
		_current_scene.queue_free()
		_current_scene = null
	var path: String = SCENE_MAP.get(scene_key, SCENE_MAP["district"])
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("Main: failed to load scene %s" % path)
		return
	_current_scene = packed.instantiate()
	add_child(_current_scene)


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
