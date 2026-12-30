extends Camera3D

## Dual-mode Orbit / CAD Photo Camera for Sailing Sim.
## Toggle mode with 'P'.
## Orbit mode (default): Right-Mouse drag orbits target, Scroll Wheel zooms distance.
## Photo mode ('P' ON - CAD Inspection):
##   - Left-Mouse drag: Pan (up/down/left/right in camera view plane)
##   - Right-Mouse drag: Rotate look (yaw/pitch)
##   - Scroll Wheel: Dolly zoom forward/backward along look vector
##   - WASD + Q/E: Translate forward/back, left/right, down/up

@export var target_path: NodePath = "../Ericson28Vessel"
@export var photo_mode: bool = false

# Orbit settings
@export var orbit_distance: float = 14.0
@export var orbit_sensitivity: float = 0.005
@export var zoom_sensitivity: float = 1.2
@export var min_distance: float = 4.0
@export var max_distance: float = 60.0

# CAD Photo settings
@export var fly_speed: float = 10.0
@export var pan_sensitivity: float = 0.015
@export var dolly_step: float = 1.5
@export var look_sensitivity: float = 0.003

var target: Node3D = null
var yaw: float = 0.0
var pitch: float = -0.25
var is_right_mouse_pressed: bool = false
var is_left_mouse_pressed: bool = false


func _ready() -> void:
	if not target_path.is_empty():
		target = get_node_or_null(target_path)

	if not photo_mode:
		update_orbit_position()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_photo_cam"):
		photo_mode = !photo_mode
		is_left_mouse_pressed = false
		is_right_mouse_pressed = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if photo_mode:
			yaw = rotation.y
			pitch = rotation.x
		elif target:
			var rel: Vector3 = global_position - target.global_position
			orbit_distance = clampf(rel.length(), min_distance, max_distance)
			yaw = atan2(rel.x, rel.z)
			pitch = asin(clampf(rel.y / maxf(0.1, orbit_distance), -0.95, 0.95))

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			is_right_mouse_pressed = event.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if is_right_mouse_pressed else Input.MOUSE_MODE_VISIBLE
		elif event.button_index == MOUSE_BUTTON_LEFT and photo_mode:
			is_left_mouse_pressed = event.pressed

		if event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				if photo_mode:
					global_position += -global_transform.basis.z * dolly_step
				else:
					orbit_distance = clampf(orbit_distance - zoom_sensitivity, min_distance, max_distance)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				if photo_mode:
					global_position -= -global_transform.basis.z * dolly_step
				else:
					orbit_distance = clampf(orbit_distance + zoom_sensitivity, min_distance, max_distance)

	if event is InputEventMouseMotion:
		if is_right_mouse_pressed:
			if photo_mode:
				yaw -= event.relative.x * look_sensitivity
				pitch = clampf(pitch - event.relative.y * look_sensitivity, -PI * 0.48, PI * 0.48)
				rotation = Vector3(pitch, yaw, 0.0)
			else:
				yaw -= event.relative.x * orbit_sensitivity
				pitch = clampf(pitch - event.relative.y * orbit_sensitivity, -PI * 0.45, PI * 0.45)
		elif is_left_mouse_pressed and photo_mode:
			var pan_right: Vector3 = -global_transform.basis.x * event.relative.x * pan_sensitivity
			var pan_up: Vector3 = global_transform.basis.y * event.relative.y * pan_sensitivity
			global_position += pan_right + pan_up


func _process(delta: float) -> void:
	if photo_mode:
		handle_fly_mode(delta)
	else:
		update_orbit_position()


func handle_fly_mode(delta: float) -> void:
	var forward_input: float = 0.0
	var right_input: float = 0.0
	var up_input: float = 0.0

	if Input.is_action_pressed("move_forward"): forward_input += 1.0
	if Input.is_action_pressed("move_backward"): forward_input -= 1.0
	if Input.is_action_pressed("move_right"): right_input += 1.0
	if Input.is_action_pressed("move_left"): right_input -= 1.0
	if Input.is_key_pressed(KEY_E): up_input += 1.0
	if Input.is_key_pressed(KEY_Q): up_input -= 1.0

	var move_dir: Vector3 = (
		-global_transform.basis.z * forward_input
		+ global_transform.basis.x * right_input
		+ Vector3.UP * up_input
	)
	if move_dir.length_squared() > 0.001:
		global_position += move_dir.normalized() * fly_speed * delta


func update_orbit_position() -> void:
	if not target:
		return

	var offset := Vector3(
		sin(yaw) * cos(pitch),
		sin(pitch),
		cos(yaw) * cos(pitch)
	) * orbit_distance

	global_position = target.global_position + offset
	look_at(target.global_position)
