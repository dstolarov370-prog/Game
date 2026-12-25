class_name KGrove
extends Node3D


const DIR = "res://assets/foliage/"
const SPAN = [17.4, 21.0, 15.6, 11.9, 8.9, 4.35, 6.7]
const RADII = [0.23, 0.26, 0.162, 0.195, 0.118]
const TERR = "res://assets/terrain/"
const PATCH = 16.0
const FAR_TILE = 100.0
const NEAR_TILE = 32.0
var land: KLand
var data: PackedFloat32Array
var tree_meshes = []
var silhouettes = []
var leaf_shaders = []
var bark_shaders = []
var distant_shaders = []
var sward_shaders = []
var grass_meshes = []
var grass_patches = {}
var grass_queue = []
var near_group = []
var far_group = []
var trunk_nav = []
var reach = 86.0
var grass_range = 45.0
var plant_setting = 2
var last_patch = Vector2i(-999, -999)
var wind = 1.0
var can_render = true
var grass_seed = 918000

func setup(terrain, settings, render = true):
	land = terrain
	can_render = render
	data = FileAccess.get_file_as_bytes(TERR + "trees.binmap").to_float32_array()
	if can_render:
		art()
		cover_meshes()
	scatter()
	if can_render: configure(settings)

func find_mesh(node):
	if node is MeshInstance3D: return node.mesh
	for child in node.get_children():
		var m = find_mesh(child)
		if m != null: return m
	return null

func art():
	for i in 7:
		var fir = i == 0 or i == 1 or i == 4
		var bark = "bark" if fir else "bark2"
		var branch = 2 if fir else (0 if (i == 2 or i == 6) else 1)
		var lm = ShaderMaterial.new()
		lm.shader = load("res://shaders/crown.gdshader")
		lm.set_shader_parameter("tex", load(DIR + "branch%d.png" % branch))
		lm.set_shader_parameter("fir", fir)
		lm.set_shader_parameter("strength", 0.058 if fir else 0.113)
		var bm = ShaderMaterial.new()
		bm.shader = load("res://shaders/bark.gdshader")
		bm.set_shader_parameter("color_tex", load("res://assets/materials/" + bark + "_d.webp"))
		bm.set_shader_parameter("data_tex", load("res://assets/materials/" + bark + "_n.webp"))
		bm.set_shader_parameter("birch", i == 2)
		bark_shaders.append(bm)
		leaf_shaders.append(lm)
		var instance = load(DIR + "trees/t%d.glb" % i).instantiate()
		var tree = find_mesh(instance)
		assert(tree != null and tree.get_surface_count() == 2)
		for surface in tree.get_surface_count():
			var name_id = tree.surface_get_material(surface).resource_name
			var is_leaf = name_id.begins_with("crown") or (not name_id.begins_with("wood") and surface == 1)
			tree.surface_set_material(surface, lm if is_leaf else bm)
		tree_meshes.append(tree)
		instance.free()
		var quad = QuadMesh.new()
		quad.size = Vector2(SPAN[i], SPAN[i])
		quad.center_offset = Vector3.UP * SPAN[i] * 0.47
		var far = ShaderMaterial.new()
		far.shader = lm.shader
		far.set_shader_parameter("tex", load(DIR + "trees/l%d.png" % i))
		far.set_shader_parameter("distant", true)
		far.set_shader_parameter("fir", fir)
		distant_shaders.append(far)
		quad.material = far
		silhouettes.append(quad)

func cover_meshes():
	for i in 5:
		var mat = ShaderMaterial.new()
		mat.shader = load("res://shaders/sward.gdshader")
		mat.set_shader_parameter("tex", load(DIR + "tuft%d.png" % i))
		sward_shaders.append(mat)
		var arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		var verts = PackedVector3Array()
		var uvs = PackedVector2Array()
		var normals = PackedVector3Array()
		var indices = PackedInt32Array()
		var vertical = [0.52, 0.68, 1.11, 0.41, 0.64][i]
		var w = [0.5, 0.59, 0.51, 0.38, 0.5][i]
		var n = int(3 if i != 2 else 2)
		for j in n:
			var angle = PI * j / n + float(i)
			var right = Vector3(cos(angle), 0, sin(angle)) * w
			var forward = right.normalized().cross(Vector3.UP)
			var origin = forward * (0.1 if j % 2 == 0 else - 0.12) - Vector3.UP * 0.065
			var tip = origin + Vector3.UP * vertical + forward * 0.086
			var idx = verts.size()
			verts.append_array(PackedVector3Array([origin - right, origin + right, tip + right, tip - right]))
			uvs.append_array(PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]))
			for l in 4: normals.append(forward)
			indices.append_array(PackedInt32Array([idx, idx + 2, idx + 1, idx, idx + 3, idx + 2]))
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var m = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(0, mat)
		grass_meshes.append(m)

func instance_group(parent, mesh, locations, distance_end: float, shadows: bool):
	var node = MultiMeshInstance3D.new()
	var m = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = mesh
	m.instance_count = locations.size()
	for n in locations.size():
		var e = locations[n]
		m.set_instance_transform(n, e[0])
		m.set_instance_custom_data(n, e[1])
	node.multimesh = m
	node.visibility_range_end = distance_end
	node.extra_cull_margin = 1.55
	if not shadows: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func scatter():
	var close = {}
	var far = {}
	var colliders = {}
	var shapes = {}
	for j in range(0, data.size(), 7):
		var x = data[j]
		var z = data[j + 1]
		var species = int(data[j + 2])
		var sz = data[j + 3]
		var a = data[j + 4]
		var p = land.point(x, z, -0.055 * sz)
		var section = Vector2i(floori(x / NEAR_TILE), floori(z / NEAR_TILE))
		var in_bounds = absf(x) < 645.0 and absf(z) < 453.0
		if can_render:
			var transform = Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * sz), p)
			var tint = Color(data[j + 5], data[j + 6], a / TAU, 1.0)
			var k = Vector3i(section.x, section.y, species)
			if in_bounds or (absf(x) < 755.0 and absf(z) < 570.0):
				if not close.has(k): close[k] = []
				close[k].append([transform, tint])
			var f = Vector3i(floori(x / FAR_TILE), floori(z / FAR_TILE), species)
			if not far.has(f): far[f] = []
			far[f].append([transform, tint])
		if species >= 5 or not in_bounds: continue
		var id = species * 20 + roundi(sz * 10)
		if not shapes.has(id):
			var cylinder = CylinderShape3D.new()
			cylinder.radius = RADII[species] * sz
			cylinder.height = 5.81 * sz
			shapes[id] = cylinder
		if not colliders.has(section):
			var body = StaticBody3D.new()
			body.set_meta("surface", "wood")
			colliders[section] = body
		var cs = CollisionShape3D.new()
		cs.position = p + Vector3.UP * (2.905 * sz - 0.4)
		cs.shape = shapes[id]
		colliders[section].add_child(cs)
		trunk_nav.append(Vector3(x, cs.shape.radius, z))
	for body in colliders.values(): add_child(body)
	for key in far:
		var n = instance_group(self, silhouettes[key.z], far[key], 640.0, false)
		far_group.append([n, key.z])
	for key in close:
		var n = instance_group(self, tree_meshes[key.z], close[key], 110.0, true)
		near_group.append([n, key.z])

func configure(settings):
	var quality = int(settings.plant)
	plant_setting = quality
	reach = [32.0, 47.0, 66.0, 90.0, 121.0][quality]
	grass_range = [20.0, 31.0, 44.0, 62.0, 78.0][quality]
	var limit = minf([232.0, 312.0, 435.0, 610.0, 812.0][int(settings.view)], land.ranges[int(settings.view)] + 41.0)
	for i in 7:
		var end = reach * (0.69 if i >= 5 else 1.0)
		for shader in [leaf_shaders[i], bark_shaders[i], distant_shaders[i]]: shader.set_shader_parameter("reach", end)
		leaf_shaders[i].set_shader_parameter("wind_power", wind)
	for m in sward_shaders:
		m.set_shader_parameter("reach", grass_range)
		m.set_shader_parameter("wind_power", wind)
	for entry in near_group:
		entry[0].visibility_range_end = reach * (0.69 if entry[1] >= 5 else 1.0) + 26.0
		entry[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if settings.shadow > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for entry in far_group:
		entry[0].visibility_range_end = limit + 57.0 if entry[1] < 5 else minf(limit, reach * 2.1) + 46.0
	last_patch = Vector2i(-999, -999)
	for patch in grass_patches.values(): patch.queue_free()
	grass_patches.clear()
	grass_queue.clear()

func update_patch(center: Vector3, immediate = false):
	if not can_render: return
	var base = Vector2i(floori(center.x / PATCH), floori(center.z / PATCH))
	if base != last_patch:
		last_patch = base
		var radius = ceili(grass_range / PATCH) + 1
		var limit = (grass_range / PATCH + 1.1) ** 2
		for k in grass_patches.keys():
			if base.distance_squared_to(k) > limit + 6.0:
				grass_patches[k].queue_free()
				grass_patches.erase(k)
		grass_queue.clear()
		for ix in range(- radius, radius + 1):
			for iz in range(- radius, radius + 1):
				var tile = base + Vector2i(ix, iz)
				if float(ix * ix + iz * iz) > limit or grass_patches.has(tile): continue
				grass_queue.append(tile)
		grass_queue.sort_custom(func(a, b): return base.distance_squared_to(a) > base.distance_squared_to(b))
	var load_count = grass_queue.size() if immediate else mini(grass_queue.size(), 2)
	for i in load_count:
		var tile = grass_queue.pop_back()
		grass_patches[tile] = grass(tile)

func grass(tile: Vector2i):
	var patch = Node3D.new()
	add_child(patch)
	var rng = RandomNumberGenerator.new()
	rng.seed = grass_seed + tile.x * 1013 + tile.y
	var batches = [[], [], [], [], []]
	var density = int([12, 18, 23, 28, 32][plant_setting])
	for i in density:
		for j in density:
			var x = (tile.x + (i + rng.randf()) / density) * PATCH
			var z = (tile.y + (j + rng.randf()) / density) * PATCH
			var cover = land.cover(x, z)
			var c = land.weights(x, z)
			var p = land.point(x, z)
			if p.y < land.SEA - 0.21: continue
			var bank = p.y < land.SEA + 1.36
			var density_mask = cover.b
			if bank:
				var gradient = cos(x * 0.46 + sin(z * 0.31) * 1.4) * sin(z * 0.65 + x * 0.2)
				var shore = clampf(0.85 + gradient * 0.83, 0.06, 1.0)
				density_mask = maxf(density_mask, shore * (1.0 - 0.88 * cover.a))
				if absf(p.y - land.SEA) < 0.24: density_mask = maxf(density_mask, 0.82 + 0.18 * gradient)
			if rng.randf() > 0.95 * density_mask * (1.0 - c.a * 0.5) or density_mask < 0.21: continue
			var dry = clampf(c.b + rng.randf_range(-0.2, 0.15), 0.0, 1.0)
			var choice = rng.randf()
			var k = 0
			if choice < 0.062: k = 3
			elif choice < 0.108 or (bank and choice < 0.57): k = 2
			elif choice < 0.33: k = 4
			elif rng.randf() < (dry * 0.83): k = 1
			var s = rng.randf_range(0.7, 1.27) * (0.74 + cover.g * 0.71) * sqrt(density_mask)
			if bank: s *= 1.25
			var h = s * rng.randf_range(0.6, 1.02)
			var t = Transform3D(Basis(Vector3.UP, rng.randf_range(- PI, PI)).scaled(Vector3(s, h, s)), p)
			batches[k].append([t, Color(dry, rng.randf_range(0.74, 1.19), rng.randf(), 1.0)])
	for i in 5:
		if batches[i].is_empty(): continue
		instance_group(patch, grass_meshes[i], batches[i], grass_range + 14.0, plant_setting >= 3)
	return patch
