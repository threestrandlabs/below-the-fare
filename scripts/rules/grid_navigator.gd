class_name GridNavigator
extends RefCounted
## Pure-logic 4-directional grid pathfinding wrapper over AStarGrid2D.

var width: int = 24
var height: int = 24
var _astar: AStarGrid2D = AStarGrid2D.new()


func _init(p_width: int = 24, p_height: int = 24) -> void:
	width = maxi(1, p_width)
	height = maxi(1, p_height)
	_astar.region = Rect2i(0, 0, width, height)
	_astar.cell_size = Vector2(1.0, 1.0)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_astar.update()


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func set_blocked(cell: Vector2i, blocked: bool = true) -> void:
	if not is_in_bounds(cell):
		return
	_astar.set_point_solid(cell, blocked)


func set_blocked_cells(cells: Array[Vector2i]) -> void:
	for cell in cells:
		set_blocked(cell, true)


func is_walkable(cell: Vector2i) -> bool:
	return is_in_bounds(cell) and not _astar.is_point_solid(cell)


func find_path(from_cell: Vector2i, to_cell: Vector2i) -> Array[Vector2i]:
	var steps: Array[Vector2i] = []
	if from_cell == to_cell:
		return steps
	if not is_in_bounds(from_cell) or not is_walkable(to_cell):
		return steps
	var raw_path: PackedVector2Array = _astar.get_point_path(from_cell, to_cell)
	if raw_path.size() <= 1:
		return steps
	for i in range(1, raw_path.size()):
		steps.append(Vector2i(roundi(raw_path[i].x), roundi(raw_path[i].y)))
	return steps


func step_in_direction(from_cell: Vector2i, direction: Vector2i) -> Vector2i:
	var next_cell := from_cell + direction
	if is_walkable(next_cell):
		return next_cell
	return from_cell


func get_manhattan_distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)
