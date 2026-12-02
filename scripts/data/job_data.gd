class_name JobData
extends Resource
## Data definition for a delivery job accepted at the flat.

@export var id: StringName = &""
@export var title: String = ""
@export var pay: int = 18
@export var district: String = "Lorong Kabus"
@export var target_type: StringName = &"lift_b4"
@export var target_tile_description: String = ""
@export_multiline var brief: String = ""
@export var is_teaser: bool = false
