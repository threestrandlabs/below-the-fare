extends GutTest
## Unit tests for FogGrid visibility, explored wash, and line-of-sight occlusion.


func test_initial_state_unexplored() -> void:
	var fog := FogGrid.new(12, 12, 4)
	assert_true(fog.is_unexplored(Vector2i(0, 0)), "starts unexplored")
	assert_eq(fog.get_explored_count(), 0, "explored count starts at 0")


func test_reveal_clears_radius_and_leaves_explored_wash() -> void:
	var fog := FogGrid.new(24, 24, 4)
	var revealed := fog.reveal_around(Vector2i(10, 10))
	assert_gt(revealed.size(), 0, "first reveal discovers tiles")
	assert_true(fog.is_visible(Vector2i(10, 10)), "origin is visible")
	assert_true(fog.is_visible(Vector2i(14, 10)), "tile at radius 4 is visible")
	assert_true(fog.is_unexplored(Vector2i(15, 10)), "tile beyond radius stays unexplored")

	fog.reveal_around(Vector2i(18, 10))
	assert_eq(
		fog.get_state(Vector2i(10, 10)),
		FogGrid.State.EXPLORED,
		"old visible tile becomes explored wash"
	)
	assert_false(fog.is_visible(Vector2i(10, 10)), "old tile is no longer visible")
	assert_true(fog.is_visible(Vector2i(18, 10)), "new origin is visible")


func test_revisiting_explored_tiles_returns_no_new_reveals() -> void:
	var fog := FogGrid.new(16, 16, 3)
	var first := fog.reveal_around(Vector2i(8, 8))
	assert_gt(first.size(), 0, "initial reveal returns discovered tiles")
	var second := fog.reveal_around(Vector2i(8, 8))
	assert_eq(second.size(), 0, "same spot reveals no new tiles")


func test_opaque_wall_occludes_behind_while_staying_visible() -> void:
	var fog := FogGrid.new(16, 16, 4)
	fog.set_opaque(Vector2i(9, 8), true)
	fog.reveal_around(Vector2i(8, 8))

	assert_true(fog.is_visible(Vector2i(9, 8)), "wall itself is visible")
	assert_true(fog.is_unexplored(Vector2i(10, 8)), "tile directly behind wall stays hidden")


func test_mask_bytes_encoding() -> void:
	var fog := FogGrid.new(4, 4, 1)
	fog.reveal_around(Vector2i(0, 0), 1)
	fog.reveal_around(Vector2i(3, 3), 0)
	var bytes := fog.to_mask_bytes()
	assert_eq(bytes.size(), 16, "mask size equals width * height")
	assert_eq(bytes[0], 128, "explored tile encodes as 128")
	assert_eq(bytes[15], 255, "visible tile encodes as 255")
	assert_eq(bytes[2], 0, "unexplored tile encodes as 0")


func test_entity_visibility_per_fog_state() -> void:
	var fog := FogGrid.new(20, 20, 3)
	var target := Vector2i(4, 4)
	assert_false(fog.is_entity_visible(target), "unexplored tile hides entities")
	assert_false(fog.is_entity_visible(Vector2i(-1, 0)), "out-of-bounds tile hides entities")

	fog.reveal_around(Vector2i(4, 4))
	assert_true(fog.is_visible(target), "tile becomes visible")
	assert_true(fog.is_entity_visible(target), "visible tile shows entities")

	fog.reveal_around(Vector2i(14, 14))
	assert_true(fog.is_explored(target), "previous tile stays explored")
	assert_false(fog.is_visible(target), "previous tile is no longer visible")
	assert_false(
		fog.is_entity_visible(target),
		"explored-not-visible tile hides opponents, clues, and job markers"
	)
