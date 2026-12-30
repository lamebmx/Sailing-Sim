class_name HydroFoilSpec
extends Resource

## Specification for hydrodynamic lifting surfaces (keels, rudders, wing tips, centerboards).
## Supports NACA series, flat plate profiles, wing keels, spade/transom rudders, and canted dual rudders.

@export var foil_id: String = ""
@export_enum("keel", "rudder") var role: String = "keel"
@export_enum("naca_0012", "naca_63", "flat_plate_squared") var profile_type: String = "naca_0012"
@export var pivot_node: String = ""
@export var chord_root_m: float = 1.2
@export var chord_tip_m: float = 0.8
@export var span_m: float = 1.2
@export var sweep_angle_deg: float = 15.0
@export var leading_edge_offset_m: Vector3 = Vector3.ZERO
@export var cant_angle_deg: float = 0.0
@export var max_deflection_deg: float = 0.0
@export var stall_angle_deg: float = 15.0
@export_range(0.0, 1.0) var fairing_condition: float = 1.0

# Extensible wear & upgrade parameters
@export_range(0.0, 1.0) var fouling_factor: float = 0.0
@export_range(0.0, 1.0) var structural_damage: float = 0.0
@export var upgrade_notes: String = ""


func _init(
	p_id: String = "",
	p_role: String = "keel",
	p_profile: String = "naca_0012",
	p_pivot: String = "",
	p_root: float = 1.2,
	p_tip: float = 0.8,
	p_span: float = 1.2,
	p_sweep: float = 15.0,
	p_offset: Variant = Vector3.ZERO,
	p_cant: float = 0.0,
	p_max_deflection: float = 0.0,
	p_stall: float = 15.0,
	p_fairing: float = 1.0,
	p_fouling: float = 0.0,
	p_damage: float = 0.0,
	p_notes: String = ""
) -> void:
	foil_id = p_id
	role = p_role
	profile_type = p_profile
	pivot_node = p_pivot
	chord_root_m = p_root
	chord_tip_m = p_tip
	span_m = p_span
	sweep_angle_deg = p_sweep
	if p_offset is Vector3:
		leading_edge_offset_m = p_offset
	elif p_offset is float or p_offset is int:
		leading_edge_offset_m = Vector3(0.0, 0.0, float(p_offset))
	else:
		leading_edge_offset_m = Vector3.ZERO
	cant_angle_deg = p_cant
	max_deflection_deg = p_max_deflection
	stall_angle_deg = p_stall
	fairing_condition = p_fairing
	fouling_factor = p_fouling
	structural_damage = p_damage
	upgrade_notes = p_notes


## Computes planform trapezoidal surface area (m^2)
func get_planform_area() -> float:
	return span_m * 0.5 * (chord_root_m + chord_tip_m)


## Computes geometric aspect ratio (AR = span^2 / area)
func get_aspect_ratio() -> float:
	var area: float = get_planform_area()
	return (span_m * span_m) / area if area > 0.0 else 0.0


## Computes Mean Aerodynamic Chord (MAC) in meters
func get_mean_aerodynamic_chord() -> float:
	var sum_chords: float = chord_root_m + chord_tip_m
	if sum_chords <= 0.0:
		return 0.0
	return (2.0 / 3.0) * (chord_root_m + chord_tip_m - (chord_root_m * chord_tip_m) / sum_chords)
