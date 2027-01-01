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
@export var aux_max_thrust_n: float = 2600.0       # ~585 lbs bollard thrust (~11-14 HP Universal diesel)

var rudder_angle_deg: float = 0.0                  # + = trailing edge to Starboard (turns bow Right ahead)
var throttle: float = 0.0                          # -0.7 (reverse) to +1.0 (full ahead)
var _rudder_pivot: Node3D
var _keel_node: Node3D

func _ready() -> void:
	if body == null:
		body = get_parent() as RigidBody3D
	_rudder_pivot = body.find_child(rudder_pivot_name, true, false) as Node3D
	_keel_node = body.find_child("Keel_Fin", true, false) as Node3D

func _physics_process(delta: float) -> void:
	if body == null:
		return

	# 1. Wheel-Style Helm & Throttle Inputs
	# Right/D (+1) -> rudder trailing edge swings Starboard (+Y rot) -> stern pushed Port -> bow turns Right!
	# Left/A (-1)  -> rudder trailing edge swings Port (-Y rot)    -> stern pushed Starboard -> bow turns Left!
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

	var xform := body.global_transform
	var forward := -xform.basis.z

	# 2. Hull Skin-Friction + Wave-Making Drag (~150 N/(m/s)² -> ~6.2 kt hull speed at 2600 N)
	var v_surge := body.linear_velocity.dot(forward)
	if absf(v_surge) > 0.01:
		var hull_drag_n := 150.0 * v_surge * absf(v_surge)
		body.apply_central_force(-forward * hull_drag_n)

	# Auxiliary Diesel Prop Thrust along Keel Centerline
	if not is_zero_approx(throttle):
		var thrust_offset := (_keel_node.global_position if _keel_node else xform.origin) - xform.origin
		body.apply_force(forward * (throttle * aux_max_thrust_n), thrust_offset)

	# 3. Fin Keel Hydrofoil Forces (computed directly from Keel_Fin's true 3D orientation)
	var keel_basis := _keel_node.global_transform.basis if _keel_node else xform.basis
	var keel_world := _keel_node.global_position if _keel_node else (xform.origin + Vector3(0, -0.85, 0))
	var v_keel := _get_point_velocity(keel_world)
	var f_keel := _compute_foil_force(v_keel, keel_basis, keel_area_m2, 2.4, deg_to_rad(15.0))
	body.apply_force(f_keel, keel_world - xform.origin)

	# 4. Spade Rudder Hydrofoil Forces (computed directly from _rudder_pivot's rotated 3D blade!)
	if _rudder_pivot:
		var rudder_world := _rudder_pivot.global_position - _rudder_pivot.global_transform.basis.y * 0.55
		var v_rud := _get_point_velocity(rudder_world)
		# Prop-wash slipstream flows aft over the spade rudder when engine is in ahead gear
		if throttle > 0.0:
			v_rud += forward * (throttle * 2.2)
		var f_rud := _compute_foil_force(v_rud, _rudder_pivot.global_transform.basis, rudder_area_m2, 2.8, deg_to_rad(14.0))
		body.apply_force(f_rud, rudder_world - xform.origin)

	if Engine.get_physics_frames() % 30 == 0:
		var kts := body.linear_velocity.dot(forward) * 1.94384
		print("Throttle: %.0f%% | Speed: %.2f kts | Rudder: %.1f°" % [throttle * 100.0, kts, rudder_angle_deg])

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
