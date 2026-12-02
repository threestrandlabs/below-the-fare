extends Node
## Global run state and event bus for HUD and scene transitions.

signal composure_changed(current: int, maximum: int)
signal money_changed(amount: int)
signal night_changed(night: int)
signal bag_changed(items: Array[ItemData])
signal notebook_changed(entries: Array[String])
signal job_changed(job: JobData)
signal turn_advanced(turn_count: int)
signal scene_requested(scene_name: String)
signal encounter_requested(opponent_id: StringName)
signal encounter_completed(opponent_id: StringName, outcome: int)

var composure: int = 8
var max_composure: int = 10
var money: int = 42
var night: int = 1
var turn_count: int = 0
var run_seed: int = 0
var bag: Array[ItemData] = []
var notebook: Array[String] = []
var current_job: JobData = null
var active_opponent_id: StringName = &"debt_collector"
var resolved_opponents: Array[StringName] = []
var debug_shot_mode: bool = false


func _ready() -> void:
	if bag.is_empty():
		_init_starter_state()


func reset_run(seed_value: int = 0) -> void:
	run_seed = seed_value if seed_value != 0 else randi()
	composure = 8
	max_composure = 10
	money = 42
	night = 1
	turn_count = 0
	resolved_opponents.clear()
	_init_starter_state()
	emit_all()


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


func add_money(delta: int) -> void:
	money = maxi(0, money + delta)
	money_changed.emit(money)


func advance_night() -> void:
	night += 1
	night_changed.emit(night)


func advance_turn() -> void:
	turn_count += 1
	turn_advanced.emit(turn_count)


func add_notebook_entry(entry: String) -> void:
	if entry.is_empty() or entry in notebook:
		return
	notebook.append(entry)
	notebook_changed.emit(notebook)


func set_current_job(job: JobData) -> void:
	current_job = job
	job_changed.emit(current_job)


func emit_all() -> void:
	composure_changed.emit(composure, max_composure)
	money_changed.emit(money)
	night_changed.emit(night)
	bag_changed.emit(bag)
	notebook_changed.emit(notebook)
	job_changed.emit(current_job)


func _init_starter_state() -> void:
	bag.clear()
	for spec in [
		[&"kopi_flask", "Kopi Flask", &"composure", 3, "Warm kopi-o. +3 Composure."],
		[&"umbrella", "Folding Umbrella", &"evade", 2, "Blocks rain and trouble."],
		[&"coin_pouch", "Spare Coins", &"bribe", 5, "Small change for tight spots."],
	]:
		var item := ItemData.new()
		item.id = spec[0]
		item.item_name = spec[1]
		item.effect_type = spec[2]
		item.effect_amount = spec[3]
		item.description = spec[4]
		bag.append(item)

	notebook = [
		"Parcel #404: Deliver to Lorong Kabus Lift Lobby B4.",
		"Noodle stall stays open past midnight.",
	]

	var job := JobData.new()
	job.id = &"job_wrong_floor"
	job.title = "Late Parcel: Lift Lobby B4"
	job.pay = 24
	job.district = "Lorong Kabus"
	job.target_tile_description = "Orange-lit lift lobby behind the hawker centre."
	job.brief = "Drop the parcel at Lift Lobby B4 before heading home."
	current_job = job
