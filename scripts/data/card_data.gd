class_name CardData
extends Resource
## Data definition for an encounter skill card.

@export var id: StringName = &""
@export var card_name: String = ""
@export var ap_cost: int = 1
@export var effect_type: StringName = &"persuade"
@export var effect_amount: int = 0
@export var secondary_amount: int = 0
@export var tags: Array[StringName] = []
@export_multiline var description: String = ""


func is_talk_card() -> bool:
	return &"talk" in tags


func is_fight_card() -> bool:
	return &"fight" in tags
