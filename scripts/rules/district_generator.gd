class_name DistrictGenerator
extends RefCounted
## Deterministic district layout, opponent placement, and clue generator per seed + depth.

const BLOCKED_CHARS := ["#", "P", "H", "N", "L", "F", "C", "B"]

const CLUE_POOL := [
	{
		"id": &"clue_b4_manifest",
		"label": "Torn Parcel Manifest",
		"text": "Torn manifest: 'Lift B4 call key wired behind Lorong Kabus hawker wall.'",
	},
	{
		"id": &"clue_ledger_stub",
		"label": "Carbon Ledger Slip",
		"text": "Carbon slip: 'Flat 04-12 rent surcharge routed via Undermarket tally.'",
	},
	{
		"id": &"clue_neon_ticket",
		"label": "Sodden Noodle Token",
		"text": "Stained token: 'Show orange stamp at Lift Lobby B4 after midnight.'",
	},
]

const VARIATION_CELLS: Array[Vector2i] = [
	Vector2i(15, 15),
	Vector2i(11, 14),
	Vector2i(18, 9),
	Vector2i(7, 17),
	Vector2i(12, 3),
	Vector2i(4, 12),
	Vector2i(18, 19),
	Vector2i(2, 6),
]

const OPPONENT_TEMPLATES := [
	{
		"id": &"suspicious_uncle",
		"default_cell": Vector2i(10, 6),
		"sprite": "res://assets/sprites/token_suspicious_uncle.png",
		"label": "Uncle Lim",
		"candidates": [
			Vector2i(10, 6), Vector2i(11, 5), Vector2i(14, 6), Vector2i(11, 9),
		],
	},
	{
		"id": &"rival_rider",
		"default_cell": Vector2i(5, 9),
		"sprite": "res://assets/sprites/token_rival_rider.png",
		"label": "Zul",
		"candidates": [
			Vector2i(5, 9), Vector2i(7, 11), Vector2i(5, 16), Vector2i(9, 13),
		],
	},
	{
		"id": &"debt_collector",
		"default_cell": Vector2i(19, 5),
		"sprite": "res://assets/sprites/token_debt_collector.png",
		"label": "Keng",
		"candidates": [
			Vector2i(19, 5), Vector2i(17, 7), Vector2i(20, 9), Vector2i(16, 15),
		],
	},
]

const CLUE_CANDIDATES: Array[Vector2i] = [
	Vector2i(3, 12),
	Vector2i(14, 16),
	Vector2i(16, 5),
	Vector2i(5, 5),
	Vector2i(20, 12),
	Vector2i(9, 19),
]


static func generate(
	base_rows: PackedStringArray, run_seed: int, depth: int = 1
) -> Dictionary:
	var h := base_rows.size()
	var w := base_rows[0].length() if h > 0 else 0
	var rows := PackedStringArray(base_rows)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(run_seed) * 131 + maxi(1, depth) * 997

	var start_cell := Vector2i(13, 11)
	var rest_cell := Vector2i(13, 8)
	var exit_cell := Vector2i(20, 1)
	var void_target := Vector2i(16, 12)
	var hawker_target := Vector2i(14, 5)

	for y in range(h):
		for x in range(w):
			var ch := rows[y][x]
			match ch:
				"S":
					start_cell = Vector2i(x, y)
				"R":
					rest_cell = Vector2i(x, y)
				"E":
					exit_cell = Vector2i(x, y)

	# Small deterministic layout variation for depth > 1 or non-zero seed,
	# toggling optional crate/fern props while guaranteeing all landmarks stay reachable.
	if depth > 1 or (run_seed != 0 and run_seed != 42):
		for cell in VARIATION_CELLS:
			if cell.y < 1 or cell.y >= h - 1 or cell.x < 1 or cell.x >= w - 1:
				continue
			if cell in [start_cell, rest_cell, exit_cell, void_target, hawker_target]:
				continue
			var cur := rows[cell.y][cell.x]
			if cur in [".", ",", ";", ":"]:
				if rng.randf() < 0.35:
					var roll := rng.randf()
					var prop_ch := "C" if roll < 0.4 else ("F" if roll < 0.78 else "B")
					rows[cell.y] = _replace_char(rows[cell.y], cell.x, prop_ch)

	# Validate reachability; revert optional props if any landmark became blocked.
	var nav := _build_nav(rows)
	var must_reach := [rest_cell, exit_cell, void_target, hawker_target]
	for target in must_reach:
		if nav.find_path(start_cell, target).is_empty():
			rows = PackedStringArray(base_rows)
			nav = _build_nav(rows)
			break

	var opponents: Array[Dictionary] = []
	for tmpl in OPPONENT_TEMPLATES:
		var chosen: Vector2i = tmpl["default_cell"]
		if depth > 1 or (run_seed != 0 and run_seed != 42):
			var cands: Array = tmpl["candidates"]
			var shuffled := cands.duplicate()
			_shuffle_vec_array(shuffled, rng)
			for c in shuffled:
				var cell: Vector2i = c
				if nav.is_walkable(cell) and not nav.find_path(start_cell, cell).is_empty():
					chosen = cell
					break
		opponents.append({
			"id": tmpl["id"],
			"cell": chosen,
			"sprite": tmpl["sprite"],
			"label": tmpl["label"],
		})

	var clues: Array[Dictionary] = []
	var clue_spots := CLUE_CANDIDATES.duplicate()
	if depth > 1 or (run_seed != 0 and run_seed != 42):
		_shuffle_vec_array(clue_spots, rng)
	var clue_idx := 0
	for spot in clue_spots:
		if clue_idx >= CLUE_POOL.size():
			break
		var cell: Vector2i = spot
		if not nav.is_walkable(cell) or nav.find_path(start_cell, cell).is_empty():
			continue
		if _cell_occupied_by_opponent(cell, opponents):
			continue
		var clue_def: Dictionary = CLUE_POOL[clue_idx]
		clues.append({
			"id": clue_def["id"],
			"label": clue_def["label"],
			"text": clue_def["text"],
			"cell": cell,
		})
		clue_idx += 1

	return {
		"map_rows": rows,
		"start_cell": start_cell,
		"rest_cell": rest_cell,
		"exit_cell": exit_cell,
		"job_targets": {
			&"void_deck": void_target,
			&"hawker": hawker_target,
			&"lift_b4": exit_cell,
		},
		"opponent_spawns": opponents,
		"clues": clues,
	}


static func _build_nav(rows: PackedStringArray) -> GridNavigator:
	var h := rows.size()
	var w := rows[0].length() if h > 0 else 0
	var nav := GridNavigator.new(w, h)
	for y in range(h):
		for x in range(w):
			if rows[y][x] in BLOCKED_CHARS:
				nav.set_blocked(Vector2i(x, y), true)
	return nav


static func _replace_char(line: String, idx: int, ch: String) -> String:
	return line.substr(0, idx) + ch + line.substr(idx + 1)


static func _shuffle_vec_array(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _cell_occupied_by_opponent(cell: Vector2i, opponents: Array[Dictionary]) -> bool:
	for opp in opponents:
		if opp["cell"] == cell:
			return true
	return false
