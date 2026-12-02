extends Node
## Global run + persistent state and event bus for HUD, Home, District, and Encounter.

signal composure_changed(current: int, maximum: int)
signal money_changed(amount: int)
signal night_changed(night: int)
signal bag_changed(items: Array[ItemData])
signal notebook_changed(entries: Array[String])
signal job_changed(job: JobData)
signal job_completed_changed(completed: bool)
signal rent_changed(rent_paid: bool)
signal depth_changed(depth: int)
signal turn_advanced(turn_count: int)
signal scene_requested(scene_name: String)
signal encounter_requested(opponent_id: StringName)
signal encounter_completed(opponent_id: StringName, outcome: int)

const DEFAULT_UNLOCKED_CARDS: Array[StringName] = [
	&"haggle",
	&"apologise",
	&"swing_helmet",
	&"dodge",
	&"distract",
	&"slip_away",
]

var composure: int = 10
var max_composure: int = 10
var money: int = 42
var night: int = 1
var turn_count: int = 0
var run_seed: int = 0
var district_depth: int = 1
var run_earnings: int = 0
var rent_paid: bool = false
var rent_amount: int = RunRules.DEFAULT_RENT_COST
var bag: Array[ItemData] = []
var notebook: Array[String] = []
var unlocked_cards: Array[StringName] = DEFAULT_UNLOCKED_CARDS.duplicate()
var flat_upgrades: Array[StringName] = []
var map_shortcuts: Array[StringName] = []
var collected_clues: Array[StringName] = []
var temp_buffs: Dictionary = {}
var current_job: JobData = null
var job_completed: bool = false
var active_opponent_id: StringName = &"debt_collector"
var resolved_opponents: Array[StringName] = []
var current_location: String = "home"
var last_return_summary: Dictionary = {}
var debug_shot_mode: bool = false


func _ready() -> void:
	if bag.is_empty():
		_init_starter_state()


func reset_run(seed_value: int = 0) -> void:
	run_seed = seed_value if seed_value != 0 else randi()
	max_composure = 10
	composure = max_composure
	money = 42
	night = 1
	turn_count = 0
	district_depth = 1
	run_earnings = 0
	rent_paid = false
	rent_amount = RunRules.DEFAULT_RENT_COST
	unlocked_cards = DEFAULT_UNLOCKED_CARDS.duplicate()
	flat_upgrades.clear()
	map_shortcuts.clear()
	collected_clues.clear()
	temp_buffs.clear()
	resolved_opponents.clear()
	job_completed = false
	current_location = "home"
	last_return_summary.clear()
	_init_starter_state()
	_emit_all()


func set_bag_items(items: Array[ItemData]) -> bool:
	var check := RunRules.validate_bag(items)
	if not check.ok:
		return false
	bag.clear()
	for item in items:
		bag.append(item.duplicate(true) as ItemData)
	bag_changed.emit(bag)
	return true


func ensure_starter_bag() -> void:
	if bag.size() == RunRules.BAG_SIZE:
		return
	var starter: Array[ItemData] = []
	for id_name in [&"kopi_flask", &"umbrella", &"bribe_snacks"]:
		var item := RunRules.load_item(id_name)
		if item != null:
			starter.append(item)
	if starter.size() == RunRules.BAG_SIZE:
		bag = starter
		bag_changed.emit(bag)


func consume_bag_item(item_id: StringName) -> ItemData:
	for i in range(bag.size()):
		var item := bag[i]
		if item != null and item.id == item_id and item.uses > 0:
			item.uses -= 1
			var used_copy := item.duplicate(true) as ItemData
			if item.uses <= 0:
				bag.remove_at(i)
			bag_changed.emit(bag)
			return used_copy
	return null


func request_encounter(opponent_id: StringName) -> void:
	active_opponent_id = opponent_id
	encounter_requested.emit(opponent_id)


func finish_encounter(opponent_id: StringName, outcome: int) -> void:
	if outcome in [
		EncounterState.Outcome.WON_FIGHT,
		EncounterState.Outcome.WON_TALK,
		EncounterState.Outcome.WON_SNEAK,
	]:
		if not (opponent_id in resolved_opponents):
			resolved_opponents.append(opponent_id)
	encounter_completed.emit(opponent_id, outcome)


func is_opponent_resolved(opponent_id: StringName) -> bool:
	return opponent_id in resolved_opponents


func set_composure(value: int) -> void:
	composure = clampi(value, 0, max_composure)
	composure_changed.emit(composure, max_composure)


func change_composure(delta: int) -> void:
	set_composure(composure + delta)


func add_money(delta: int, track_run_earnings: bool = false) -> void:
	if track_run_earnings and delta > 0:
		run_earnings += delta
	money = maxi(0, money + delta)
	money_changed.emit(money)


func complete_current_job() -> int:
	if current_job == null or job_completed:
		return 0
	job_completed = true
	var payout := RunRules.calculate_job_payout(current_job, district_depth)
	add_money(payout, true)
	job_completed_changed.emit(true)
	return payout


func pay_rent() -> Dictionary:
	if rent_paid:
		return {"ok": false, "reason": "Rent notice is already stamped PAID."}
	if money < rent_amount:
		return {
			"ok": false,
			"reason": "Short on rent ($%d needed, have $%d)." % [rent_amount, money],
		}
	add_money(-rent_amount)
	rent_paid = true
	rent_changed.emit(true)
	return {"ok": true, "reason": "Paid $%d rent." % rent_amount}


func go_deeper() -> void:
	district_depth += 1
	resolved_opponents.clear()
	depth_changed.emit(district_depth)


func return_home(composure_zero: bool = false) -> Dictionary:
	var result := RunRules.apply_return_home({
		"money": money,
		"run_earnings": run_earnings,
		"night": night,
		"composure": composure,
		"max_composure": max_composure,
		"rent_paid": rent_paid,
		"notebook": notebook,
		"unlocked_cards": unlocked_cards,
		"flat_upgrades": flat_upgrades,
		"map_shortcuts": map_shortcuts,
	}, composure_zero)

	money = int(result["money"])
	night = int(result["night"])
	composure = int(result["composure"])
	run_earnings = 0
	district_depth = 1
	turn_count = 0
	temp_buffs.clear()
	bag.clear()
	current_job = null
	job_completed = false
	resolved_opponents.clear()
	current_location = "home"
	last_return_summary = {
		"composure_zero": composure_zero,
		"cut_lost": int(result["cut_lost"]),
		"night": night,
		"money": money,
	}
	_emit_all()
	return last_return_summary


func advance_turn() -> void:
	turn_count += 1
	turn_advanced.emit(turn_count)


func add_notebook_entry(entry: String) -> void:
	if entry.is_empty() or entry in notebook:
		return
	notebook.append(entry)
	notebook_changed.emit(notebook)


func record_clue(clue_id: StringName, clue_text: String) -> bool:
	if clue_id in collected_clues:
		return false
	collected_clues.append(clue_id)
	add_notebook_entry(clue_text)
	return true


func set_current_job(job: JobData) -> void:
	current_job = job.duplicate(true) as JobData if job != null else null
	job_completed = false
	job_changed.emit(current_job)
	job_completed_changed.emit(false)


func _emit_all() -> void:
	composure_changed.emit(composure, max_composure)
	money_changed.emit(money)
	night_changed.emit(night)
	bag_changed.emit(bag)
	notebook_changed.emit(notebook)
	job_changed.emit(current_job)
	job_completed_changed.emit(job_completed)
	rent_changed.emit(rent_paid)
	depth_changed.emit(district_depth)


func to_save_dict() -> Dictionary:
	var bag_data: Array[Dictionary] = []
	for item in bag:
		if item != null:
			bag_data.append({"id": String(item.id), "uses": item.uses})
	var cards_out: Array[String] = []
	for cid in unlocked_cards:
		cards_out.append(String(cid))
	var upgrades_out: Array[String] = []
	for uid in flat_upgrades:
		upgrades_out.append(String(uid))
	var shortcuts_out: Array[String] = []
	for sid in map_shortcuts:
		shortcuts_out.append(String(sid))
	var clues_out: Array[String] = []
	for clid in collected_clues:
		clues_out.append(String(clid))
	var opp_out: Array[String] = []
	for oid in resolved_opponents:
		opp_out.append(String(oid))

	return {
		"location": current_location,
		"composure": composure,
		"max_composure": max_composure,
		"money": money,
		"night": night,
		"turn_count": turn_count,
		"run_seed": run_seed,
		"district_depth": district_depth,
		"run_earnings": run_earnings,
		"rent_paid": rent_paid,
		"rent_amount": rent_amount,
		"current_job_id": String(current_job.id) if current_job != null else "",
		"job_completed": job_completed,
		"bag": bag_data,
		"notebook": notebook.duplicate(),
		"unlocked_cards": cards_out,
		"flat_upgrades": upgrades_out,
		"map_shortcuts": shortcuts_out,
		"collected_clues": clues_out,
		"resolved_opponents": opp_out,
		"temp_buffs": temp_buffs.duplicate(true),
	}


func from_save_dict(data: Dictionary) -> void:
	max_composure = maxi(1, int(data.get("max_composure", 10)))
	composure = clampi(int(data.get("composure", max_composure)), 0, max_composure)
	money = maxi(0, int(data.get("money", 42)))
	night = maxi(1, int(data.get("night", 1)))
	turn_count = maxi(0, int(data.get("turn_count", 0)))
	run_seed = int(data.get("run_seed", 0))
	district_depth = maxi(1, int(data.get("district_depth", 1)))
	run_earnings = maxi(0, int(data.get("run_earnings", 0)))
	rent_paid = bool(data.get("rent_paid", false))
	rent_amount = maxi(1, int(data.get("rent_amount", RunRules.DEFAULT_RENT_COST)))
	current_location = String(data.get("location", "home"))
	job_completed = bool(data.get("job_completed", false))

	var job_id := String(data.get("current_job_id", ""))
	current_job = RunRules.load_job(StringName(job_id)) if not job_id.is_empty() else null

	bag.clear()
	var raw_bag: Variant = data.get("bag", [])
	if raw_bag is Array:
		for entry in raw_bag:
			if entry is Dictionary:
				var item := RunRules.load_item(StringName(String(entry.get("id", ""))))
				if item != null:
					item.uses = maxi(1, int(entry.get("uses", item.uses)))
					bag.append(item)

	notebook = _to_string_array(data.get("notebook", []))
	unlocked_cards = _to_sn_array(data.get("unlocked_cards", DEFAULT_UNLOCKED_CARDS))
	flat_upgrades = _to_sn_array(data.get("flat_upgrades", []))
	map_shortcuts = _to_sn_array(data.get("map_shortcuts", []))
	collected_clues = _to_sn_array(data.get("collected_clues", []))
	resolved_opponents = _to_sn_array(data.get("resolved_opponents", []))
	var raw_buffs: Variant = data.get("temp_buffs", {})
	temp_buffs = (raw_buffs as Dictionary).duplicate(true) if raw_buffs is Dictionary else {}
	_emit_all()


func _init_starter_state() -> void:
	ensure_starter_bag()
	notebook = [
		"Rent slip on fridge: $%d overdue (Flat 04-12)." % rent_amount,
		"Noodle stall stays open past midnight.",
	]
	current_job = RunRules.load_job(&"late_delivery")


func _to_string_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for v in raw:
			out.append(String(v))
	return out


func _to_sn_array(raw: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if raw is Array:
		for v in raw:
			out.append(StringName(String(v)))
	return out
