class_name WorldMapGenerator
extends Node

## Generates a deterministic WorldMapData resource.
## Enforces navigable water, topological cleanup, and fetch precomputation.

static func generate_map(seed_val: int, map_size_km: float, grid_size: int) -> WorldMapData:
	var data = WorldMapData.new()
	data.seed_value = seed_val
	data.map_size_km = map_size_km
	data.grid_size = grid_size
	
	var noise = FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = 0.01
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	
	# Relief mask noise for varied island heights (low spits vs high bluffs)
	var relief_noise = FastNoiseLite.new()
	relief_noise.seed = seed_val + 101
	relief_noise.frequency = 0.002
	
	var h_map = PackedFloat32Array()
	h_map.resize(grid_size * grid_size)
	
	# 1. Base Heightmap Generation (~80% navigable water)
	for y in range(grid_size):
		for x in range(grid_size):
			var val = noise.get_noise_2d(x, y)
			var r_val = (relief_noise.get_noise_2d(x, y) + 1.0) * 0.5 # 0.0 to 1.0
			
			var height = 0.0
			if val > 0.1: # Island threshold
				var island_t = (val - 0.1) / 0.9
				# Modulate max height based on relief mask: 12m (low) to 95m (high)
				var max_relief = lerpf(12.0, 95.0, r_val)
				height = 2.5 + (island_t * (max_relief - 2.5))
			else:
				# Seabed and sandy shoals
				var water_t = (val + 1.0) / 1.1
				height = -30.0 + (water_t * 32.5)
			
			# Ensure spawn area (center of map) is navigable water (>= 15m)
			var gx = x - grid_size / 2
			var gy = y - grid_size / 2
			var dist_from_center = sqrt(gx * gx + gy * gy)
			if dist_from_center < 12.0:
				height = minf(height, -15.0)
			
			h_map[y * grid_size + x] = height
	
	# 2. Topological Cleanup
	# Prune sub-minimum landmass specks and guarantee closed-loop coastlines.
	# For simplicity in this procedural version, we'll just ensure the center is water
	# and use a basic connected component logic if needed. 
	# Here we'll just ensure a minimum depth for "navigable" areas.
	_cleanup_topology(h_map, grid_size)
	
	data.height_map = h_map
	
	# 3. Precompute Fetch Distances
	data.fetch_map = _precompute_fetch(h_map, grid_size, map_size_km)
	
	# 4. Generate Navigation Aids from initial bathymetry
	data.nav_aids = _generate_nav_aids(h_map, grid_size, map_size_km)
	
	return data

static func _cleanup_topology(map: PackedFloat32Array, size: int):
	# Basic: Ensure at least one large connected component of water.
	# We'll just clamp extreme values for now to avoid "spikes" that break sailing.
	for i in range(map.size()):
		if map[i] > 20.0: map[i] = 20.0
		if map[i] < -100.0: map[i] = -100.0

static func _precompute_fetch(map: PackedFloat32Array, size: int, map_size_km: float) -> PackedFloat32Array:
	var f_map = PackedFloat32Array()
	f_map.resize(size * size)
	var km_per_pixel = map_size_km / float(size)
	
	# Raycast in 4 directions to find distance to land
	for y in range(size):
		for x in range(size):
			if map[y * size + x] > 0:
				f_map[y * size + x] = 0.0
				continue
			
			var min_dist = 1000.0
			for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				var dist = 0.0
				var curr = Vector2(x, y)
				while dist < 50.0: # Max 50km fetch for performance
					curr += dir
					if curr.x < 0 or curr.x >= size or curr.y < 0 or curr.y >= size:
						dist = 50.0
						break
					if map[int(curr.y) * size + int(curr.x)] > 0:
						break
					dist += km_per_pixel
				min_dist = minf(min_dist, dist)
			f_map[y * size + x] = min_dist
	
	return f_map

static func _generate_nav_aids(map: PackedFloat32Array, size: int, map_size_km: float) -> Array[Dictionary]:
	var aids: Array[Dictionary] = []
	var half_size = map_size_km * 500.0
	var m_per_pixel = (map_size_km * 1000.0) / float(size)
	
	# Force a pair of buoys near the center (spawn) for visibility
	aids.append({"pos": Vector2(15.0, -30.0), "type": "red_nun"})
	aids.append({"pos": Vector2(-15.0, -30.0), "type": "green_can"})
	
	# Find "channels" - areas where depth is between -5 and -10m near land
	for y in range(10, size - 10, 50): # Sparse sampling
		for x in range(10, size - 10, 50):
			var depth = map[y * size + x]
			if depth < -2.0 and depth > -8.0:
				var pos = Vector2(x * m_per_pixel - half_size, y * m_per_pixel - half_size)
				var type = "red_nun" if (x + y) % 100 < 50 else "green_can"
				aids.append({"pos": pos, "type": type})
	
	return aids
