class_name MagicSpringBox
extends Node3D

## Upstream 3D Magic Spring Box with visible 3D slider rails and grab knobs
## for Spring Stiffness (10–2,000 N/m) and Travel (0.01–10.0 m).

@export var spring_rate_n_m: float = 500.0
@export var max_travel_m: float = 2.0
@export var current_extension_m: float = 0.0

var box_mesh: MeshInstance3D
var info_label: Label3D
var knob_k: MeshInstance3D
var knob_travel: MeshInstance3D

var _is_adjusting: String = "" # "k" or "travel"
var _drag_start_val: float = 0.0


func _ready() -> void:
	name = "MagicSpringBox"

	box_mesh = MeshInstance3D.new()
	var box = BoxMesh.new(); box.size = Vector3(0.6, 0.4, 0.5)
	box_mesh.mesh = box
	var mat = StandardMaterial3D.new(); mat.albedo_color = Color(0.25, 0.35, 0.45)
	box_mesh.material_override = mat
	add_child(box_mesh); box_mesh.position.y = 0.2

	# Slider Rail 1 (Stiffness k, Left side)
	var rail1 = MeshInstance3D.new()
	var rbox1 = BoxMesh.new(); rbox1.size = Vector3(0.04, 0.04, 0.4)
	rail1.mesh = rbox1; rail1.position = Vector3(-0.2, 0.45, 0.0)
	var r_mat = StandardMaterial3D.new(); r_mat.albedo_color = Color(0.1, 0.1, 0.1)
	rail1.material_override = r_mat
	add_child(rail1)

	knob_k = MeshInstance3D.new()
	var k_sph = SphereMesh.new(); k_sph.radius = 0.05; k_sph.height = 0.1
	knob_k.mesh = k_sph; knob_k.position = Vector3(-0.2, 0.45, lerpf(-0.2, 0.2, inverse_lerp(10.0, 2000.0, spring_rate_n_m)))
	var knob_mat1 = StandardMaterial3D.new(); knob_mat1.albedo_color = Color(0.9, 0.3, 0.1) # Orange knob
	knob_k.material_override = knob_mat1
	add_child(knob_k)

	# Slider Rail 2 (Travel, Right side)
	var rail2 = MeshInstance3D.new()
	var rbox2 = BoxMesh.new(); rbox2.size = Vector3(0.04, 0.04, 0.4)
	rail2.mesh = rbox2; rail2.position = Vector3(0.2, 0.45, 0.0)
	rail2.material_override = r_mat
	add_child(rail2)

	knob_travel = MeshInstance3D.new()
	var t_sph = SphereMesh.new(); t_sph.radius = 0.05; t_sph.height = 0.1
	knob_travel.mesh = t_sph; knob_travel.position = Vector3(0.2, 0.45, lerpf(-0.2, 0.2, inverse_lerp(0.01, 10.0, max_travel_m)))
	var knob_mat2 = StandardMaterial3D.new(); knob_mat2.albedo_color = Color(0.1, 0.8, 0.4) # Green knob
	knob_travel.material_override = knob_mat2
	add_child(knob_travel)

	# Collision Area for box and knobs
	var area = Area3D.new()
	var col = CollisionShape3D.new()
	var cshape = BoxShape3D.new(); cshape.size = Vector3(0.7, 0.5, 0.6)
	col.shape = cshape; col.position.y = 0.25
	area.add_child(col); add_child(area)

	info_label = Label3D.new()
	info_label.text = "Spring Box\nk: %.0f N/m\nTravel: %.2f m" % [spring_rate_n_m, max_travel_m]
	info_label.position = Vector3(0, 0.9, 0)
	info_label.pixel_size = 0.005
	info_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	info_label.visible = false
	add_child(info_label)


func compute_tension(user_drag_m: float) -> float:
	current_extension_m = clampf(user_drag_m, 0.0, max_travel_m)
	return current_extension_m * spring_rate_n_m


func on_hover_enter() -> void:
	info_label.visible = true

func on_hover_exit() -> void:
	if _is_adjusting == "":
		info_label.visible = false


func on_interact_begin(world_pos: Vector3) -> void:
	info_label.visible = true
	var local_pos = global_transform.affine_inverse() * world_pos
	if local_pos.x < 0:
		_is_adjusting = "k"
		_drag_start_val = spring_rate_n_m
	else:
		_is_adjusting = "travel"
		_drag_start_val = max_travel_m


func on_interact_drag(world_delta: Vector3) -> void:
	# Project world delta onto local Z axis (along the slider rail depth)
	var local_delta = global_transform.basis.inverse() * world_delta
	var delta_scalar = local_delta.z # Z axis is forward/backward along top rails
	if _is_adjusting == "k":
		spring_rate_n_m = clampf(_drag_start_val + delta_scalar * 1000.0, 10.0, 2000.0)
		var t_norm = inverse_lerp(10.0, 2000.0, spring_rate_n_m)
		knob_k.position.z = lerpf(-0.2, 0.2, t_norm)
	elif _is_adjusting == "travel":
		max_travel_m = clampf(_drag_start_val + delta_scalar * 5.0, 0.01, 10.0)
		var t_norm = inverse_lerp(0.01, 10.0, max_travel_m)
		knob_travel.position.z = lerpf(-0.2, 0.2, t_norm)
		info_label.text = "Spring Box\nk: %.0f N/m\nTravel: %.2f m" % [spring_rate_n_m, max_travel_m]


func on_interact_end() -> void:
	_is_adjusting = ""
	info_label.visible = false
