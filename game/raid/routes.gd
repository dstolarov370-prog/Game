class_name KRoutes
extends RefCounted


const PITCH = 0.5
const BUCKET = 32
const WIDTH = 240
var buckets = {}
var blocked = {}
var regions = {}
var level
var terrain
var cache_hits = 0
var builds = 0

func prepare(land, structures, grove = null):
	terrain = land
	level = structures
	for obstacle in structures.blockers:
		add_obstacle(obstacle[0], obstacle[1], obstacle[2])
	for rec in level.loot:
		if rec.body.has_meta("passable"): continue
		var p = rec.pos
		if p.y - land.height(p.x, p.z) < 1.65:
			var shape = rec.body.get_child(0).shape
			if shape.size.y > 0.275: add_obstacle(p, shape.size, rec.body.global_rotation.y)
	if grove:
		for entry in grove.trunk_nav:
			add_obstacle(Vector3(entry.x, 0, entry.z), Vector3(entry.y * 2, 1, entry.y * 2), 0.0)

func cell(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / PITCH), roundi(pos.z / PITCH))

func coord(c: Vector2i) -> Vector3:
	return terrain.point(c.x * PITCH, c.y * PITCH)

func chunk(c: Vector2i) -> Vector2i:
	return Vector2i(floori(float(c.x) / BUCKET), floori(float(c.y) / BUCKET))

func add_obstacle(p: Vector3, size: Vector3, a: float):
	var cx = cos(a)
	var sx = sin(a)
	var xsize = size.x * 0.5 + 0.318
	var zsize = size.z * 0.5 + 0.318
	var hx = xsize * absf(cx) + zsize * absf(sx)
	var hz = zsize * absf(cx) + xsize * absf(sx)
	var x1 = ceili((p.x - hx) / PITCH)
	var x2 = floori((p.x + hx) / PITCH)
	var z1 = ceili((p.z - hz) / PITCH)
	var z2 = floori((p.z + hz) / PITCH)
	for ix in range(x1, x2 + 1):
		var x = ix * PITCH - p.x
		for iz in range(z1, z2 + 1):
			var z = iz * PITCH - p.z
			if absf(x * cx - z * sx) > xsize or absf(x * sx + z * cx) > zsize: continue
			var c = Vector2i(ix, iz)
			if blocked.has(c): continue
			blocked[c] = true
			var b = chunk(c)
			if not buckets.has(b): buckets[b] = []
			buckets[b].append(c)

func walkable(c):
	return not blocked.has(c) and terrain.height(c.x * PITCH, c.y * PITCH) > 1.32

func nearest(c: Vector2i, r = 9):
	if walkable(c): return c
	for i in range(1, r + 1):
		for j in range(- i, i + 1):
			for v in [Vector2i(- i, j), Vector2i(i, j), Vector2i(j, i), Vector2i(j, - i)]:
				if walkable(c + v): return c + v
	return c

func viable(x: float, z: float):
	return coord(nearest(cell(Vector3(x, 0, z)), 14))

func path(p: Vector3, to: Vector3):
	var src = nearest(cell(p), 4)
	var dst = nearest(cell(to), 7)
	if src == dst: return PackedVector3Array()
	var key = chunk(src)
	var grid: AStarGrid2D
	for k in regions:
		var a = regions[k]
		if a.region.grow(-8).has_point(src) and a.region.grow(-8).has_point(dst):
			grid = a
			cache_hits += 1
			break
	if grid == null:
		builds += 1
		var center = key * BUCKET + Vector2i(16, 16)
		var half = Vector2i(WIDTH / 2, WIDTH / 2)
		var z = Rect2i(center - half, 2 * half + Vector2i.ONE)
		grid = AStarGrid2D.new()
		grid.region = z
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		grid.update()
		for ix in range(key.x - 4, key.x + 5):
			for iz in range(key.y - 4, key.y + 5):
				for c in buckets.get(Vector2i(ix, iz), []):
					if z.has_point(c): grid.set_point_solid(c)
		var shore = Rect2i(-612, -545, 622, 500).intersection(z)
		for ix in range(shore.position.x, shore.end.x, 2):
			for iz in range(shore.position.y, shore.end.y, 2):
				if terrain.height(ix * PITCH, iz * PITCH) < 1.29:
					grid.fill_solid_region(Rect2i(ix, iz, 2, 2), true)
		if regions.size() >= 7: regions.erase(regions.keys()[0])
		regions[key] = grid
	var limits = grid.region.grow(-2)
	dst = dst.clamp(limits.position, limits.end - Vector2i.ONE)
	var ids = grid.get_id_path(src, dst, true)
	var result = PackedVector3Array()
	for i in range(1, ids.size()):
		if i + 1 < ids.size() and ids[i] - ids[i - 1] == ids[i + 1] - ids[i]: continue
		result.append(coord(ids[i]))
	return result
