class_name EncounterState
extends RefCounted
## Pure-logic state container for a turn-based encounter with snapshot undo support.

enum Outcome { ONGOING, WON_FIGHT, WON_TALK, WON_SNEAK, LOST }

var outcome: int = Outcome.ONGOING
var turn_index: int = 0
var ap: int = 3
var max_ap: int = 3
var ren_composure: int = 8
var ren_max_composure: int = 10
var ren_block: int = 0
var opp_resolve: int = 10
var opp_max_resolve: int = 10
var opp_guard: int = 0
var opp_talk: int = 0
var opp_max_talk: int = 7
var intent_skipped: bool = false
var opponent_distracted: bool = false
var undo_locked: bool = false
var hand: Array[CardData] = []
var draw_pile: Array[CardData] = []
var discard_pile: Array[CardData] = []
var last_log: String = ""


func is_finished() -> bool:
	return outcome != Outcome.ONGOING


func to_snapshot() -> Dictionary:
	return {
		"outcome": outcome,
		"turn_index": turn_index,
		"ap": ap,
		"max_ap": max_ap,
		"ren_composure": ren_composure,
		"ren_max_composure": ren_max_composure,
		"ren_block": ren_block,
		"opp_resolve": opp_resolve,
		"opp_max_resolve": opp_max_resolve,
		"opp_guard": opp_guard,
		"opp_talk": opp_talk,
		"opp_max_talk": opp_max_talk,
		"intent_skipped": intent_skipped,
		"opponent_distracted": opponent_distracted,
		"undo_locked": undo_locked,
		"hand": hand.duplicate(),
		"draw_pile": draw_pile.duplicate(),
		"discard_pile": discard_pile.duplicate(),
		"last_log": last_log,
	}


func restore_snapshot(snap: Dictionary) -> void:
	outcome = int(snap.get("outcome", Outcome.ONGOING))
	turn_index = int(snap.get("turn_index", 0))
	ap = int(snap.get("ap", 3))
	max_ap = int(snap.get("max_ap", 3))
	ren_composure = int(snap.get("ren_composure", 8))
	ren_max_composure = int(snap.get("ren_max_composure", 10))
	ren_block = int(snap.get("ren_block", 0))
	opp_resolve = int(snap.get("opp_resolve", 10))
	opp_max_resolve = int(snap.get("opp_max_resolve", 10))
	opp_guard = int(snap.get("opp_guard", 0))
	opp_talk = int(snap.get("opp_talk", 0))
	opp_max_talk = int(snap.get("opp_max_talk", 7))
	intent_skipped = bool(snap.get("intent_skipped", false))
	opponent_distracted = bool(snap.get("opponent_distracted", false))
	undo_locked = bool(snap.get("undo_locked", false))
	hand = _copy_cards(snap.get("hand", []))
	draw_pile = _copy_cards(snap.get("draw_pile", []))
	discard_pile = _copy_cards(snap.get("discard_pile", []))
	last_log = String(snap.get("last_log", ""))


func _copy_cards(raw: Variant) -> Array[CardData]:
	var out: Array[CardData] = []
	if raw is Array:
		for item in raw:
			if item is CardData:
				out.append(item)
	return out
