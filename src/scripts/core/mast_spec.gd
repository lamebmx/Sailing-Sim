class_name MastSpec
extends Resource

## Specification for spars/masts (supports single-mast sloops, ketch, yawl, schooner rigs).

@export var mast_id: String = "main"
@export var step_node: String = "MastStep_Main"
@export var partners_node: String = "MastPartners_Main"
@export var is_keel_stepped: bool = false
@export var i_ft: float = 33.5
@export var j_ft: float = 12.83
@export var p_ft: float = 34.75
@export var e_ft: float = 11.17
@export_range(0.0, 1.0) var wear_health: float = 1.0


func _init(
	p_id: String = "main",
	p_step: String = "MastStep_Main",
	p_partners: String = "MastPartners_Main",
	p_keel_stepped: bool = false,
	p_i: float = 33.5,
	p_j: float = 12.83,
	p_p: float = 34.75,
	p_e: float = 11.17,
	p_wear: float = 1.0
) -> void:
	mast_id = p_id
	step_node = p_step
	partners_node = p_partners
	is_keel_stepped = p_keel_stepped
	i_ft = p_i
	j_ft = p_j
	p_ft = p_p
	e_ft = p_e
	wear_health = p_wear


func get_i_m() -> float:
	return i_ft * 0.3048


func get_j_m() -> float:
	return j_ft * 0.3048


func get_p_m() -> float:
	return p_ft * 0.3048


func get_e_m() -> float:
	return e_ft * 0.3048
