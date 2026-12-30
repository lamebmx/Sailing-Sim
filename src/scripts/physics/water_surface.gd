class_name WaterSurface
extends Node3D

## Water Surface generator and state provider for Sailing Sim.
## Exposes get_water_state(world_pos, sim_time) supporting flat + gentle test swell modes.

@export_enum("flat", "gentle_swell", "jonswap_gerstner") var wave_mode: String = "gentle_swell"
@export var base_water_level: float = 0.0
@export var swell_amplitude: float = 0.35
@export var swell_wavelength: float = 18.0
@export var swell_speed: float = 2.5
@export var current_velocity: Vector3 = Vector3(0.1, 0.0, 0.0)
@export var water_density_kg_m3: float = 1025.0


func get_water_state(world_pos: Vector3, sim_time: float) -> Dictionary:
	var height: float = base_water_level
	var normal: Vector3 = Vector3.UP
	var current: Vector3 = current_velocity
	var depth: float = 15.0 - world_pos.y # Assuming seabed is at Y = -15.0

	if wave_mode == "gentle_swell":
		var k: float = (2.0 * PI) / maxf(0.1, swell_wavelength)
		var omega: float = sqrt(9.8 * k) # Deep water dispersion relation
		var phase: float = k * world_pos.x - omega * sim_time * swell_speed
		height = base_water_level + swell_amplitude * sin(phase)
		
		# Analytical surface normal derivative
		var dh_dx: float = k * swell_amplitude * cos(phase)
		normal = Vector3(-dh_dx, 1.0, 0.0).normalized()
	elif wave_mode == "flat":
		height = base_water_level
		normal = Vector3.UP

	return {
		"height": height,
		"normal": normal,
		"current_velocity": current,
		"depth": maxf(0.1, depth)
	}
