class_name MountedHardwareSpec
extends Resource

## Specification for deck hardware mounted onto DeckZone_ surfaces (T-tracks, cleats, winches, clutches).

@export var hardware_id: String = ""
@export var target_deck_zone: String = ""
@export var local_position: Vector3 = Vector3.ZERO
@export var local_rotation: Vector3 = Vector3.ZERO
@export var mount_type: String = "t_track"
@export var max_load_lbs: float = 3500.0
@export var is_bolted: bool = true
@export var has_backing_plate: bool = true
@export var track_length_m: float = 1.5


func _init(
	p_id: String = "",
	p_zone: String = "",
	p_pos: Vector3 = Vector3.ZERO,
	p_rot: Vector3 = Vector3.ZERO,
	p_type: String = "t_track",
	p_load: float = 3500.0,
	p_bolted: bool = true,
	p_backing: bool = true,
	p_len: float = 1.5
) -> void:
	hardware_id = p_id
	target_deck_zone = p_zone
	local_position = p_pos
	local_rotation = p_rot
	mount_type = p_type
	max_load_lbs = p_load
	is_bolted = p_bolted
	has_backing_plate = p_backing if p_type != "custom_deck" else false
	track_length_m = p_len


func get_max_load_newtons() -> float:
	return max_load_lbs * 4.4482216
