class_name AutoplayDriver
extends RefCounted
## Debug-only automated playthrough driver using real scene controls and input events.

var _main: Node
var _shots_dir: String


func _init(main_node: Node, shots_dir: String) -> void:
	_main = main_node
	_shots_dir = shots_dir


func run(mode: String) -> int:
	if mode == "continue":
		return await _run_continue()
	return await _run_full()


func _run_full() -> int:
	if not await _phase_menu_to_district():
		return 1
	if not await _run_first_encounter():
		return 1
	if not await _run_second_encounter():
		return 1
	if not await _reach_job_and_exit():
		return 1
	if not await _return_home_night2():
		return 1
	return 0


func _phase_menu_to_district() -> bool:
	# (a) Main menu from clean state
	await _wait_frames(5)
	var menu := _main.get("_current_scene") as Control
	if menu == null:
		push_error("Autoplay: missing MainMenu")
		return false
	await _save_shot("D_a_menu.png")

	var new_night_btn := menu.get("new_night_btn") as Button
	new_night_btn.pressed.emit()
	await _wait_frames(5)

	# (b) Home: pick a job + pack 3 items
	var home := _main.get("_current_scene") as Control
	if home == null or GameState.current_location != "home":
		push_error("Autoplay: expected Home scene")
		return false
	await _setup_home_and_head_out(home)

	# (c) District: walk ~8 steps so explored wash shows behind Ren
	var district := _main.get("_current_scene") as Node2D
	if district == null or GameState.current_location != "district":
		push_error("Autoplay: expected District scene")
		return false
	await _walk_exploration_steps(district, 8)
	await _wait_frames(8)
	if not _verify_explored_behind_ren(district):
		push_error("Autoplay: expected explored fog wash behind Ren")
		return false
	await _save_shot("D_c_district.png")
	return true


func _run_first_encounter() -> bool:
	# (d, e, f) Approach Uncle Lim -> hover preview -> play & undo -> talk-down win
	var district := _main.get("_current_scene") as Node2D
	if not await _walk_adjacent_to_opponent(district, &"suspicious_uncle"):
		push_error("Autoplay: could not reach suspicious_uncle")
		return false
	var enc1 := await _wait_for_encounter()
	if enc1 == null:
		return false
	await _advance_dialogue_if_open(enc1)

	_hover_preferred_card(enc1, &"talk")
	await _wait_frames(4)
	await _save_shot("D_d_encounter_hover.png")

	if not await _test_play_and_undo(enc1):
		return false
	await _save_shot("D_e_encounter_undo.png")

	if not await _win_encounter(enc1, &"talk"):
		push_error("Autoplay: failed talk-down win")
		return false
	await _wait_frames(4)
	await _save_shot("D_f_talk_win.png")
	await _advance_dialogue_if_open(enc1)
	await _wait_frames(5)
	return true


func _run_second_encounter() -> bool:
	# (g) Approach a different opponent (rival_rider) and win via Fight
	var district := _main.get("_current_scene") as Node2D
	if not await _walk_adjacent_to_opponent(district, &"rival_rider"):
		push_error("Autoplay: could not reach rival_rider")
		return false
	var enc2 := await _wait_for_encounter()
	if enc2 == null:
		return false
	await _advance_dialogue_if_open(enc2)
	if not await _win_encounter(enc2, &"fight"):
		push_error("Autoplay: failed fight win")
		return false
	await _wait_frames(4)
	await _save_shot("D_g_fight_win.png")
	await _advance_dialogue_if_open(enc2)
	await _wait_frames(5)
	return true


func _reach_job_and_exit() -> bool:
	# (h) Reach job target then reach exit for "Go deeper / Head home"
	var district := _main.get("_current_scene") as Node2D
	var job_cell: Vector2i = district.get("job_target_cell")
	if not await _walk_to_cell(district, job_cell, [&"debt_collector"]):
		push_error("Autoplay: could not reach job target")
		return false
	await _wait_frames(4)
	if not GameState.job_completed:
		push_error("Autoplay: job not marked completed")
		return false

	var exit_cell: Vector2i = district.get("exit_cell")
	if not await _walk_to_cell(district, exit_cell, [&"debt_collector"]):
		push_error("Autoplay: could not reach exit cell")
		return false
	await _wait_frames(5)
	var hud: CanvasLayer = district.get("hud")
	if not hud.info_popup.visible:
		push_error("Autoplay: exit choice popup did not open")
		return false
	await _save_shot("D_h_exit_choice.png")
	return true


func _return_home_night2() -> bool:
	# (i) Click "Head home" -> Night 2 + increased money
	var district := _main.get("_current_scene") as Node2D
	var hud: CanvasLayer = district.get("hud")
	var actions_box: VBoxContainer = hud.popup_actions_box
	var head_home_btn := _find_button_containing(actions_box, "Head home")
	if head_home_btn == null:
		push_error("Autoplay: missing Head home button")
		return false
	head_home_btn.pressed.emit()
	await _wait_frames(5)

	var home := _main.get("_current_scene") as Control
	if home == null or GameState.current_location != "home":
		push_error("Autoplay: did not return to Home")
		return false
	await _advance_dialogue_if_open(home)
	await _wait_frames(4)
	if not _verify_night2_home_state(home, "Autoplay"):
		return false
	await _save_shot("D_i_home_night2.png")
	return true


func _verify_night2_home_state(home: Control, tag: String) -> bool:
	var ok := true
	if GameState.night != 2 or GameState.money <= 42:
		push_error("%s: expected Night 2 and money > 42, got N%d $%d" % [
			tag, GameState.night, GameState.money
		])
		ok = false
	if GameState.current_job != null or not GameState.bag.is_empty():
		push_error("%s: expected cleared job and empty bag on Night 2" % tag)
		ok = false
	if GameState.composure != GameState.max_composure:
		push_error("%s: expected full composure on Night 2, got %d/%d" % [
			tag, GameState.composure, GameState.max_composure
		])
		ok = false
	var opts := home.get("options_vbox") as VBoxContainer
	var head_btn := _find_button_containing(opts, "Head out")
	if head_btn == null or not head_btn.disabled:
		push_error("%s: expected disabled Head out button on Night 2" % tag)
		ok = false
	return ok


func _find_button_containing(container: Control, needle: String) -> Button:
	for child in container.get_children():
		if child is Button and needle in (child as Button).text:
			return child as Button
	return null


func _run_continue() -> int:
	await _wait_frames(5)
	var menu := _main.get("_current_scene") as Control
	if menu == null:
		push_error("Autoplay continue: missing MainMenu")
		return 1
	var continue_btn := menu.get("continue_btn") as Button
	if continue_btn == null or continue_btn.disabled:
		push_error("Autoplay continue: Continue button is disabled")
		return 1
	continue_btn.pressed.emit()
	await _wait_frames(5)

	var home := _main.get("_current_scene") as Control
	if home == null or GameState.current_location != "home":
		push_error("Autoplay continue: did not load Home")
		return 1
	if not _verify_night2_home_state(home, "Autoplay continue"):
		return 1
	await _save_shot("D_j_continue.png")
	return 0


func _setup_home_and_head_out(home: Control) -> void:
	var opts: VBoxContainer = home.get("options_vbox")
	# Click "Pick a job" (index 0)
	(opts.get_child(0) as Button).pressed.emit()
	await _wait_frames(3)
	# Pick first job (Late Delivery)
	(opts.get_child(0) as Button).pressed.emit()
	await _wait_frames(3)

	# Click "Pack bag" (index 1)
	(opts.get_child(1) as Button).pressed.emit()
	await _wait_frames(3)
	# Swap one item so packing is actively exercised, then confirm
	for child in opts.get_children():
		if child is Button and "Pocket Torch" in (child as Button).text:
			(child as Button).pressed.emit()
			await _wait_frames(2)
			break
	for child in opts.get_children():
		if child is Button and "Confirm bag" in (child as Button).text:
			(child as Button).pressed.emit()
			await _wait_frames(3)
			break

	await _save_shot("D_b_home.png")
	# Click "Head out"
	for child in opts.get_children():
		if child is Button and (child as Button).text.begins_with("Head out"):
			(child as Button).pressed.emit()
			break
	await _wait_frames(5)


func _walk_exploration_steps(district: Node2D, target_steps: int) -> void:
	var start: Vector2i = district.get("ren_cell")
	var nav: GridNavigator = district.get("navigator")
	var job_cell: Vector2i = district.get("job_target_cell")
	var exit_cell: Vector2i = district.get("exit_cell")
	var opp_cells := _unresolved_opponent_cells(district)

	# Pick a reachable tile ~8 steps away that avoids opponents and objectives.
	var best_path: Array[Vector2i] = []
	var best_score := -1
	for y in range(nav.height):
		for x in range(nav.width):
			var c := Vector2i(x, y)
			if not nav.is_walkable(c) or c == job_cell or c == exit_cell:
				continue
			if _is_near_any(c, opp_cells, 1):
				continue
			var path := nav.find_path(start, c)
			if path.size() < target_steps or path.size() > target_steps + 2:
				continue
			if _path_touches_any(path, opp_cells, job_cell, exit_cell):
				continue
			var dist := nav.get_manhattan_distance(start, c)
			if dist > best_score:
				best_score = dist
				best_path = path

	if best_path.is_empty():
		return
	await _follow_step_path(district, best_path)


func _verify_explored_behind_ren(district: Node2D) -> bool:
	var fog: FogGrid = district.get("fog")
	var start: Vector2i = district.get("start_cell")
	return fog.get_state(start) == FogGrid.State.EXPLORED


func _walk_adjacent_to_opponent(district: Node2D, opp_id: StringName) -> bool:
	var tokens: Dictionary = district.get("_opponent_tokens")
	if not tokens.has(opp_id):
		return false
	var opp_cell: Vector2i = tokens[opp_id]["cell"]
	var nav: GridNavigator = district.get("navigator")
	var start: Vector2i = district.get("ren_cell")
	var ignore: Array[StringName] = []
	for other_id in tokens.keys():
		if other_id != opp_id and not GameState.is_opponent_resolved(other_id):
			ignore.append(other_id)

	var best_path: Array[Vector2i] = []
	for delta in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		var adj: Vector2i = opp_cell + delta
		if not nav.is_walkable(adj):
			continue
		var path := _find_safe_path(district, start, adj, ignore)
		if not path.is_empty() and (best_path.is_empty() or path.size() < best_path.size()):
			best_path = path
	if best_path.is_empty():
		return false
	await _follow_step_path(district, best_path)
	return true


func _walk_to_cell(
	district: Node2D, target: Vector2i, avoid_opps: Array[StringName]
) -> bool:
	var start: Vector2i = district.get("ren_cell")
	if start == target:
		return true
	var path := _find_safe_path(district, start, target, avoid_opps)
	if path.is_empty():
		var nav: GridNavigator = district.get("navigator")
		path = nav.find_path(start, target)
	if path.is_empty():
		return false
	await _follow_step_path(district, path)
	return true


func _find_safe_path(
	district: Node2D, start: Vector2i, goal: Vector2i, avoid_opps: Array[StringName]
) -> Array[Vector2i]:
	var base_nav: GridNavigator = district.get("navigator")
	var safe_nav := GridNavigator.new(base_nav.width, base_nav.height)
	for y in range(base_nav.height):
		for x in range(base_nav.width):
			var c := Vector2i(x, y)
			if not base_nav.is_walkable(c):
				safe_nav.set_blocked(c, true)
	var tokens: Dictionary = district.get("_opponent_tokens")
	for opp_id in avoid_opps:
		if not GameState.is_opponent_resolved(opp_id) and tokens.has(opp_id):
			var oc: Vector2i = tokens[opp_id]["cell"]
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if absi(dx) + absi(dy) <= 1:
						var blocked := oc + Vector2i(dx, dy)
						if blocked != start and blocked != goal:
							safe_nav.set_blocked(blocked, true)
	return safe_nav.find_path(start, goal)


func _follow_step_path(district: Node2D, path: Array[Vector2i]) -> void:
	for next_cell in path:
		if not is_instance_valid(district) or not district.is_inside_tree():
			return
		var cur: Vector2i = district.get("ren_cell")
		var dir := next_cell - cur
		var key := _dir_to_keycode(dir)
		if key == KEY_NONE:
			return
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.pressed = true
		ev.echo = false
		district._unhandled_input(ev)
		while is_instance_valid(district) and bool(district.get("_is_stepping")):
			await _wait_frames(1)
		await _wait_frames(1)


func _wait_for_encounter() -> Control:
	for _i in range(30):
		await _wait_frames(1)
		var scene := _main.get("_current_scene") as Control
		if scene != null and scene.get("rules") != null:
			return scene
	push_error("Autoplay: timed out waiting for Encounter")
	return null


func _advance_dialogue_if_open(scene: Control) -> void:
	var dlg := scene.get("dialogue_box") as DialogueBox
	while dlg != null and dlg.visible:
		dlg.continue_btn.pressed.emit()
		await _wait_frames(3)


func _hover_preferred_card(enc: Control, preferred_type: StringName) -> void:
	var rules: EncounterRules = enc.get("rules")
	var hand: Array[CardData] = rules.state.hand
	var buttons: Array = enc.get("_card_buttons")
	var chosen := 0
	for i in range(hand.size()):
		if hand[i].effect_type == preferred_type and rules.can_play_card(hand[i]).ok:
			chosen = i
			break
	if chosen < buttons.size():
		(buttons[chosen] as Button).grab_focus()
		enc.call("_on_card_hovered", hand[chosen])


func _test_play_and_undo(enc: Control) -> bool:
	var rules: EncounterRules = enc.get("rules")
	var before := rules.state.to_snapshot()
	var buttons: Array = enc.get("_card_buttons")
	var hand: Array[CardData] = rules.state.hand
	var play_idx := -1
	for i in range(hand.size()):
		if rules.can_play_card(hand[i]).ok:
			play_idx = i
			break
	if play_idx < 0 or play_idx >= buttons.size():
		push_error("Autoplay: no playable card for Undo test")
		return false

	_select_and_play(enc, buttons[play_idx] as Button)
	await _wait_encounter_idle(enc)
	if rules.state.ap == int(before["ap"]):
		push_error("Autoplay: playing card did not change AP")
		return false

	var undo_btn := enc.get("undo_btn") as Button
	if undo_btn.disabled:
		push_error("Autoplay: Undo button unexpectedly disabled")
		return false
	undo_btn.pressed.emit()
	await _wait_encounter_idle(enc)

	var after := rules.state.to_snapshot()
	if after["ap"] != before["ap"] or after["opp_talk"] != before["opp_talk"] \
		or after["opp_resolve"] != before["opp_resolve"] \
		or (after["hand"] as Array).size() != (before["hand"] as Array).size():
		push_error("Autoplay: Undo did not restore encounter state")
		return false
	return true


func _win_encounter(enc: Control, style: StringName) -> bool:
	var rules: EncounterRules = enc.get("rules")
	var max_turns := 14
	for _turn in range(max_turns):
		if rules.state.is_finished():
			break
		if rules.state.ren_composure <= 4:
			await _try_use_kopi_in_encounter(enc)
		var guard := 0
		while not rules.state.is_finished() and rules.state.ap > 0 and guard < 8:
			guard += 1
			var idx := _pick_card_index(rules, style)
			if idx < 0:
				break
			var buttons: Array = enc.get("_card_buttons")
			if idx >= buttons.size():
				break
			_select_and_play(enc, buttons[idx] as Button)
			await _wait_encounter_idle(enc)
		if rules.state.is_finished():
			break
		var end_btn := enc.get("end_turn_btn") as Button
		end_btn.pressed.emit()
		await _wait_encounter_idle(enc)

	await _wait_encounter_idle(enc)
	if style == &"talk":
		return rules.state.outcome == EncounterState.Outcome.WON_TALK
	return rules.state.outcome == EncounterState.Outcome.WON_FIGHT


func _try_use_kopi_in_encounter(enc: Control) -> void:
	var bag_btn := enc.get("bag_btn") as Button
	if bag_btn == null:
		return
	bag_btn.pressed.emit()
	await _wait_frames(2)
	var popup := enc.get("info_popup") as PanelContainer
	var box := popup.get_node_or_null("InfoVBox")
	var kopi_btn := box.get_node_or_null("BagUseBtn_kopi_flask") as Button if box else null
	if kopi_btn != null:
		kopi_btn.pressed.emit()
		await _wait_encounter_idle(enc)
	elif popup.visible:
		var close_btn := enc.get("info_close_btn") as Button
		close_btn.pressed.emit()
		await _wait_frames(2)


func _pick_card_index(rules: EncounterRules, style: StringName) -> int:
	var hand := rules.state.hand
	for i in range(hand.size()):
		var c := hand[i]
		if c.effect_type == style and rules.can_play_card(c).ok:
			return i
	for i in range(hand.size()):
		var c := hand[i]
		if c.effect_type == &"distract" and rules.can_play_card(c).ok:
			return i
	for i in range(hand.size()):
		var c := hand[i]
		if c.effect_type == &"block" and rules.can_play_card(c).ok:
			return i
	if style == &"fight":
		for i in range(hand.size()):
			var c := hand[i]
			if c.effect_type == &"talk" and c.secondary_amount > 0 and rules.can_play_card(c).ok:
				return i
	return -1


func _unresolved_opponent_cells(district: Node2D) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var tokens: Dictionary = district.get("_opponent_tokens")
	for opp_id in tokens.keys():
		if not GameState.is_opponent_resolved(opp_id):
			out.append(tokens[opp_id]["cell"])
	return out


func _is_near_any(cell: Vector2i, cells: Array[Vector2i], max_dist: int) -> bool:
	for other in cells:
		if absi(cell.x - other.x) + absi(cell.y - other.y) <= max_dist:
			return true
	return false


func _path_touches_any(
	path: Array[Vector2i], opp_cells: Array[Vector2i], job_cell: Vector2i, exit_cell: Vector2i
) -> bool:
	for c in path:
		if c == job_cell or c == exit_cell or _is_near_any(c, opp_cells, 1):
			return true
	return false


func _dir_to_keycode(dir: Vector2i) -> Key:
	match dir:
		Vector2i(0, -1):
			return KEY_W
		Vector2i(0, 1):
			return KEY_S
		Vector2i(-1, 0):
			return KEY_A
		Vector2i(1, 0):
			return KEY_D
		_:
			return KEY_NONE


## Portrait (touch) hands select on the first tap and play on the second.
func _select_and_play(enc: Control, btn: Button) -> void:
	btn.pressed.emit()
	if bool(enc.get("_is_portrait")):
		var idx: int = (enc.get("_card_buttons") as Array).find(btn)
		var fresh: Array = enc.get("_card_buttons")
		if idx < 0:
			idx = int(enc.get("_selected_index"))
		if idx >= 0 and idx < fresh.size():
			(fresh[idx] as Button).pressed.emit()


## Waits for card/enemy-turn animations, and for the closing line once a fight ends.
func _wait_encounter_idle(enc: Control) -> void:
	var dlg := enc.get("dialogue_box") as DialogueBox
	for _i in range(900):
		var busy := bool(enc.get("_busy"))
		var finishing := bool(enc.get("_finishing_started"))
		if not busy and not finishing:
			return
		if finishing and dlg != null and dlg.visible:
			return
		var reward := enc.get("_reward") as CardRewardPick
		if reward != null and is_instance_valid(reward) and reward.is_inside_tree():
			reward.select(0)
			reward.take()
		await _main.get_tree().process_frame


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await _main.get_tree().process_frame


func _save_shot(filename: String) -> void:
	await _wait_frames(3)
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	var path := _shots_dir.path_join(filename)
	var img := _main.get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	if err != OK:
		push_error("Autoplay: failed saving %s (%s)" % [path, error_string(err)])
	else:
		print("Autoplay saved: %s" % path)
