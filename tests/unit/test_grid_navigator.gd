extends GutTest
## Unit tests for GridNavigator and District map walkability.

const DistrictScript := preload("res://scripts/world/district.gd")


func test_initial_grid_walkable_and_bounds() -> void:
	var nav := GridNavigator.new(10, 8)
	assert_true(nav.is_in_bounds(Vector2i(0, 0)), "origin in bounds")
	assert_true(nav.is_in_bounds(Vector2i(9, 7)), "bottom-right in bounds")
	assert_false(nav.is_in_bounds(Vector2i(-1, 0)), "negative x out of bounds")
	assert_false(nav.is_in_bounds(Vector2i(10, 0)), "width out of bounds")
	assert_true(nav.is_walkable(Vector2i(4, 4)), "open cell is walkable")
	assert_false(nav.is_walkable(Vector2i(0, 8)), "out of bounds not walkable")


func test_blocked_cells_and_four_way_detour() -> void:
	var nav := GridNavigator.new(8, 8)
	for y in range(1, 7):
		nav.set_blocked(Vector2i(3, y), true)

	var start := Vector2i(1, 3)
	var goal := Vector2i(5, 3)
	var path := nav.find_path(start, goal)

	assert_gt(path.size(), 0, "path should detour around wall")
	assert_eq(path[path.size() - 1], goal, "path ends at goal")
	var prev := start
	for cell in path:
		assert_true(nav.is_walkable(cell), "path cell must be walkable")
		assert_eq(nav.get_manhattan_distance(prev, cell), 1, "steps must be 4-directional")
		prev = cell


func test_unreachable_returns_empty() -> void:
	var nav := GridNavigator.new(6, 6)
	var goal := Vector2i(4, 4)
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		nav.set_blocked(goal + offset, true)
	var path := nav.find_path(Vector2i(0, 0), goal)
	assert_eq(path.size(), 0, "enclosed goal has no path")


func test_step_in_direction_respects_walls() -> void:
	var nav := GridNavigator.new(6, 6)
	nav.set_blocked(Vector2i(2, 1), true)
	assert_eq(
		nav.step_in_direction(Vector2i(1, 1), Vector2i(1, 0)),
		Vector2i(1, 1),
		"blocked step keeps Ren in place"
	)
	assert_eq(
		nav.step_in_direction(Vector2i(1, 1), Vector2i(0, 1)),
		Vector2i(1, 2),
		"open step advances 1 tile"
	)


func test_district_map_has_valid_size_and_reachable_landmarks() -> void:
	assert_eq(
		DistrictScript.DISTRICT_MAP.size(),
		DistrictScript.MAP_HEIGHT,
		"district row count matches"
	)
	var nav := GridNavigator.new(DistrictScript.MAP_WIDTH, DistrictScript.MAP_HEIGHT)
	var spawn := Vector2i(-1, -1)
	var rest := Vector2i(-1, -1)
	var exit_pos := Vector2i(-1, -1)

	for y in range(DistrictScript.MAP_HEIGHT):
		var row: String = DistrictScript.DISTRICT_MAP[y]
		assert_eq(row.length(), DistrictScript.MAP_WIDTH, "row %d length matches" % y)
		for x in range(DistrictScript.MAP_WIDTH):
			var ch := row[x]
			var cell := Vector2i(x, y)
			if ch in DistrictGenerator.BLOCKED_CHARS:
				nav.set_blocked(cell, true)
			elif ch == "S":
				spawn = cell
			elif ch == "R":
				rest = cell
			elif ch == "E":
				exit_pos = cell

	assert_ne(spawn, Vector2i(-1, -1), "spawn exists")
	assert_ne(rest, Vector2i(-1, -1), "noodle rest spot exists")
	assert_ne(exit_pos, Vector2i(-1, -1), "lift lobby exit exists")
	assert_gt(nav.find_path(spawn, rest).size(), 0, "noodle stall is reachable")
	assert_gt(nav.find_path(spawn, exit_pos).size(), 0, "lift lobby exit is reachable")
	assert_true("B" in DistrictGenerator.BLOCKED_CHARS, "bicycle rack blocks movement")
	assert_false(";" in DistrictGenerator.BLOCKED_CHARS, "drain grate stays walkable")
	assert_true(DistrictScript.FOG_RADIUS >= 4, "district fog radius stays readable")
