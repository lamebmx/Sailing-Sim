class_name StandingStaySpec
extends Resource

## Specification for standing rigging stays and shrouds connecting hull chainplates to spar nodes.

@export var stay_id: String = ""
@export var hull_anchor: String = ""
@export var mast_node: String = ""
@export var stiffness_ea: float = 1.8e6
@export var pretension_lbs: float = 600.0
@export var breaking_load_lbs: float = 7000.0
@export_range(0.0, 1.0) var wear_health: float = 1.0


func _init(
	p_id: String = "",
	p_hull: String = "",
	p_mast: String = "",
	p_ea: float = 1.8e6,
	p_pretension: float = 600.0,
	p_breaking: float = 7000.0,
	p_wear: float = 1.0
) -> void:
	stay_id = p_id
	hull_anchor = p_hull
	mast_node = p_mast
	stiffness_ea = p_ea
	pretension_lbs = p_pretension
	breaking_load_lbs = p_breaking
	wear_health = p_wear


func get_pretension_newtons() -> float:
	return pretension_lbs * 4.4482216


func get_breaking_load_newtons() -> float:
	return breaking_load_lbs * 4.4482216
