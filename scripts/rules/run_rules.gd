class_name RunRules
extends RefCounted
## Pure-logic run loop rules: bag validation, payouts, composure-zero cuts, and progression.

const BAG_SIZE: int = 3
const DEFAULT_RENT_COST: int = 35

const JOB_PATHS := {
	&"late_delivery": "res://data/jobs/late_delivery.tres",
	&"hawker_bargain": "res://data/jobs/hawker_bargain.tres",
	&"wrong_floor": "res://data/jobs/wrong_floor.tres",
}

const ITEM_PATHS := {
	&"kopi_flask": "res://data/items/kopi_flask.tres",
	&"spare_poncho": "res://data/items/spare_poncho.tres",
	&"umbrella": "res://data/items/umbrella.tres",
	&"torch": "res://data/items/torch.tres",
	&"bribe_snacks": "res://data/items/bribe_snacks.tres",
	&"old_phone": "res://data/items/old_phone.tres",
}


static func load_all_jobs() -> Array[JobData]:
	var out: Array[JobData] = []
	for key in [&"late_delivery", &"hawker_bargain", &"wrong_floor"]:
		var job := load_job(key)
		if job != null:
			out.append(job)
	return out


static func load_job(job_id: StringName) -> JobData:
	var path: String = JOB_PATHS.get(job_id, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var job := load(path) as JobData
	return job.duplicate(true) as JobData if job != null else null


static func load_all_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for key in [
		&"kopi_flask",
		&"spare_poncho",
		&"umbrella",
		&"torch",
		&"bribe_snacks",
		&"old_phone",
	]:
		var item := load_item(key)
		if item != null:
			out.append(item)
	return out


static func load_item(item_id: StringName) -> ItemData:
	var path: String = ITEM_PATHS.get(item_id, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var item := load(path) as ItemData
	return item.duplicate(true) as ItemData if item != null else null


static func validate_bag(bag_items: Array) -> Dictionary:
	if bag_items.size() != BAG_SIZE:
		return {
			"ok": false,
			"reason": "Pack exactly %d items (%d selected)." % [BAG_SIZE, bag_items.size()],
		}
	var seen: Dictionary = {}
	for entry in bag_items:
		var item_id := ""
		if entry is ItemData:
			item_id = String((entry as ItemData).id)
		else:
			item_id = String(entry)
		if item_id.is_empty():
			return {"ok": false, "reason": "Bag contains an invalid item."}
		if seen.has(item_id):
			return {"ok": false, "reason": "Choose %d different items." % BAG_SIZE}
		seen[item_id] = true
	return {"ok": true, "reason": ""}


static func can_head_out(job: JobData, bag_items: Array) -> Dictionary:
	var missing_job := job == null
	var bag_check := validate_bag(bag_items)
	var missing_bag := not bool(bag_check.get("ok", false))
	if missing_job and missing_bag:
		return {
			"ok": false,
			"reason": "pick a job & pack %d items (%d/%d)" % [BAG_SIZE, bag_items.size(), BAG_SIZE],
		}
	if missing_job:
		return {"ok": false, "reason": "pick a job first"}
	if missing_bag:
		return {
			"ok": false,
			"reason": "pack %d items (%d/%d)" % [BAG_SIZE, bag_items.size(), BAG_SIZE],
		}
	return {"ok": true, "reason": ""}


static func calculate_job_payout(job: JobData, depth: int = 1) -> int:
	if job == null:
		return 0
	var extra_depth := maxi(0, depth - 1)
	return maxi(0, job.pay + extra_depth * 6)


static func calculate_composure_zero_cut(run_earnings: int, current_money: int) -> int:
	if current_money <= 0:
		return 0
	if run_earnings > 0:
		var half := int(ceil(float(run_earnings) * 0.5))
		return mini(current_money, maxi(1, half))
	return mini(current_money, maxi(1, mini(5, current_money)))


static func apply_return_home(snapshot: Dictionary, composure_zero: bool) -> Dictionary:
	var money: int = maxi(0, int(snapshot.get("money", 0)))
	var run_earnings: int = maxi(0, int(snapshot.get("run_earnings", 0)))
	var night: int = maxi(1, int(snapshot.get("night", 1)))
	var max_comp: int = maxi(1, int(snapshot.get("max_composure", 10)))

	var cut := calculate_composure_zero_cut(run_earnings, money) if composure_zero else 0
	var next_money := maxi(0, money - cut)
	# Resting at home restores Composure to max on a new night.
	var next_composure := max_comp

	var notebook: Array = []
	if snapshot.get("notebook", []) is Array:
		notebook = (snapshot["notebook"] as Array).duplicate()
	var unlocked_cards: Array = []
	if snapshot.get("unlocked_cards", []) is Array:
		unlocked_cards = (snapshot["unlocked_cards"] as Array).duplicate()
	var flat_upgrades: Array = []
	if snapshot.get("flat_upgrades", []) is Array:
		flat_upgrades = (snapshot["flat_upgrades"] as Array).duplicate()
	var map_shortcuts: Array = []
	if snapshot.get("map_shortcuts", []) is Array:
		map_shortcuts = (snapshot["map_shortcuts"] as Array).duplicate()

	return {
		"money": next_money,
		"cut_lost": cut,
		"night": night + 1,
		"composure": next_composure,
		"max_composure": max_comp,
		"rent_paid": bool(snapshot.get("rent_paid", false)),
		"notebook": notebook,
		"unlocked_cards": unlocked_cards,
		"flat_upgrades": flat_upgrades,
		"map_shortcuts": map_shortcuts,
		"temp_buffs": {},
		"bag": [],
		"run_earnings": 0,
		"current_job_id": "",
		"job_completed": false,
		"resolved_opponents": [],
		"district_depth": 1,
	}


static func scale_opponent_for_depth(template: OpponentData, depth: int) -> OpponentData:
	if template == null:
		return null
	var copy := template.duplicate(true) as OpponentData
	var extra := maxi(0, depth - 1)
	if extra > 0:
		copy.max_composure += extra * 2
		copy.patience += extra
		copy.reward_money += extra * 4
	return copy
