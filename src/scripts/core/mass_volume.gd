class_name MassVolume
extends Resource

## Volumetric mass entry for rigid body mass, center of mass, and inertia calculations.

@export var volume_id: String = ""
@export var box_size: Vector3 = Vector3(1.0, 1.0, 1.0)
@export var local_position: Vector3 = Vector3.ZERO
@export var density_kg_m3: float = 1000.0
@export var mass_override_kg: float = 0.0
@export var is_dynamic: bool = false
@export_range(0.0, 1.0) var fill_ratio: float = 1.0
@export var description: String = ""


func _init(
	p_id: String = "",
	p_size: Vector3 = Vector3.ONE,
	p_pos: Vector3 = Vector3.ZERO,
	p_density: float = 1000.0,
	p_mass_override: float = 0.0,
	p_is_dynamic: bool = false,
	p_fill_ratio: float = 1.0,
	p_desc: String = ""
) -> void:
	volume_id = p_id
	box_size = p_size
	local_position = p_pos
	density_kg_m3 = p_density
	mass_override_kg = p_mass_override
	is_dynamic = p_is_dynamic
	fill_ratio = p_fill_ratio
	description = p_desc


func get_volume() -> float:
	return absf(box_size.x * box_size.y * box_size.z)


func get_mass() -> float:
	var base_mass: float = mass_override_kg if mass_override_kg > 0.0 else (get_volume() * density_kg_m3)
	return base_mass * (fill_ratio if is_dynamic else 1.0)


func get_center_of_mass() -> Vector3:
	return local_position


## Principal moments of inertia (Ixx, Iyy, Izz) for a solid rectangular box about its own center
func get_inertia_local() -> Vector3:
	var m: float = get_mass()
	if m <= 0.0:
		return Vector3.ZERO
	var w: float = box_size.x
	var h: float = box_size.y
	var d: float = box_size.z
	var i_xx: float = (1.0 / 12.0) * m * (h * h + d * d)
	var i_yy: float = (1.0 / 12.0) * m * (w * w + d * d)
	var i_zz: float = (1.0 / 12.0) * m * (w * w + h * h)
	return Vector3(i_xx, i_yy, i_zz)
