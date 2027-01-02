class_name ThrottleGearQuadrant
extends Node3D

## Station 1: Throttle & Gear Quadrant Subroutine.
## Standardized on_interact_drag(world_delta: Vector3).

@export var gear_position: int = 0 # -1 = Reverse, 0 = Neutral, +1 = Forward
@export var throttle_pct: float = 0.0

var visual_root: Node3D
var gear_lever: Node3D
var throttle_lever: Node3D
var status_label: Label3D
var _dragging_lever: String = ""
var _drag_start_val: float = 0.0


func _ready() -> void:
	name = "ThrottleGearQuadrant"
	visual_root = Node3D.new()
	add_child(visual_root)

	var base_mesh = MeshInstance3D.new()
	var box = BoxMesh.new(); box.size = Vector3(0.4, 0.6, 0.8)
	base_mesh.mesh = box; visual_root.add_child(base_mesh); base_mesh.position.y = 0.3

	gear_lever = Node3D.new()
	gear_lever.position = Vector3(-0.1, 0.6, 0.0)
	visual_root.add_child(gear_lever)
	
	var g_mesh = MeshInstance3D.new()
	var g_cyl = CylinderMesh.new()
	g_cyl.top_radius = 0.03; g_cyl.bottom_radius = 0.04; g_cyl.height = 0.5
	g_mesh.mesh = g_cyl; g_mesh.position.y = 0.25
	gear_lever.add_child(g_mesh)
	
	var g_knob = MeshInstance3D.new()
	var g_sph = SphereMesh.new(); g_sph.radius = 0.07; g_sph.height = 0.14
	g_knob.mesh = g_sph; g_knob.position.y = 0.5
	var red_mat = StandardMaterial3D.new(); red_mat.albedo_color = Color.RED
	g_knob.material_override = red_mat
	gear_lever.add_child(g_knob)
	
	var g_area = Area3D.new()
	var g_col = CollisionShape3D.new()
	var g_box = BoxShape3D.new(); g_box.size = Vector3(0.2, 0.6, 0.2)
	g_col.shape = g_box; g_col.position.y = 0.3
	g_area.add_child(g_col); gear_lever.add_child(g_area)

	throttle_lever = Node3D.new()
	throttle_lever.position = Vector3(0.1, 0.6, 0.0)
	visual_root.add_child(throttle_lever)
	
	var t_mesh = MeshInstance3D.new()
	var t_cyl = CylinderMesh.new()
	t_cyl.top_radius = 0.03; t_cyl.bottom_radius = 0.04; t_cyl.height = 0.5
	t_mesh.mesh = t_cyl; t_mesh.position.y = 0.25
	throttle_lever.add_child(t_mesh)
	
	var t_knob = MeshInstance3D.new()
	var t_sph = SphereMesh.new(); t_sph.radius = 0.07; t_sph.height = 0.14
	t_knob.mesh = t_sph; t_knob.position.y = 0.5
	var ty_mat = StandardMaterial3D.new(); ty_mat.albedo_color = Color(0.9, 0.8, 0.1)
	t_knob.material_override = ty_mat
	throttle_lever.add_child(t_knob)
	
	var t_area = Area3D.new()
	var t_col = CollisionShape3D.new()
	var t_box = BoxShape3D.new(); t_box.size = Vector3(0.2, 0.6, 0.2)
	t_col.shape = t_box; t_col.position.y = 0.3
	t_area.add_child(t_col); throttle_lever.add_child(t_area)

	status_label = Label3D.new()
	status_label.text = "Gear: Neutral | Throttle: 0%"
	status_label.position = Vector3(0, 1.3, 0)
	status_label.pixel_size = 0.005
	status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status_label.visible = false
	visual_root.add_child(status_label)


func on_hover_enter() -> void:
	status_label.visible = true

func on_hover_exit() -> void:
	if _dragging_lever == "":
		status_label.visible = false


func on_interact_begin(world_pos: Vector3) -> void:
	status_label.visible = true
	var local_pos = global_transform.affine_inverse() * world_pos
	if local_pos.x < 0:
		_dragging_lever = "gear"
		_drag_start_val = float(gear_position)
	else:
		_dragging_lever = "throttle"
		_drag_start_val = throttle_pct


func on_interact_drag(world_delta: Vector3) -> void:
	var local_delta = global_transform.basis.inverse() * world_delta
	if _dragging_lever == "gear":
		if local_delta.z < -0.05:
			gear_position = 1 # Forward
		elif local_delta.z > 0.05:
			gear_position = -1 # Reverse
		else:
			gear_position = 0 # Neutral
		
		var g_rot = 0.0
		if gear_position == 1: g_rot = -0.4
		elif gear_position == -1: g_rot = 0.4
		gear_lever.rotation.x = g_rot

	elif _dragging_lever == "throttle":
		throttle_pct = clampf(_drag_start_val - local_delta.z * 100.0, 0.0, 100.0)
		throttle_lever.rotation.x = lerp(0.0, -0.8, throttle_pct / 100.0)

	_update_label()


func on_interact_end() -> void:
	_dragging_lever = ""
	status_label.visible = false


func _update_label() -> void:
	var g_str = "Neutral"
	if gear_position == 1: g_str = "Forward"
	elif gear_position == -1: g_str = "Reverse"
	status_label.text = "Gear: %s | Throttle: %.0f%%" % [g_str, throttle_pct]
