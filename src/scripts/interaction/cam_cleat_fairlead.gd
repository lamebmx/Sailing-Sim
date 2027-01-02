class_name CamCleatFairlead
extends Node3D

## Station 4: Cam Cleat + Fairlead Subroutine with standardized Vector3 drag signature.

@export var is_bitten: bool = false

var visual_root: Node3D
var cam_jaws: Node3D
var status_label: Label3D
var spring_box: MagicSpringBox

var _is_dragging: bool = false
var _user_drag_m: float = 0.4
var _drag_start_val: float = 0.4


func _ready() -> void:
	name = "CamCleatFairlead"
	visual_root = Node3D.new()
	add_child(visual_root)

	spring_box = MagicSpringBox.new()
	spring_box.position = Vector3(0, 0, -1.5)
	visual_root.add_child(spring_box)

	var base = MeshInstance3D.new()
	var box = BoxMesh.new(); box.size = Vector3(0.25, 0.1, 0.5)
	base.mesh = box; visual_root.add_child(base); base.position.y = 0.05

	cam_jaws = Node3D.new()
	cam_jaws.position = Vector3(0, 0.15, 0)
	visual_root.add_child(cam_jaws)
	
	var c_mesh = MeshInstance3D.new()
	var c_box = BoxMesh.new(); c_box.size = Vector3(0.18, 0.15, 0.18)
	c_mesh.mesh = c_box
	var cam_mat = StandardMaterial3D.new(); cam_mat.albedo_color = Color(0.8, 0.3, 0.1)
	c_mesh.material_override = cam_mat
	cam_jaws.add_child(c_mesh)

	var area = Area3D.new()
	var col = CollisionShape3D.new()
	var cshape = BoxShape3D.new(); cshape.size = Vector3(0.4, 0.4, 0.6)
	col.shape = cshape; col.position.y = 0.15
	area.add_child(col); visual_root.add_child(area)

	status_label = Label3D.new()
	status_label.text = "Released | Tension: 0 N"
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
		if local_delta.y < -0.05:
			is_bitten = false # Released via upward pull
		elif local_delta.y > 0.02 or absf(local_delta.z) > 0.05:
			is_bitten = true # Engaged within cone
			
		_user_drag_m = clampf(_drag_start_val - local_delta.z, 0.0, 5.0)
		cam_jaws.rotation.y = 0.4 if is_bitten else 0.0
		_update_physics()


func on_interact_end() -> void:
	_is_dragging = false
	status_label.visible = false


func _update_physics() -> void:
	var tension_n = spring_box.compute_tension(_user_drag_m)
	if not is_bitten:
		tension_n = 0.0
		
	var state_str = "BITTEN (Locked)" if is_bitten else "RELEASED (Free)"
	status_label.text = "Cam State: %s\nTension: %.0f N" % [state_str, tension_n]
