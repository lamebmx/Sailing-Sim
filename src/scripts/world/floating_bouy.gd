class_name FloatingBuoy
extends Node3D

@export var water_surface_path: NodePath = ^"../WaterSurface"
@export var waterline_offset: float = 0.0
@export var bob_smoothing: float = 8.0

var _water: Node
var _anchor_xz: Vector2

func _ready() -> void:
	_anchor_xz = Vector2(global_position.x, global_position.z)
	_water = get_node_or_null(water_surface_path)
	if _water == null:
		_water = get_tree().root.find_child("WaterSurface", true, false)

func _physics_process(delta: float) -> void:
	global_position.x = _anchor_xz.x
	global_position.z = _anchor_xz.y
	if _water and _water.has_method("get_water_height"):
		var target_y: float = _water.get_water_height(global_position) + waterline_offset
		global_position.y = lerpf(global_position.y, target_y, clampf(bob_smoothing * delta, 0.0, 1.0))
