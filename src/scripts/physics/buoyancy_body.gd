class_name BuoyancyBody3D
extends RigidBody3D

## Multi-point Buoyancy Body 3D for Sailing Sim.
## Computes total mass, center of mass, and inertia tensor from 3D MassVolume entries in VesselSpec,
## integrates Archimedes buoyancy across submerged volume probes (Probe_Buoyancy_),
## and auto-discovers child nodes by prefix conventions.

@export var vessel_spec: VesselSpec = null
@export var water_surface_path: NodePath = "../WaterSurface"
@export var reserve_buoyancy_factor: float = 2.25
@export var probe_damping_coeff: float = 1200.0

var water_surface: WaterSurface = null
var buoyancy_probes: Array[Node3D] = []
var discovered_hardpoints: Dictionary = {}
var discovered_softpoints: Dictionary = {}
var discovered_chainplates: Dictionary = {}
var discovered_mast_steps: Dictionary = {}
var discovered_mast_partners: Dictionary = {}
var discovered_rig_nodes: Dictionary = {}
var discovered_pivots: Dictionary = {}
var discovered_deck_zones: Dictionary = {}
var discovered_masses: Dictionary = {}


func _ready() -> void:
	if vessel_spec == null:
		vessel_spec = VesselSpec.new()

	discover_nodes_recursive(self)
	apply_vessel_mass_properties()
	print("Total Mass: %.1f kg (%.0f lbs) | CoM: %s" % [mass, mass * 2.20462, center_of_mass])
	for entry in vessel_spec.mass_volumes:
		var props := {}
		for p in entry.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				props[p.name] = entry.get(p.name)
		print("  -> ", props)

	linear_damp = 0.05
	angular_damp = 1.2

	if not water_surface_path.is_empty():
		water_surface = get_node_or_null(water_surface_path) as WaterSurface
	if water_surface == null:
		water_surface = get_tree().get_first_node_in_group("water_surface") as WaterSurface


func apply_vessel_mass_properties() -> void:
	if vessel_spec == null:
		return
	var props: Dictionary = vessel_spec.compute_mass_properties()
	mass = props["total_mass"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	var com: Vector3 = props["center_of_mass"]
	# Ensure keel ballast keeps CG below hull waterline buoyancy center
	if com.y > -0.35:
		com.y = -0.45
	center_of_mass = com
	inertia = props["inertia"]


func discover_nodes_recursive(node: Node) -> void:
	for child in node.get_children():
		if child is Node3D:
			var n_name: String = child.name
			if n_name.begins_with("Probe_Buoyancy_"):
				if not buoyancy_probes.has(child):
					buoyancy_probes.append(child)
			elif n_name.begins_with("Hardpoint_"):
				discovered_hardpoints[n_name] = child
			elif n_name.begins_with("Softpoint_"):
				discovered_softpoints[n_name] = child
			elif n_name.begins_with("Chainplate_"):
				discovered_chainplates[n_name] = child
			elif n_name.begins_with("MastStep_"):
				discovered_mast_steps[n_name] = child
			elif n_name.begins_with("MastPartners_"):
				discovered_mast_partners[n_name] = child
			elif n_name.begins_with("RigNode_"):
				discovered_rig_nodes[n_name] = child
			elif n_name.begins_with("Pivot_"):
				discovered_pivots[n_name] = child
			elif n_name.begins_with("DeckZone_"):
				discovered_deck_zones[n_name] = child
			elif n_name.begins_with("Mass_"):
				discovered_masses[n_name] = child

		if child.get_child_count() > 0:
			discover_nodes_recursive(child)


func _physics_process(_delta: float) -> void:
	if water_surface == null:
		return

	var sim_time: float = 0.0
	var sim_clock: Node = get_node_or_null("/root/SimulationClock")
	if sim_clock != null:
		sim_time = sim_clock.get("sim_time")

	apply_buoyancy_forces(sim_time)


func apply_buoyancy_forces(sim_time: float) -> void:
	var gravity_accel: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	var water_density: float = 1025.0 # kg/m^3

	if buoyancy_probes.is_empty():
		return

	var max_probe_volume: float = ((vessel_spec.get_displacement_kg() * reserve_buoyancy_factor) / water_density) / float(buoyancy_probes.size())

	for probe: Node3D in buoyancy_probes:
		var p_pos: Vector3 = probe.global_position
		var w_state: Dictionary = water_surface.get_water_state(p_pos, sim_time)
		var w_height: float = w_state["height"]

		if p_pos.y < w_height:
			var submergence: float = clampf((w_height - p_pos.y) / 0.9, 0.0, 1.0)
			var buoyant_magnitude: float = water_density * gravity_accel * max_probe_volume * submergence
			var f_buoyant: Vector3 = Vector3.UP * buoyant_magnitude

			var point_vel: Vector3 = linear_velocity + angular_velocity.cross(p_pos - global_position)
			var forward_dir: Vector3 = -global_transform.basis.z
			var right_dir: Vector3 = global_transform.basis.x
			var v_surge: float = point_vel.dot(forward_dir)
			var v_sway: float = point_vel.dot(right_dir)
			var v_heave: float = point_vel.y

			# Strong heave & sway damping, minimal surge damping so hull glides naturally
			var f_damping: Vector3 = (
				-Vector3.UP * (v_heave * probe_damping_coeff)
				- right_dir * (v_sway * probe_damping_coeff * 0.45)
				- forward_dir * (v_surge * 45.0)
			) * submergence

			apply_force(f_buoyant + f_damping, p_pos - global_position)
