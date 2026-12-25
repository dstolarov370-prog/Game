class_name KLand
extends Node3D

const DIR = "res://assets/terrain/"
const W = 769
const H = 577
const EXTENT = Vector2(768, 576)
const BOUNDS = Vector2(640, 448)
const SEA = 1.4
const STEP = 32
var district: Dictionary
var heights: PackedFloat32Array
var coverage: Image
var plant_info: Image
var ground = ShaderMaterial.new()
var water = ShaderMaterial.new()
var tiles: Array[MeshInstance3D] = []
var pads = {}
var ranges = [195.0, 280.0, 385.0, 560.0, 850.0]
var water_surface: MeshInstance3D
var rings = PackedVector4Array()
var ring_index = 0

func read():
	var data = FileAccess.get_file_as_bytes(DIR + "elevation.binmap")
	heights = data.to_float32_array()
	assert(heights.size() == W * H)
	district = JSON.parse_string(FileAccess.get_file_as_string(DIR + "district.json"))
	for pad in district.pads: pads[pad.id] = pad
	coverage = load(DIR + "coverage.png").get_image()
	plant_info = load(DIR + "flora.png").get_image()

func height(x: float, z: float) -> float:
	var fx = clampf(x * 0.5 + 384, 0.0, 767.9999)
	var fz = clampf(z * 0.5 + 288, 0.0, 575.9999)
	var u = fx - floorf(fx)
	var v = fz - floorf(fz)
	var i = int(fz) * W + int(fx)
	var a = heights[i]
	var b = heights[i + 1]
	var c = heights[i + W]
	var d = heights[i + W + 1]
	if u + v < 1.0: return a + (b - a) * u + (c - a) * v
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)

func point(x: float, z: float, dy = 0.0) -> Vector3:
	return Vector3(x, height(x, z) + dy, z)

func weights(x: float, z: float) -> Color:
	return coverage.get_pixel(clampi(roundi(x * 2.0 + 1536), 0, 3072), clampi(roundi(z * 2.0 + 1152), 0, 2304))

func cover(x: float, z: float) -> Color:
	return plant_info.get_pixel(clampi(roundi(x * 2.0 + 1536), 0, 3072), clampi(roundi(z * 2.0 + 1152), 0, 2304))

func footstep(p: Vector3) -> String:
	if p.y - 0.06 > height(p.x, p.z): return "wood" if p.y > height(p.x, p.z) + 2 else "hard"
	if p.y < SEA + 0.04: return "water"
	var w = weights(p.x, p.z)
	if w.g > 0.4: return "hard"
	if w.r > 0.55: return "dirt"
	return "grass"

func create_materials():
	ground.shader = load("res://shaders/terrain.gdshader")
	for key in ["turf", "path", "scrub", "asphalt", "forest", "rock"]:
		for suffix in ["_d", "_n"]: ground.set_shader_parameter(key + suffix, load("res://assets/materials/" + ("concretepatch" if key == "asphalt" else key) + suffix + ".webp"))
	ground.set_shader_parameter("coverage", load(DIR + "coverage.png"))
	ground.set_shader_parameter("flora", load(DIR + "flora.png"))
	water.shader = load("res://shaders/lake.gdshader")
	water.set_shader_parameter("wave", load(DIR + "ripples.png"))
	var floor_map = Image.create_from_data(W, H, false, Image.FORMAT_RF, heights.to_byte_array())
	water.set_shader_parameter("bathymetry", ImageTexture.create_from_image(floor_map))
	rings.resize(8)
	water.set_shader_parameter("rings", rings)
	water_surface = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(364.0, 276.0)
	plane.subdivide_width = 246
	plane.subdivide_depth = 184
	water_surface.mesh = plane
	water_surface.material_override = water
	water_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_surface.position = Vector3(-156, SEA, -153)
	add_child(water_surface)

func create_collision():
	var ground_body = StaticBody3D.new()
	ground_body.name = "Почва"
	var c = CollisionShape3D.new()
	var shape = HeightMapShape3D.new()
	shape.map_width = W
	shape.map_depth = H
	var norm_heights = heights.duplicate()
	for i in norm_heights.size(): norm_heights[i] *= 0.5
	shape.map_data = norm_heights
	c.shape = shape
	c.scale = Vector3.ONE * 2.0
	ground_body.add_child(c)
	add_child(ground_body)
	var barriers = StaticBody3D.new()
	barriers.name = "Пределы района"
	for side in [-1.0, 1.0]:
		for ns in [true, false]:
			var s = CollisionShape3D.new()
			s.shape = BoxShape3D.new()
			s.shape.size = Vector3(1310.0, 200.0, 1.0) if ns else Vector3(1.0, 200.0, 930.0)
			s.position = Vector3(0.0, 40.0, side * 448.5) if ns else Vector3(side * 640.5, 40.0, 0.0)
			barriers.add_child(s)
	add_child(barriers)

func _index(stride: int) -> PackedInt32Array:
	var indices = PackedInt32Array()
	var step = STEP + 1
	for z in range(0, STEP, stride):
		for x in range(0, STEP, stride):
			var i = z * step + x
			indices.append_array(PackedInt32Array([i, i + stride, i + step * stride, i + stride, i + (step + 1) * stride, i + step * stride]))
	return indices

func create_tiles():
	var indices = _index(1)

	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var count = (STEP + 1) * (STEP + 1)
	vertices.resize(count)
	normals.resize(count)
	for z in range(0, H - 1, STEP):
		for x in range(0, W - 1, STEP):
			var local = 0
			for iz in range(z, z + STEP + 1):
				for ix in range(x, x + STEP + 1):
					var i = iz * W + ix
					vertices[local] = Vector3((ix - x) * 2 - STEP, heights[i], (iz - z) * 2 - STEP)
					var dx = heights[i - int(ix > 0)] - heights[i + int(ix < W - 1)]
					var dz = heights[i - W * int(iz > 0)] - heights[i + W * int(iz < H - 1)]
					normals[local] = Vector3(dx, 4.0, dz).normalized()
					local += 1
			var arrays = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_INDEX] = indices
			var mesh = ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var mi = MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = ground
			mi.position = Vector3(x * 2 - 768 + STEP, 0, z * 2 - 576 + STEP)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			tiles.append(mi)

func configure(settings: Dictionary):
	for tile in tiles:
		tile.visibility_range_end = ranges[int(settings.view)] + 53.0
	water.set_shader_parameter("reflection", [0.39, 0.65, 0.87, 0.96, 1.0][int(settings.reflect)])
	water.set_shader_parameter("quality", int(settings.reflect))
	ground.set_shader_parameter("mip_bias", [2.0, 1.35, 0.65, 0.0, -0.35][int(settings.texture)])

func splash(pos: Vector3, strength: float):
	if rings.is_empty(): return
	rings[ring_index] = Vector4(pos.x, pos.z, 0, strength)
	ring_index = (ring_index + 1) % rings.size()

func tick_rings(dt: float):
	var dirty = false
	for i in rings.size():
		var event = rings[i]
		if event.w <= 0: continue
		event.z += dt
		if event.z > 2.35: event.w = 0.0
		rings[i] = event
		dirty = true
	if dirty: water.set_shader_parameter("rings", rings)

# Ignore the opaque lake bottom when a bullet has already struck water.
func water_hit(a: Vector3, b: Vector3):
	if a.y <= SEA or b.y > SEA: return null
	var point0 = a.lerp(b, (a.y - SEA) / (a.y - b.y))
	if height(point0.x, point0.z) >= SEA: return null
	return point0
