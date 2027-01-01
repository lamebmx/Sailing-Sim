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
@export var vessel_path: NodePath = ^"/root/Main/Ericson28Vessel"
@export var streamer_path: NodePath = ^"/root/Main/WorldStreamer"

var _vessel: RigidBody3D
var _streamer: Node

func _ready() -> void:
	_vessel = get_node_or_null(vessel_path)
	_streamer = get_node_or_null(streamer_path)

func _physics_process(_delta: float) -> void:
	if _vessel:
		# Snap WaterSurface position to 100m grid increments around vessel
		global_position.x = snappedf(_vessel.global_position.x, 100.0)
		global_position.z = snappedf(_vessel.global_position.z, 100.0)

func get_water_state(world_pos: Vector3, sim_time: float) -> Dictionary:
	var height: float = base_water_level
	var normal: Vector3 = Vector3.UP
	var current: Vector3 = current_velocity
	var depth: float = 15.0 - world_pos.y # Fallback
	var fetch_km: float = 10.0

	if _streamer:
		var env = _streamer.sample_environment(world_pos)
		current = env["current_velocity"]
		fetch_km = env["fetch_km"]
		depth = -_streamer.get_depth_at(world_pos)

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
