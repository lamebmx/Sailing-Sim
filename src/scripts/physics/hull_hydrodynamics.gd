class_name HullHydrodynamics
extends Node

@export var body: RigidBody3D
@export var rudder_pivot_name: StringName = &"Pivot_Rudder_Main"

# Ericson 28+ Hydrofoil & Auxiliary Diesel Specs (pure geometry-scaled forces)
@export var water_density: float = 1025.0          # kg/m³ (saltwater; 1000.0 for Lake Erie)
@export var keel_area_m2: float = 1.05             # ~11.3 ft² swept fin keel planform area
@export var rudder_area_m2: float = 0.34           # ~3.65 ft² spade rudder planform area
@export var max_rudder_deg: float = 35.0
@export var rudder_rate_deg: float = 65.0          # helm turn rate (deg/s)
@export var aux_max_thrust_n: float = 1600.0       # ~585 lbs bollard thrust (~11-14 HP Universal diesel)
@export var streamer_path: NodePath = ^"/root/Main/WorldStreamer"

var rudder_angle_deg: float = 0.0                  # + = trailing edge to Starboard
var throttle: float = 0.0                          # -0.7 to +1.0
var sog_kts: float = 0.0
var hog_deg: float = 0.0
var stw_kts: float = 0.0
var compass_deg: float = 0.0
var keel_depth_m: float = 0.0

var _rudder_pivot: Node3D
var _keel_node: Node3D
var _streamer: Node
var _water_surface: Node
var _prev_chart_pos: Vector2 = Vector2.ZERO
var _keel_bottom_local_y: float = -1.46304

func _ready() -> void:
	if body == null:
		body = get_parent() as RigidBody3D
	_rudder_pivot = body.find_child(rudder_pivot_name, true, false) as Node3D
	_keel_node = body.find_child("Keel_Fin", true, false) as Node3D
	_streamer = get_node_or_null(streamer_path)
	_water_surface = get_tree().get_first_node_in_group("water_surface")
	if _streamer:
		_prev_chart_pos = _streamer.vessel_chart_pos

	# Find lowest local Y of keel mesh
	if _keel_node:
		var mesh_inst = _keel_node.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if mesh_inst == null:
			for child in _keel_node.find_children("*", "MeshInstance3D", true, false):
				mesh_inst = child as MeshInstance3D
				break
		if mesh_inst and mesh_inst.mesh:
			_keel_bottom_local_y = mesh_inst.mesh.get_aabb().position.y
		elif _keel_node is MeshInstance3D and (_keel_node as MeshInstance3D).mesh:
			_keel_bottom_local_y = (_keel_node as MeshInstance3D).mesh.get_aabb().position.y

func _physics_process(delta: float) -> void:
	if body == null:
		return

	# 0. Authentic Marine Sensor Logic
	var xform := body.global_transform
	var forward := -xform.basis.z
	
	# Compass Heading (Bow orientation relative to Map North)
	compass_deg = posmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)

	# GPS Ground Track (SOG & HOG from Map Position Delta)
	if _streamer:
		var current_chart_pos = _streamer.vessel_chart_pos
		var chart_delta = (current_chart_pos - _prev_chart_pos) / delta
		sog_kts = chart_delta.length() * 1.94384
		if chart_delta.length() > 0.1:
			hog_deg = posmod(rad_to_deg(atan2(chart_delta.x, -chart_delta.y)), 360.0)
		else:
			hog_deg = compass_deg
		_prev_chart_pos = current_chart_pos

	# Hull Speed Through Water (STW from Airmar-style Forefoot Transducer)
	# Sensor at (0, -0.35, -1.6) relative to vessel origin
	var sensor_world_pos = xform * Vector3(0.0, -0.35, -1.60)
	var sensor_v = _get_point_velocity(sensor_world_pos)
	var water_v = Vector3.ZERO
	if _water_surface and _water_surface.has_method("get_water_state"):
		var sim_time = 0.0
		if has_node("/root/SimulationClock"):
			sim_time = get_node("/root/SimulationClock").sim_time
		water_v = _water_surface.get_water_state(sensor_world_pos, sim_time)["current_velocity"]
	
	stw_kts = (sensor_v - water_v).dot(forward) * 1.94384

	# Environment & Grounding
	var seabed_y: float = -20.0
	if _streamer and _streamer.has_method("get_depth_at"):
		seabed_y = _streamer.get_depth_at(body.global_position)
	keel_depth_m = maxf(0.0, -seabed_y)

	# Geometry-Exact Keel Shoe Contact from _keel_node AABB lowest Y
	var keel_shoe_local := Vector3(0.0, _keel_bottom_local_y, -0.25)
	var keel_shoe_pos := (_keel_node if _keel_node else body).to_global(keel_shoe_local)
	var keel_tip_y := keel_shoe_pos.y

	if keel_tip_y < seabed_y:
		var penetration: float = clampf(seabed_y - keel_tip_y, 0.0, 0.5)
		var shoe_offset: Vector3 = keel_shoe_pos - body.global_position
		
		# Critically damped vertical normal force
		var v_shoe: Vector3 = _get_point_velocity(keel_shoe_pos)
		var spring_k := 15000.0
		var damping_c := 2.0 * sqrt(spring_k * body.mass) # Critical damping
		var f_normal_y: float = maxf(0.0, penetration * spring_k - v_shoe.y * damping_c)
		body.apply_force(Vector3.UP * f_normal_y, shoe_offset)

		# Clamped horizontal sandbar friction force
		var forward_dir := -xform.basis.z
		var v_forward := body.linear_velocity.dot(forward_dir)
		if absf(v_forward) > 0.001:
			var horiz_vel := Vector3(v_shoe.x, 0.0, v_shoe.z)
			if horiz_vel.length() > 0.01:
				var horiz_dir := horiz_vel.normalized()
				var mu_sand := 0.85
				var max_friction_n := absf(v_forward) * body.mass / delta * 0.45
				var friction_magnitude := minf(f_normal_y * mu_sand, max_friction_n)
				var f_friction := -horiz_dir * friction_magnitude
				body.apply_force(f_friction, shoe_offset)

	# 1. Wheel-Style Helm & Throttle Inputs
	var steer_in := Input.get_axis("ui_left", "ui_right")
	var target_rudder := steer_in * max_rudder_deg
	rudder_angle_deg = move_toward(rudder_angle_deg, target_rudder, rudder_rate_deg * delta)
	if _rudder_pivot:
		_rudder_pivot.rotation.y = deg_to_rad(rudder_angle_deg)
	var thr_in := Input.get_axis("ui_down", "ui_up")
	if not is_zero_approx(thr_in):
		throttle = clampf(throttle + thr_in * 1.2 * delta, -0.7, 1.0)
	if Input.is_key_pressed(KEY_SPACE):
		throttle = 0.0

# Auxiliary Diesel Prop Thrust along Keel Centerline
	if not is_zero_approx(throttle):
		var thrust_offset := (_keel_node.global_position if _keel_node else xform.origin) - xform.origin
		body.apply_force(forward * (throttle * aux_max_thrust_n), thrust_offset)

	# 3. Fin Keel Hydrofoil Forces

		var keel_basis := _keel_node.global_transform.basis if _keel_node else xform.basis
		var keel_world := _keel_node.global_position if _keel_node else (xform.origin + Vector3(0, -0.85, 0))
		var v_keel := _get_point_velocity(keel_world)
		var f_keel := _compute_foil_force(v_keel, keel_basis, keel_area_m2, 2.4, deg_to_rad(15.0))
		body.apply_force(f_keel, keel_world - xform.origin)

		# 4. Spade Rudder Hydrofoil Forces
		if _rudder_pivot:
			var rudder_world := _rudder_pivot.global_position - _rudder_pivot.global_transform.basis.y * 0.55
			var v_rud := _get_point_velocity(rudder_world)
			if throttle > 0.0:
				v_rud += forward * (throttle * 2.2)
			var f_rud := _compute_foil_force(v_rud, _rudder_pivot.global_transform.basis, rudder_area_m2, 2.8, deg_to_rad(14.0))
			body.apply_force(f_rud, rudder_world - xform.origin)

	if Engine.get_physics_frames() % 30 == 0:
		_print_telemetry()

func _print_telemetry() -> void:
	var c_pos = _streamer.vessel_chart_pos / 1000.0 if _streamer else Vector2.ZERO
	print("Pos: %.2f, %.2f km" % [c_pos.x, c_pos.y])
	print("Compass: %03d°" % int(compass_deg))
	print("HOG: %03d°" % int(hog_deg))
	print("Speed: %.2f kts" % stw_kts)
	print("SOG: %.2f kts" % sog_kts)
	print("Depth: %.1f ft" % (keel_depth_m * 3.28084))
	print("Rudder: %.1f°" % rudder_angle_deg)
	print("Throttle: %.0f%%" % (throttle * 100.0))

# Pure 3D geometry foil solver: pushes in exact physical flow direction in forward, reverse, leeway & stall!
func _compute_foil_force(point_vel: Vector3, foil_basis: Basis, area_m2: float, aspect_ratio: float, stall_rad: float) -> Vector3:
	var chord_dir := -foil_basis.z.normalized()
	var normal_dir := foil_basis.x.normalized()

	# Relative water flow vector is opposite to foil velocity through water
	var flow_vel := -point_vel
	var u_chord := flow_vel.dot(chord_dir)
	var u_normal := flow_vel.dot(normal_dir)
	var planar_speed_sq := u_chord * u_chord + u_normal * u_normal
	if planar_speed_sq < 0.0004:
		return Vector3.ZERO

	var planar_speed := sqrt(planar_speed_sq)
	var flow_dir := (chord_dir * u_chord + normal_dir * u_normal) / planar_speed

	# Perpendicular lift axis in the foil's 2D plane, oriented along the cross-flow (+u_normal) direction!
	var lift_dir := (normal_dir * absf(u_chord) - chord_dir * u_normal * signf(u_chord if not is_zero_approx(u_chord) else 1.0)) / planar_speed
	if lift_dir.dot(normal_dir) * u_normal < 0.0:
		lift_dir = -lift_dir

	# Acute angle of attack magnitude (0 to 90°), works identically ahead and astern
	var abs_aoa := atan2(absf(u_normal), absf(u_chord))

	var cl_attached := 2.0 * PI * sin(abs_aoa)
	var cl_post_stall := 1.15 * sin(2.0 * abs_aoa)
	var stall_blend := clampf((abs_aoa - stall_rad) / deg_to_rad(10.0), 0.0, 1.0)
	var cl := lerpf(cl_attached, cl_post_stall, stall_blend)

	var cd_induced := (cl * cl) / (PI * aspect_ratio)
	var cd_form := 0.016 + 1.15 * pow(sin(abs_aoa), 2.0)
	var cd := cd_form + cd_induced

	var q := 0.5 * water_density * planar_speed_sq * area_m2
	return (flow_dir * (q * cd)) + (lift_dir * (q * cl))


func _get_point_velocity(world_pos: Vector3) -> Vector3:
	return body.linear_velocity + body.angular_velocity.cross(world_pos - body.global_position)
