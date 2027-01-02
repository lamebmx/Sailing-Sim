class_name LabCameraRig
extends Camera3D

## Reusable Free-Roam Lab Camera & Interaction Rig.
## Supports view-independent 3D world-axis dragging via camera plane ray intersection.

@export var move_speed: float = 8.0
@export var mouse_sensitivity: float = 0.003
@export var zoom_speed: float = 2.0

var _is_orbiting: bool = false
var _is_interacting: bool = false
var _active_interactive_object: Node3D = null
var _hovered_object: Node3D = null
var _drag_plane: Plane
var _drag_start_world_pos: Vector3 = Vector3.ZERO
var _ray_length: float = 100.0


func _ready() -> void:
	current = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_is_orbiting = event.pressed
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_try_begin_interaction(event.position)
			else:
				_end_interaction()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			position += transform.basis.z * -zoom_speed
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			position += transform.basis.z * zoom_speed

	elif event is InputEventMouseMotion:
		if _is_orbiting:
			rotate_y(-event.relative.x * mouse_sensitivity)
			rotation.x = clampf(rotation.x - event.relative.y * mouse_sensitivity, -1.5, 1.5)
		elif _is_interacting and _active_interactive_object:
			_update_interaction(get_viewport().get_mouse_position())
		else:
			_check_hover()


func _process(delta: float) -> void:
	var dir := Vector3.ZERO
	var b := global_transform.basis
	
	if Input.is_key_pressed(KEY_W): dir -= b.z
	if Input.is_key_pressed(KEY_S): dir += b.z
	if Input.is_key_pressed(KEY_A): dir -= b.x
	if Input.is_key_pressed(KEY_D): dir += b.x
	if Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE): dir += Vector3.UP
	if Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL): dir -= Vector3.UP

	if dir != Vector3.ZERO:
		global_position += dir.normalized() * move_speed * delta


func _check_hover() -> void:
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = project_ray_origin(mouse_pos)
	var ray_end = ray_origin + project_ray_normal(mouse_pos) * _ray_length
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var result = space_state.intersect_ray(query)
	
	var new_hover = null
	if result and result.has("collider"):
		var parent = result["collider"].get_parent()
		while parent and not parent.has_method("on_interact_drag"):
			parent = parent.get_parent()
		if parent:
			new_hover = parent
			
	if new_hover != _hovered_object:
		if _hovered_object and _hovered_object.has_method("on_hover_exit"):
			_hovered_object.call("on_hover_exit")
		_hovered_object = new_hover
		if _hovered_object and _hovered_object.has_method("on_hover_enter"):
			_hovered_object.call("on_hover_enter")


func _try_begin_interaction(mouse_pos: Vector2) -> void:
	var ray_origin = project_ray_origin(mouse_pos)
	var ray_normal = project_ray_normal(mouse_pos)
	var ray_end = ray_origin + ray_normal * _ray_length
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var result = space_state.intersect_ray(query)
	
	if result and result.has("collider"):
		var collider = result["collider"]
		var parent = collider.get_parent()
		while parent and not parent.has_method("on_interact_drag"):
			parent = parent.get_parent()
			
		if parent and parent.has_method("on_interact_drag"):
			_active_interactive_object = parent
			_is_interacting = true
			_drag_start_world_pos = result["position"]
			# Create a camera-facing plane through the grabbed hit point for view-independent dragging
			_drag_plane = Plane(-global_transform.basis.z, _drag_start_world_pos)
			parent.call("on_interact_begin", _drag_start_world_pos)


func _update_interaction(mouse_pos: Vector2) -> void:
	if _active_interactive_object and _active_interactive_object.has_method("on_interact_drag"):
		var ray_origin = project_ray_origin(mouse_pos)
		var ray_normal = project_ray_normal(mouse_pos)
		var hit_pos = _drag_plane.intersects_ray(ray_origin, ray_normal)
		if hit_pos != null:
			var world_delta = hit_pos - _drag_start_world_pos
			_active_interactive_object.call("on_interact_drag", world_delta)


func _end_interaction() -> void:
	if _is_interacting and _active_interactive_object:
		if _active_interactive_object.has_method("on_interact_end"):
			_active_interactive_object.call("on_interact_end")
	_is_interacting = false
	_active_interactive_object = null
