class_name WorldMapData
extends Resource

## Deterministic World Map Data for Sailing Sim.
## Stores bathymetry, fetch distances, and persistent navigation aids.

@export var seed_value: int = 42
@export var map_size_km: float = 64.0
@export var grid_size: int = 512
@export var height_map: PackedFloat32Array
@export var fetch_map: PackedFloat32Array
@export var nav_aids: Array[Dictionary] = [] # Array of { "pos": Vector2, "type": String }

# Macro Environment Parameters
@export var weather_seed: int = 123
@export var base_current_direction: Vector2 = Vector2(1, 0)
@export var base_current_speed: float = 0.5 # m/s

func get_height_at(chart_pos_m: Vector2) -> float:
	if height_map.is_empty():
		return -15.0 # Default depth
	
	var grid_coord = _world_to_grid(chart_pos_m)
	return _bilinear_sample(height_map, grid_coord)

func get_fetch_at(chart_pos_m: Vector2) -> float:
	if fetch_map.is_empty():
		return 10.0 # Default fetch in km
	
	var grid_coord = _world_to_grid(chart_pos_m)
	return _bilinear_sample(fetch_map, grid_coord)

func sample_macro_environment(chart_pos_m: Vector2, sim_time: float) -> Dictionary:
	# North-to-South latitude gradient (cooler/windier north)
	# Map center is (0,0), spans from -map_size_km/2 to +map_size_km/2
	var lat_factor: float = clampf(chart_pos_m.y / (map_size_km * 500.0), -1.0, 1.0)
	
	# Moving pressure/wind fronts using noise
	var noise = FastNoiseLite.new()
	noise.seed = weather_seed
	noise.frequency = 0.0001
	
	# Fronts move East-to-West
	var front_offset = sim_time * 5.0 # 5 m/s front speed
	var wind_noise = noise.get_noise_2d(chart_pos_m.x + front_offset, chart_pos_m.y)
	
	# Base wind: 10 knots + noise + lat gradient
	var wind_speed: float = 5.14 + (wind_noise * 3.0) - (lat_factor * 2.0)
	var wind_dir: Vector2 = Vector2.UP.rotated(wind_noise * PI * 0.2)
	
	# Regional base current
	var current: Vector2 = base_current_direction * base_current_speed
	
	return {
		"wind_velocity": Vector3(wind_dir.x, 0, wind_dir.y) * wind_speed,
		"current_velocity": Vector3(current.x, 0, current.y),
		"fetch_km": get_fetch_at(chart_pos_m)
	}

func _world_to_grid(pos: Vector2) -> Vector2:
	var half_size = map_size_km * 500.0
	var nx = (pos.x + half_size) / (map_size_km * 1000.0)
	var ny = (pos.y + half_size) / (map_size_km * 1000.0)
	return Vector2(nx * (grid_size - 1), ny * (grid_size - 1))

func _bilinear_sample(map: PackedFloat32Array, coord: Vector2) -> float:
	var x = clampf(coord.x, 0, grid_size - 1)
	var y = clampf(coord.y, 0, grid_size - 1)
	
	var x0 = int(x)
	var y0 = int(y)
	var x1 = min(x0 + 1, grid_size - 1)
	var y1 = min(y0 + 1, grid_size - 1)
	
	var dx = x - x0
	var dy = y - y0
	
	var v00 = map[y0 * grid_size + x0]
	var v10 = map[y0 * grid_size + x1]
	var v01 = map[y1 * grid_size + x0]
	var v11 = map[y1 * grid_size + x1]
	
	var vx0 = lerpf(v00, v10, dx)
	var vx1 = lerpf(v01, v11, dx)
	
	return lerpf(vx0, vx1, dy)
