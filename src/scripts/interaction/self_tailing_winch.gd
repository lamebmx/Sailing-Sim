class_name SelfTailingWinch
extends Node3D

## Station 2: Self-Tailing Winch Subroutine with standardized Vector3 drag signature.

@export var wrap_count: int = 2
@export var drum_ratio: float = 12.0

var visual_root: Node3D
var drum_mesh: MeshInstance3D
var status_label: Label3D
var spring_box: MagicSpringBox

var _is_dragging: bool = false
var _user_drag_m: float = 0.5
var _drag_start_val: float = 0.5
var _mu: float = 0.25


func _ready() -> void:
	name = "SelfTailingWinch"
	visual_root = Node3D.new()
	add_child(visual_root)

	spring_box = MagicSpringBox.new()
	spring_box.position = Vector3(0, 0, -1.5)
	visual_root.add_child(spring_box)

	drum_mesh = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.3; cyl.bottom_radius = 0.3; cyl.height = 0.8
	drum_mesh.mesh = cyl; visual_root.add_child(drum_mesh)
	drum_mesh.position.y = 0.4

	var area = Area3D.new()
	var col = CollisionShape3D.new()
	var cshape = CylinderShape3D.new()
	cshape.radius = 0.35; cshape.height = 0.8
	col.shape = cshape; col.position.y = 0.4
	area.add_child(col); visual_root.add_child(area)

	status_label = Label3D.new()
	status_label.text = "Wraps: 2 | Load: 0 N"
	status_label.position = Vector3(0, 1.3, 0)
	status_label.pixel_size = 0.005
	status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status_label.visible = false
	visual_root.add_child(status_label)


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
		if absf(local_delta.x) > 0.15:
			if local_delta.x > 0:
				wrap_count = clampi(wrap_count + 1, 1, 4)
			else:
				wrap_count = clampi(wrap_count - 1, 1, 4)
		else:
			_user_drag_m = clampf(_drag_start_val - local_delta.z, 0.0, 5.0)
			
		_update_winch_physics()


func on_interact_end() -> void:
	_is_dragging = false
	status_label.visible = false


func _update_winch_physics() -> void:
	var tail_tension = spring_box.compute_tension(_user_drag_m)
	var exponent = _mu * 2.0 * PI * float(wrap_count)
	var capstan_factor = exp(exponent)
	var total_load_n = tail_tension * capstan_factor * (drum_ratio / 10.0)
	
	status_label.text = "Wraps: %d | Load: %.0f N\nTail Tension: %.0f N" % [wrap_count, total_load_n, tail_tension]
	drum_mesh.rotation.y += 0.05
