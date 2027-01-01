class_name WorldStreamer
extends Node

## Manages world streaming, Floating-Origin recentering, and bathymetry sampling.
## Attached to the Main node.

@export var map_data: WorldMapData
@export var vessel_path: NodePath = ^"Ericson28Vessel"
@export var water_surface_path: NodePath = ^"WaterSurface"
@export var recenter_threshold: float = 2000.0
@export var chunk_size: float = 1000.0

## Streaming-boundary horizon haze parameters (separate from future local weather fog)
@export_group("Streaming Horizon Haze")
@export var boundary_haze_begin_m: float = 1600.0
@export var boundary_haze_end_m: float = 3500.0

# Chart coordinates (cumulative distance from absolute map origin)
var vessel_chart_pos: Vector2 = Vector2.ZERO
var chart_origin: Vector2 = Vector2.ZERO

var _vessel: RigidBody3D
var _water_root: Node3D
var _buoys: Node3D
var _chunks: Node3D
var _chunk_grid: Dictionary = {} # Vector2i -> Node3D (Container for Terrain + Water)

func _ready() -> void:
	_vessel = get_tree().root.find_child("Ericson28Vessel", true, false)
	_water_root = get_tree().root.find_child("WaterSurface", true, false)
	
	# Create a container for spawned buoys
	_buoys = Node3D.new()
	_buoys.name = "SpawnedBuoys"
	add_child(_buoys)
	
	# Create a container for terrain chunks
	_chunks = Node3D.new()
	_chunks.name = "TerrainChunks"
	add_child(_chunks)
	
	if map_data == null:
		# Fallback: Generate a default map if none provided
		map_data = WorldMapGenerator.generate_map(42, 64.0, 512)
	
	_spawn_initial_nav_aids()
	_update_chunks()

func _physics_process(_delta: float) -> void:
	if _vessel == null:
		return
		
	# Update chart position (absolute cumulative map coordinates)
	vessel_chart_pos = chart_origin + Vector2(_vessel.global_position.x, _vessel.global_position.z)
	
	# Check for recentering (Floating-Origin)
	if _vessel.global_position.length() > recenter_threshold:
		_recenter_world()
		# Re-sync chart pos after origin shift to ensure accuracy
		vessel_chart_pos = chart_origin + Vector2(_vessel.global_position.x, _vessel.global_position.z)
	
	# Update chunks based on absolute chart position
	_update_chunks()

func _update_chunks() -> void:
	var current_chunk_coord = Vector2i(
		floor(vessel_chart_pos.x / chunk_size),
		floor(vessel_chart_pos.y / chunk_size)
	)
	
	var active_coords = []
	for y in range(-1, 2):
		for x in range(-1, 2):
			active_coords.append(current_chunk_coord + Vector2i(x, y))
	
	# Remove old chunks
	var to_remove = []
	for coord in _chunk_grid.keys():
		if coord not in active_coords:
			to_remove.append(coord)
	
	for coord in to_remove:
		var chunk = _chunk_grid[coord]
		chunk.queue_free()
		_chunk_grid.erase(coord)
	
	# Add new chunks
	for coord in active_coords:
		if not _chunk_grid.has(coord):
			_create_chunk(coord)

func _create_chunk(coord: Vector2i) -> void:
	var chunk_container = Node3D.new()
	chunk_container.name = "Sector_%d_%d" % [coord.x, coord.y]
	_chunks.add_child(chunk_container)
	_chunk_grid[coord] = chunk_container

	var chart_base = Vector2(coord.x * chunk_size, coord.y * chunk_size)
	var chart_center = chart_base + Vector2(chunk_size, chunk_size) * 0.5
	chunk_container.global_position = Vector3(chart_center.x - chart_origin.x, 0, chart_center.y - chart_origin.y)

	# 1. Build Terrain/Seabed via SurfaceTool (Exact get_depth_at alignment)
	var terrain = MeshInstance3D.new()
	terrain.name = "Terrain"
	
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	var res = 32
	var step = chunk_size / float(res)
	
	for y in range(res + 1):
		for x in range(res + 1):
			var chart_pos_v = chart_base + Vector2(x * step, y * step)
			var height = map_data.get_height_at(chart_pos_v)
			
			var local_pos = Vector3(x * step - chunk_size * 0.5, height, y * step - chunk_size * 0.5)
			var world_pos_v = chunk_container.global_position + local_pos
			
			# Earth-Curvature Dip (drop_m = distance_sq / (2 * EarthRadius))
			# Distance from world origin (0,0,0) since boat is always near origin
			var dist_sq = Vector2(world_pos_v.x, world_pos_v.z).length_squared()
			var drop_m = dist_sq / (2.0 * 6371000.0)
			local_pos.y -= drop_m
			
			# Biome Color Bands (Mud, Sand, Meadow, Bluff, Forest/Rock)
			var color = Color(0.05, 0.1, 0.2) # Mud Seabed
			if height > -2.5:
				color = color.lerp(Color(0.85, 0.75, 0.45), clampf((height + 2.5) / 3.0, 0.0, 1.0)) # Sandy Beach
			if height > 1.2:
				color = color.lerp(Color(0.2, 0.45, 0.15), clampf((height - 1.2) / 4.0, 0.0, 1.0)) # Meadow Grass
			if height > 20.0:
				color = color.lerp(Color(0.45, 0.4, 0.35), clampf((height - 20.0) / 10.0, 0.0, 1.0)) # Limestone Bluff
			if height > 45.0:
				color = color.lerp(Color(0.1, 0.25, 0.1), clampf((height - 45.0) / 15.0, 0.0, 1.0)) # Forest Ridge
				
			st.set_color(color)
			st.add_vertex(local_pos)

	# Indexing and Normals
	for y in range(res):
		for x in range(res):
			var i = y * (res + 1) + x
			st.add_index(i); st.add_index(i + 1); st.add_index(i + res + 1)
			st.add_index(i + 1); st.add_index(i + res + 2); st.add_index(i + res + 1)
	
	st.generate_normals()
	terrain.mesh = st.commit()
	
	var terrain_mat = StandardMaterial3D.new()
	terrain_mat.vertex_color_use_as_albedo = true
	terrain_mat.roughness = 0.9
	terrain_mat.cull_mode = BaseMaterial3D.CULL_BACK
	terrain.material_override = terrain_mat
	chunk_container.add_child(terrain)

	# 2. Build Water Tile with Earth-Curvature Dip
	var water_tile = MeshInstance3D.new()
	water_tile.name = "WaterTile"
	
	var wst = SurfaceTool.new()
	wst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(res + 1):
		for x in range(res + 1):
			var lp = Vector3(x * step - chunk_size * 0.5, 0, y * step - chunk_size * 0.5)
			var wp = chunk_container.global_position + lp
			var d_sq = Vector2(wp.x, wp.z).length_squared()
			lp.y -= d_sq / (2.0 * 6371000.0)
			wst.add_vertex(lp)
	
	for y in range(res):
		for x in range(res):
			var i = y * (res + 1) + x
			wst.add_index(i); wst.add_index(i + 1); wst.add_index(i + res + 1)
			wst.add_index(i + 1); wst.add_index(i + res + 2); wst.add_index(i + res + 1)
	wst.generate_normals()
	water_tile.mesh = wst.commit()
	
	if _water_root and _water_root.has_node("MeshInstance3D"):
		var base_mesh = _water_root.get_node("MeshInstance3D") as MeshInstance3D
		water_tile.material_override = base_mesh.get_surface_override_material(0)
	
	chunk_container.add_child(water_tile)
	
	# 3. Add Deterministic Coastal Landmarks
	_add_landmarks_to_sector(chunk_container, coord, chart_base)

func regenerate_world(new_seed: int) -> void:
	print("Regenerating World with Seed: ", new_seed)
	map_data = WorldMapGenerator.generate_map(new_seed, 64.0, 512)
	
	# Clear existing world
	for child in _buoys.get_children(): child.queue_free()
	for child in _chunks.get_children(): child.queue_free()
	_chunk_grid.clear()
	
	# Reset origins
	chart_origin = Vector2.ZERO
	if _vessel:
		_vessel.global_position = Vector3(0, 1.5, 0)
		_vessel.linear_velocity = Vector3.ZERO
		_vessel.angular_velocity = Vector3.ZERO
	
	_spawn_initial_nav_aids()
	_update_chunks()
	
	# Update UI if needed
	var hud = get_tree().root.find_child("ChartMinimapHUD", true, false)
	if hud and hud.has_method("_generate_chart_texture"):
		hud._generate_chart_texture()

func _add_landmarks_to_sector(container: Node3D, coord: Vector2i, chart_base: Vector2) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(coord) # Deterministic per sector
	
	# Trees MultiMesh (Cones)
	var tree_mm = MultiMeshInstance3D.new()
	tree_mm.name = "Trees"
	var tree_mesh = CylinderMesh.new()
	tree_mesh.top_radius = 0.0
	tree_mesh.bottom_radius = 1.5
	tree_mesh.height = 6.0
	var tree_mat = StandardMaterial3D.new()
	tree_mat.albedo_color = Color(0.1, 0.3, 0.1)
	tree_mesh.material = tree_mat
	
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tree_mesh
	tree_mm.multimesh = mm
	
	# Boulder MultiMesh (Spheres)
	var boulder_mm = MultiMeshInstance3D.new()
	boulder_mm.name = "Boulders"
	var boulder_mesh = SphereMesh.new()
	boulder_mesh.radius = 1.2
	boulder_mesh.height = 2.0
	var boulder_mat = StandardMaterial3D.new()
	boulder_mat.albedo_color = Color(0.4, 0.4, 0.4)
	boulder_mesh.material = boulder_mat
	
	var b_mm = MultiMesh.new()
	b_mm.transform_format = MultiMesh.TRANSFORM_3D
	b_mm.mesh = boulder_mesh
	boulder_mm.multimesh = b_mm
	
	var tree_transforms = []
	var boulder_transforms = []
	
	# Sample grid for landmark placement
	var res = 16
	var step = chunk_size / float(res)
	for y in range(res):
		for x in range(res):
			var pos_v = chart_base + Vector2(x * step, y * step) + Vector2(rng.randf(), rng.randf()) * step
			var height = map_data.get_height_at(pos_v)
			var local_pos = Vector3(pos_v.x - (chart_base.x + chunk_size * 0.5), height, pos_v.y - (chart_base.y + chunk_size * 0.5))
			
			if height > 3.0: # Tree clusters on islands
				if rng.randf() < 0.4:
					var xf = Transform3D().translated(local_pos + Vector3(0, 3, 0))
					xf = xf.scaled(Vector3(0.5 + rng.randf(), 0.8 + rng.randf(), 0.5 + rng.randf()))
					tree_transforms.append(xf)
			elif height > -0.5 and height < 2.0: # Shoreline boulders
				if rng.randf() < 0.15:
					var xf = Transform3D().translated(local_pos)
					xf = xf.rotated(Vector3.UP, rng.randf() * PI)
					xf = xf.scaled(Vector3(0.8 + rng.randf(), 0.5 + rng.randf(), 0.8 + rng.randf()))
					boulder_transforms.append(xf)
	
	if tree_transforms.size() > 0:
		mm.instance_count = tree_transforms.size()
		for i in range(tree_transforms.size()): mm.set_instance_transform(i, tree_transforms[i])
		container.add_child(tree_mm)
	
	if boulder_transforms.size() > 0:
		b_mm.instance_count = boulder_transforms.size()
		for i in range(boulder_transforms.size()): b_mm.set_instance_transform(i, boulder_transforms[i])
		container.add_child(boulder_mm)
		
	# Lighthouse at major "entrances" (deterministic check)
	# Major entrance is roughly where we forced the initial nav aids
	if coord == Vector2i(0,0) or (abs(coord.x) + abs(coord.y)) % 7 == 0:
		if rng.randf() < 0.2:
			_spawn_lighthouse(container, rng, chart_base)

func _spawn_lighthouse(container: Node3D, rng: RandomNumberGenerator, chart_base: Vector2) -> void:
	# Find a suitable coastal spot (+2.0m to +5.0m)
	for i in range(20):
		var pos_v = chart_base + Vector2(rng.randf(), rng.randf()) * chunk_size
		var height = map_data.get_height_at(pos_v)
		if height > 1.5 and height < 8.0:
			var local_pos = Vector3(pos_v.x - (chart_base.x + chunk_size * 0.5), height, pos_v.y - (chart_base.y + chunk_size * 0.5))
			
			var lighthouse = Node3D.new()
			lighthouse.name = "Lighthouse"
			lighthouse.position = local_pos
			
			# Tower
			var tower = MeshInstance3D.new()
			var t_mesh = CylinderMesh.new()
			t_mesh.top_radius = 1.5
			t_mesh.bottom_radius = 2.5
			t_mesh.height = 15.0
			var t_mat = StandardMaterial3D.new()
			t_mat.albedo_color = Color.WHITE
			t_mesh.material = t_mat
			tower.mesh = t_mesh
			tower.position.y = 7.5
			lighthouse.add_child(tower)
			
			# Lantern Room (Red)
			var lantern = MeshInstance3D.new()
			var l_mesh = CylinderMesh.new()
			l_mesh.top_radius = 1.8
			l_mesh.bottom_radius = 1.8
			l_mesh.height = 3.0
			var l_mat = StandardMaterial3D.new()
			l_mat.albedo_color = Color.RED
			l_mesh.material = l_mat
			lantern.mesh = l_mesh
			lantern.position.y = 16.5
			lighthouse.add_child(lantern)
			
			container.add_child(lighthouse)
			break

func _recenter_world() -> void:
	var offset_3d = _vessel.global_position
	var offset_2d = Vector2(offset_3d.x, offset_3d.z)
	
	chart_origin += offset_2d
	
	# Shift all top-level Node3D children of Main
	var main_node = get_parent()
	for child in main_node.get_children():
		if child is Node3D and not child is Camera3D:
			child.global_position -= offset_3d
			
	# Also shift WorldStreamer's own Node3D containers
	_buoys.global_position -= offset_3d
	_chunks.global_position -= offset_3d
	
	print("World recentered. Chart Origin: ", chart_origin)

func get_depth_at(world_pos: Vector3) -> float:
	var c_pos = chart_origin + Vector2(world_pos.x, world_pos.z)
	return map_data.get_height_at(c_pos)

func sample_environment(world_pos: Vector3) -> Dictionary:
	var c_pos = chart_origin + Vector2(world_pos.x, world_pos.z)
	var sim_time = 0.0
	if has_node("/root/SimulationClock"):
		sim_time = get_node("/root/SimulationClock").sim_time
	return map_data.sample_macro_environment(c_pos, sim_time)

func _spawn_initial_nav_aids() -> void:
	# 1. Spawn a 90-ft E-W Red/Green channel gate 100-300 ft ahead of vessel spawn (Z- forward in vessel space is -Z, so ahead is -Z)
	# 90 ft = 27.43m apart. Red Nun on East (+X), Green Can on West (-X).
	var gate_center_2d = vessel_chart_pos + Vector2(0.0, -50.0) # ~164 ft ahead
	var half_spacing = 27.43 * 0.5
	
	_create_buoy_at_chart_pos(gate_center_2d + Vector2(half_spacing, 0.0), "red_nun")
	_create_buoy_at_chart_pos(gate_center_2d + Vector2(-half_spacing, 0.0), "green_can")

	# 2. Spawn remaining charted aids within range
	for aid in map_data.nav_aids:
		var pos_2d = aid["pos"]
		if pos_2d.distance_to(vessel_chart_pos) < 5000.0:
			_create_buoy(aid)

func _create_buoy(aid: Dictionary) -> void:
	_create_buoy_at_chart_pos(aid["pos"], aid["type"])

func _create_buoy_at_chart_pos(pos_2d: Vector2, buoy_type: String) -> void:
	var buoy = Node3D.new()
	buoy.set_script(load("res://src/scripts/world/floating_bouy.gd"))
	
	var mesh_inst = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = 0.25
	mesh.bottom_radius = 0.35
	mesh.height = 1.4
	
	var mat = StandardMaterial3D.new()
	if buoy_type == "red_nun":
		mat.albedo_color = Color.RED
	else:
		mat.albedo_color = Color.GREEN
	
	mesh.material = mat
	mesh_inst.mesh = mesh
	buoy.add_child(mesh_inst)
	_buoys.add_child(buoy)

	# Subtract Floating-Origin chart_origin correctly
	buoy.global_position = Vector3(pos_2d.x - chart_origin.x, 0, pos_2d.y - chart_origin.y)
