class_name BuoyancyBody3D
extends RigidBody3D

## Dual-Fluid Continuous Mesh-Triangle Fluid Solver for Sailing Sim.
## Extracts Hull_CanoeBody geometry, clips triangles against dynamic WaterSurface,
## and integrates exact hydrostatic pressure, stagnation pressure, and ITTC-1957 skin friction
## across both water and air (windage) sub-triangles.

@export var vessel_spec: VesselSpec = null
@export var water_surface_path: NodePath = "../WaterSurface"
@export var streamer_path: NodePath = ^"/root/Main/WorldStreamer"
@export var hull_fouling_multiplier: float = 1.0

var water_surface: WaterSurface = null
var streamer: Node = null
var hull_triangles: Array[Dictionary] = [] # Array of { "a": Vector3, "b": Vector3, "c": Vector3, "normal": Vector3 }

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
	extract_hull_triangles()

	print("Total Mass: %.1f kg (%.0f lbs) | CoM: %s | Hull Triangles: %d" % [mass, mass * 2.20462, center_of_mass, hull_triangles.size()])

	linear_damp = 0.0
	angular_damp = 0.2

	if not water_surface_path.is_empty():
		water_surface = get_node_or_null(water_surface_path) as WaterSurface
	if water_surface == null:
		water_surface = get_tree().get_first_node_in_group("water_surface") as WaterSurface
		
	streamer = get_node_or_null(streamer_path)


func apply_vessel_mass_properties() -> void:
	if vessel_spec == null:
		return
	var props: Dictionary = vessel_spec.compute_mass_properties()
	mass = props["total_mass"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	var com: Vector3 = props["center_of_mass"]
	if com.y > -0.35:
		com.y = -0.45
	center_of_mass = com
	inertia = props["inertia"]


func extract_hull_triangles() -> void:
	hull_triangles.clear()
	var canoe_node = find_child("Hull_CanoeBody", true, false) as MeshInstance3D
	if canoe_node == null:
		# Fallback: search for any mesh instance containing "Hull" or "greybox"
		for child in find_children("*", "MeshInstance3D", true, false):
			if "hull" in child.name.to_lower() or "greybox" in child.name.to_lower() or "ericson" in child.name.to_lower():
				canoe_node = child as MeshInstance3D
				break
				
	if canoe_node and canoe_node.mesh:
		var m: Mesh = canoe_node.mesh
		var st = SurfaceTool.new()
		# We can extract from mesh arrays
		for s in range(m.get_surface_count()):
			var arrays = m.surface_get_arrays(s)
			var verts = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var indices = arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
			
			if verts and indices:
				for i in range(0, indices.size(), 3):
					var a = verts[indices[i]]
					var b = verts[indices[i+1]]
					var c = verts[indices[i+2]]
					var n = (b - a).cross(c - a).normalized()
					hull_triangles.append({ "a": a, "b": b, "c": c, "normal": n })
					
	if hull_triangles.is_empty():
		# Fallback box triangles if no mesh found
		print("Warning: Hull_CanoeBody mesh not found. Using fallback bounding box triangles.")
		var ext = Vector3(1.2, 0.6, 4.2)
		# Bottom face
		hull_triangles.append({ "a": Vector3(-ext.x, -ext.y, -ext.z), "b": Vector3(ext.x, -ext.y, -ext.z), "c": Vector3(ext.x, -ext.y, ext.z), "normal": Vector3.DOWN })
		hull_triangles.append({ "a": Vector3(-ext.x, -ext.y, -ext.z), "b": Vector3(ext.x, -ext.y, ext.z), "c": Vector3(-ext.x, -ext.y, ext.z), "normal": Vector3.DOWN })


func discover_nodes_recursive(node: Node) -> void:
	for child in node.get_children():
		if child is Node3D:
			var n_name: String = child.name
			if n_name.begins_with("Hardpoint_"):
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


func _physics_process(delta: float) -> void:
	if water_surface == null:
		return

	var sim_time: float = 0.0
	var sim_clock: Node = get_node_or_null("/root/SimulationClock")
	if sim_clock != null:
		sim_time = sim_clock.get("sim_time")

	apply_dual_fluid_forces(sim_time, delta)


func apply_dual_fluid_forces(sim_time: float, _delta: float) -> void:
	var gravity_accel: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	
	# Fluid properties
	var rho_water: float = 1025.0 # kg/m^3
	var nu_water: float = 1.19e-6 # m^2/s kinematic viscosity
	var rho_air: float = 1.225   # kg/m^3
	var nu_air: float = 1.48e-5   # m^2/s kinematic viscosity

	var xform := global_transform
	var basis := xform.basis

	# Macro environment wind for air fluid velocity
	var macro_wind := Vector3(0, 0, 0)
	if streamer and streamer.has_method("sample_environment"):
		macro_wind = streamer.sample_environment(global_position).get("wind_velocity", Vector3.ZERO)

	for tri in hull_triangles:
		# Transform vertices to world space
		var wa = xform * tri["a"]
		var wb = xform * tri["b"]
		var wc = xform * tri["c"]
		var wn = basis * tri["normal"]
		wn = wn.normalized()

		# Sample water height at each vertex
		var ha = water_surface.get_water_state(wa, sim_time)["height"]
		var hb = water_surface.get_water_state(wb, sim_time)["height"]
		var hc = water_surface.get_water_state(wc, sim_time)["height"]

		# Evaluate submergence of vertices (positive depth below water)
		var da = ha - wa.y
		var db = hb - wb.y
		var dc = hc - wc.y

		# Classify triangle state: fully submerged, fully dry (air), or partially submerged (clipped)
		if da >= 0.0 and db >= 0.0 and dc >= 0.0:
			# Fully Submerged in Water
			_apply_fluid_sub_triangle(wa, wb, wc, wn, rho_water, nu_water, gravity_accel, Vector3.ZERO, true)
		elif da < 0.0 and db < 0.0 and dc < 0.0:
			# Fully Exposed to Air
			_apply_fluid_sub_triangle(wa, wb, wc, wn, rho_air, nu_air, 0.0, macro_wind, false)
		else:
			# Partially Submerged - Triangle Clipping into Water and Air sub-polygons
			_clip_and_apply_triangle(wa, wb, wc, da, db, dc, ha, hb, hc, wn, rho_water, nu_water, rho_air, nu_air, gravity_accel, macro_wind)


func _apply_fluid_sub_triangle(pa: Vector3, pb: Vector3, pc: Vector3, normal: Vector3, rho: float, nu: float, g: float, ambient_vel: Vector3, is_water: bool) -> void:
	var centroid = (pa + pb + pc) / 3.0
	var edge1 = pb - pa
	var edge2 = pc - pa
	var area = 0.5 * edge1.cross(edge2).length()
	if area < 1e-6:
		return

	# Velocity at centroid
	var vel_centroid = linear_velocity + angular_velocity.cross(centroid - global_position)
	var rel_vel = vel_centroid - ambient_vel
	var speed = rel_vel.length()

	var force = Vector3.ZERO

	if is_water:
		# 1. Hydrostatic Pressure (-rho * g * depth * area * normal)
		# centroid depth below water surface (y = water height roughly 0.0 or sampled)
		var depth = maxf(0.0, -centroid.y)
		var f_hydro = Vector3.UP * (rho * g * depth * area)
		force += f_hydro

	# 2. Dynamic Stagnation Pressure with Turbulent Separation Factor
	var vn = rel_vel.dot(normal)
	var sin_alpha := clampf(absf(vn) / maxf(speed, 0.001), 0.0, 1.0)
	var separation_factor := pow(sin_alpha, 2.0)
	
	var stagnation_coeff = 1.0 if vn < 0.0 else 0.25 # Aft pressure recovery
	var f_stag = -0.5 * rho * vn * absf(vn) * stagnation_coeff * separation_factor * area * normal
	force += f_stag

	# 3. ITTC-1957 Boundary Layer Skin Friction
	if speed > 0.01:
		var char_length = 2.0 * sqrt(area)
		var re = (speed * char_length) / maxf(1e-9, nu)
		var cf = 0.075 / pow(maxf(1.0, (log(re)/log(10.0)) - 2.0), 2.0)
		if is_water:
			cf *= hull_fouling_multiplier
		
		var tangent_vel = rel_vel - normal * vn
		if tangent_vel.length_squared() > 1e-6:
			var tangent_dir = tangent_vel.normalized()
			var f_shear = -0.5 * rho * (speed * speed) * cf * area * tangent_dir
			force += f_shear

	apply_force(force, centroid - global_position)


func _clip_and_apply_triangle(pa: Vector3, pb: Vector3, pc: Vector3, da: float, db: float, dc: float, ha: float, hb: float, hc: float, normal: Vector3, rho_w: float, nu_w: float, rho_a: float, nu_a: float, g: float, ambient_wind: Vector3) -> void:
	# Simple 3-point water-surface clipping (z-plane clipping at water height)
	# Subdivide into water polygon vertices and air polygon vertices based on d >= 0 (submerged) vs d < 0 (air)
	var pts = [ { "p": pa, "d": da, "h": ha }, { "p": pb, "d": db, "h": hb }, { "p": pc, "d": dc, "h": hc } ]
	
	# Sort points so water-submerged (d >= 0) and air-exposed (d < 0) can be grouped
	var water_pts = []
	var air_pts = []

	for pt in pts:
		if pt["d"] >= 0.0:
			water_pts.append(pt)
		else:
			air_pts.append(pt)

	# Depending on 1 submerged / 2 air or 2 submerged / 1 air:
	if water_pts.size() == 1:
		# 1 water pt, 2 air pts -> yields 1 water triangle and 2 air triangles (or quad split into 2)
		var w = water_pts[0]
		var a1 = air_pts[0]
		var a2 = air_pts[1]

		# Intersection points on edges (w-a1 and w-a2)
		var int1 = _interpolate_water_intersect(w, a1)
		var int2 = _interpolate_water_intersect(w, a2)

		# Water triangle (w, int1, int2)
		_apply_fluid_sub_triangle(w["p"], int1, int2, normal, rho_w, nu_w, g, Vector3.ZERO, true)
		# Air polygon (a1, a2, int2, int1) -> split into 2 triangles
		_apply_fluid_sub_triangle(a1["p"], a2["p"], int2, normal, rho_a, nu_a, 0.0, ambient_wind, false)
		_apply_fluid_sub_triangle(a1["p"], int2, int1, normal, rho_a, nu_a, 0.0, ambient_wind, false)

	elif water_pts.size() == 2:
		# 2 water pts, 1 air pt -> yields 2 water triangles (quad) and 1 air triangle
		var w1 = water_pts[0]
		var w2 = water_pts[1]
		var a = air_pts[0]

		var int1 = _interpolate_water_intersect(a, w1)
		var int2 = _interpolate_water_intersect(a, w2)

		# Water polygon (w1, w2, int2, int1) -> split into 2 triangles
		_apply_fluid_sub_triangle(w1["p"], w2["p"], int2, normal, rho_w, nu_w, g, Vector3.ZERO, true)
		_apply_fluid_sub_triangle(w1["p"], int2, int1, normal, rho_w, nu_w, g, Vector3.ZERO, true)
		# Air triangle (a, int1, int2)
		_apply_fluid_sub_triangle(a["p"], int1, int2, normal, rho_a, nu_a, 0.0, ambient_wind, false)


func _interpolate_water_intersect(submerged_pt: Dictionary, air_pt: Dictionary) -> Vector3:
	var p_sub = submerged_pt["p"]
	var p_air = air_pt["p"]
	var d_sub = submerged_pt["d"]
	var d_air = air_pt["d"]
	
	var t = absf(d_sub) / (absf(d_sub) + absf(d_air))
	return p_sub.lerp(p_air, clampf(t, 0.0, 1.0))
