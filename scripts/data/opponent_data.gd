class_name OpponentData
extends Resource
## Data definition for a district encounter opponent.

@export var id: StringName = &""
@export var opponent_name: String = ""
@export var max_composure: int = 10
@export var patience: int = 6
@export var intent_pattern: PackedStringArray = PackedStringArray(["pressure:2", "guard:2"])
@export var reward_money: int = 10
@export_multiline var description: String = ""


func get_intent_for_turn(turn_index: int) -> String:
	if intent_pattern.is_empty():
		return "wait:0"
	return intent_pattern[turn_index % intent_pattern.size()]
