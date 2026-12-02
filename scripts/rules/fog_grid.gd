class_name FogGrid
extends RefCounted
## Pure-logic fog-of-war state grid with visibility radius and line-of-sight.

enum State { UNEXPLORED = 0, EXPLORED = 1, VISIBLE = 2 }

var width: int = 24
var height: int = 24
var default_radius: int = 4

var _cells: PackedByteArray = PackedByteArray()
var _opaque: PackedByteArray = PackedByteArray()


func _init(p_width: int = 24, p_height: int = 24, p_radius: int = 4) -> void:
	width = maxi(1, p_width)
	height = maxi(1, p_height)
	default_radius = maxi(1, p_radius)
	_cells.resize(width * height)
	_cells.fill(State.UNEXPLORED)
	_opaque.resize(width * height)
	_opaque.fill(0)


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func set_opaque(cell: Vector2i, opaque: bool = true) -> void:
	if not is_in_bounds(cell):
		return
	_opaque[_idx(cell)] = 1 if opaque else 0


func is_opaque(cell: Vector2i) -> bool:
	if not is_in_bounds(cell):
		return true
	return _opaque[_idx(cell)] != 0


func get_state(cell: Vector2i) -> int:
	if not is_in_bounds(cell):
		return State.UNEXPLORED
	return int(_cells[_idx(cell)])


func is_visible(cell: Vector2i) -> bool:
	return get_state(cell) == State.VISIBLE


func is_explored(cell: Vector2i) -> bool:
	return get_state(cell) != State.UNEXPLORED


func is_unexplored(cell: Vector2i) -> bool:
	return get_state(cell) == State.UNEXPLORED


## Opponents, clues, and job markers are only shown on currently visible tiles.
func is_entity_visible(cell: Vector2i) -> bool:
	return is_visible(cell)


func get_explored_count() -> int:
	var count := 0
	for state_val in _cells:
		if state_val != State.UNEXPLORED:
			count += 1
	return count


func reveal_around(origin: Vector2i, radius: int = -1) -> Array[Vector2i]:
	var r := default_radius if radius < 0 else maxi(0, radius)
	for i in range(_cells.size()):
		if _cells[i] == State.VISIBLE:
			_cells[i] = State.EXPLORED

	var newly_revealed: Array[Vector2i] = []
	if not is_in_bounds(origin):
		return newly_revealed

	var r_sq := r * r + 1
	var min_x := maxi(0, origin.x - r)
	var max_x := mini(width - 1, origin.x + r)
	var min_y := maxi(0, origin.y - r)
	var max_y := mini(height - 1, origin.y + r)

	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var dx := x - origin.x
			var dy := y - origin.y
			if dx * dx + dy * dy > r_sq:
				continue
			var target := Vector2i(x, y)
			if not _has_line_of_sight(origin, target):
				continue
			var i := _idx(target)
			if _cells[i] == State.UNEXPLORED:
				newly_revealed.append(target)
			_cells[i] = State.VISIBLE
	return newly_revealed


func to_mask_bytes() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(_cells.size())
	for i in range(_cells.size()):
		match _cells[i]:
			State.VISIBLE:
				out[i] = 255
			State.EXPLORED:
				out[i] = 128
			_:
				out[i] = 0
	return out


func _idx(cell: Vector2i) -> int:
	return cell.y * width + cell.x


func _has_line_of_sight(origin: Vector2i, target: Vector2i) -> bool:
	if origin == target:
		return true
	var steps := maxi(absi(target.x - origin.x), absi(target.y - origin.y)) * 2
	var prev := origin
	for s in range(1, steps):
		var t := float(s) / float(steps)
		var sample := Vector2i(
			roundi(lerpf(float(origin.x), float(target.x), t)),
			roundi(lerpf(float(origin.y), float(target.y), t))
		)
		if sample == target or sample == prev:
			continue
		prev = sample
		if is_opaque(sample):
			return false
	return true
