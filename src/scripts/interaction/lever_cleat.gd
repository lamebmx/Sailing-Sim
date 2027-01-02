class_name LeverCleat
extends Node3D

## Station 3: Lever Cleat Subroutine with standardized Vector3 drag signature.

@export var is_locked: bool = false
@export var max_hold_n: float = 1200.0

var visual_root: Node3D
var lever_arm: Node3D
var status_label: Label3D
var spring_box: MagicSpringBox

var _is_dragging: bool = false
var _user_drag_m: float = 0.4
var _drag_start_val: float = 0.4


func _ready() -> void:
	name = "LeverCleat"
	visual_root = Node3D.new()
	add_child(visual_root)

	spring_box = MagicSpringBox.new()
	spring_box.position = Vector3(0, 0, -1.5)
	visual_root.add_child(spring_box)

	var base = MeshInstance3D.new()
	var box = BoxMesh.new(); box.size = Vector3(0.3, 0.1, 0.6)
	base.mesh = box; visual_root.add_child(base); base.position.y = 0.05

	lever_arm = Node3D.new()
	lever_arm.position = Vector3(0, 0.1, -0.2)
	visual_root.add_child(lever_arm)
	
	var arm_mesh = MeshInstance3D.new()
	var arm_box = BoxMesh.new(); arm_box.size = Vector3(0.12, 0.15, 0.4)
	arm_mesh.mesh = arm_box; arm_mesh.position.z = 0.2
	var lever_mat = StandardMaterial3D.new(); lever_mat.albedo_color = Color(0.2, 0.4, 0.8)
	arm_mesh.material_override = lever_mat
	lever_arm.add_child(arm_mesh)

	var area = Area3D.new()
	var col = CollisionShape3D.new()
	var cshape = BoxShape3D.new(); cshape.size = Vector3(0.4, 0.4, 0.7)
	col.shape = cshape; col.position.y = 0.15
	area.add_child(col); visual_root.add_child(area)

	status_label = Label3D.new()
	status_label.text = "Unlocked | Load: 0 N"
	status_label.position = Vector3(0, 1.3, 0)
	status_label.pixel_size = 0.005
	status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status_label.visible = false
	visual_root.add_child(status_label)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			is_locked = not is_locked
			lever_arm.rotation.x = -0.6 if is_locked else 0.0
			_update_physics()


func on_hover_enter() -> void:
	status_label.visible = true

func on_hover_exit() -> void:
	if not _is_dragging:
		status_label.visible = false


func on_interact_begin(_world_pos: Vector3) -> void:
	status_label.visible = true
	_is_dragging = true
	_drag_start_val = _user_drag_m


func on_interact_drag(world_delta: Vector3) -> void:
	if _is_dragging:
		var local_delta = global_transform.basis.inverse() * world_delta
		_user_drag_m = clampf(_drag_start_val - local_delta.z, 0.0, 5.0)
		_update_physics()


func on_interact_end() -> void:
	_is_dragging = false
	status_label.visible = false


func _update_physics() -> void:
	var load_n = spring_box.compute_tension(_user_drag_m)
	if not is_locked:
		load_n = 0.0
		
	var state_str = "LOCKED" if is_locked else "UNLOCKED"
	var slip_str = ""
	if is_locked and load_n > max_hold_n:
		slip_str = " (SLIPPING!)"
		
	status_label.text = "State: %s%s\nLoad: %.0f N" % [state_str, slip_str, load_n]
