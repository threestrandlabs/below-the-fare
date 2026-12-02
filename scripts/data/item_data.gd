class_name ItemData
extends Resource
## Data definition for a consumable or pocket item packed for a night run.

@export var id: StringName = &""
@export var item_name: String = ""
@export var effect_type: StringName = &"composure"
@export var effect_amount: int = 2
@export var uses: int = 1
@export var usable_in_district: bool = false
@export var usable_in_encounter: bool = true
@export_multiline var description: String = ""
