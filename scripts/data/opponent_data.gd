class_name OpponentData
extends Resource
## Data definition for a district encounter opponent.

@export var id: StringName = &""
@export var opponent_name: String = ""
@export var max_composure: int = 10
@export var patience: int = 6
@export var intent_pattern: PackedStringArray = PackedStringArray(["pressure:2", "guard:2"])
@export var reward_money: int = 10
@export var portrait_id: StringName = &""
@export_multiline var description: String = ""
@export_multiline var intro_line: String = ""
@export_multiline var win_fight_line: String = ""
@export_multiline var win_talk_line: String = ""
@export_multiline var win_sneak_line: String = ""
@export_multiline var lose_line: String = ""


func get_intent_for_turn(turn_index: int) -> String:
	if intent_pattern.is_empty():
		return "wait:0"
	return intent_pattern[turn_index % intent_pattern.size()]
