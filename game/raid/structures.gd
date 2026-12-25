class_name KStructures
extends Node3D


const ART = "res://assets/"
const SURFACES = {

	"brick": ["brick", 2.65, 0.95, 0.64, 0.0, 0.0, 1.0, 0.66, 0.0],
	"silicate": ["brick2", 2.49, 1.14, 0.78, 0.0, 0.0, 1.24, 0.76, 0.0],
	"bluebrick": ["cream", 2.8, 0.88, 0.46, 0.0, 0.0, 0.95, 0.78, 0.0],
	"walls": ["walls", 2.6, 1.12, 0.68, 0.0, 0.04, 0.89, 0.45, 0.0],
	"spent": ["facade", 3.3, 0.97, 0.68, 0.0, 0.04, 1.0, 1.0, 0.0],
	"yellow": ["stucco", 2.58, 1.29, 0.64, 0.0, 0.04, 1.0, 0.5, 0.0],
	"blue": ["plaster", 3.62, 0.93, 0.58, 0.0, 0.15, 0.86, 0.48, 0.0],
	"paper": ["paper", 2.31, 0.8, 0.38, 0.0, 0.08, 0.54, 0.34, 0.0],
	"slab": ["slab", 5.4, 1.24, 0.61, 0.0, 0.08, 0.98, 0.54, 0.0],
	"cement": ["cement", 3.44, 1.0, 0.71, 0.0, 0.14, 1.02, 0.62, 0.0],
	"tile": ["tile2", 2.14, 1.11, 0.51, 0.0, -0.13, 0.61, 0.38, 0.0],
	"vinyl": ["tile", 1.79, 1.27, 0.71, 0.0, -0.13, 0.72, 0.5, 0.0],
	"boards": ["boards", 1.62, 1.18, 0.85, 0.0, 0.12, 0.91, 0.69, 0.0],
	"wood": ["timber", 2.35, 1.15, 0.88, 0.0, 0.12, 1.15, 0.88, 0.0],
	"plank": ["grain", 1.67, 1.5, 0.89, 0.0, 0.08, 0.92, 0.55, 0.0],
	"floor": ["floor", 2.61, 0.72, 0.63, 0.0, -0.1, 0.84, 0.5, 0.0],
	"door": ["door", 2.75, 1.07, 0.87, 0.0, 0.04, 1.0, 0.41, 0.0],
	"fence": ["fence", 3.1, 1.07, 0.86, 0.0, 0.09, 1.0, 0.78, 0.0],
	"roof": ["roof", 2.25, 1.0, 0.71, 0.35, 0.04, 1.0, 0.71, 0.0],
	"zinc": ["rustroof", 2.05, 1.76, 0.52, 0.42, 0.08, 0.92, 0.46, 0.0],
	"rust": ["steel", 1.46, 0.73, 0.66, 0.43, 0.07, 1.0, 0.69, 0.0],
	"metal": ["gun", 1.05, 1.26, 0.45, 0.63, -0.08, 0.63, 0.39, 0.13],
	"enamel": ["paint", 1.31, 1.14, 0.12, 0.29, -0.07, 0.83, 0.64, 0.73],
	"paint": ["painted", 2.13, 0.88, 0.15, 0.22, 0.0, 0.74, 0.92, 0.84],
	"trim": ["walls", 1.74, 1.0, 0.14, 0.07, 0.08, 0.43, 0.26, 0.65],
	"rubber": ["rubber", 0.63, 1.3, 0.27, 0.05, 0.14, 0.46, 0.43, 0.36],
	"fabric": ["cloth", 0.75, 1.5, 0.04, 0.0, 0.23, 0.52, 0.28, 0.61],
	"hay": ["scrub", 1.42, 1.19, 0.37, 0.0, 0.21, 0.94, 0.31, 0.29],
	"glass": ["gun", 1.82, 0.2, 0.12, 0.54, -0.7, 0.025, 0.12, 0.88],
	"bulb": ["tile2", 0.5, 1.0, 0.12, 0.0, -0.46, 0.0, 0.0, 1.0],
}
const CONTAINERS = {
	"mil": ["greenbox", "Армейский ящик", "army", 1.15],
	"med": ["kit", "Аптечка снабжения", "med", 1.25],
	"tools": ["tools", "Ящик с инструментами", "tech", 1.38],
	"bag": ["@duffel", "Сумка курьера", "rare", 1.0],
	"travel": ["case", "Дорожный чемодан", "home", 1.0],
	"food": ["bins", "Пластиковая тара", "food", 1.16],
	"cache": ["ammo", "Патронный короб", "ammo", 2.0],
	"office": ["cardboard", "Архивный короб", "office", 1.14],
	"safe": ["greenbox", "Опечатанный груз", "rare", 1.04]
}
var materials = {}
var prop_meshes = {}
var sites = {}
var blockers = []
var loot = []
var doors = []
var lights = []
var static_list = []
var props = []
var rng = RandomNumberGenerator.new()
var land
var cfg
var location = ""
var zone = Transform3D.IDENTITY
var frame = Transform3D.IDENTITY
var buffers = {}
var prop_batches = {}
var collision_bodies = {}
var anchor: Node3D
var logical_only = false
var lamp_nodes = []
var total_polys = 0

class Group:
	var xyz = PackedVector3Array()
	var normal = PackedVector3Array()
	var tangent = PackedFloat32Array()
	var uv = PackedVector2Array()
	var colors = PackedColorArray()
	var idx = PackedInt32Array()
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv0: Vector2, size: Vector2, col: Color, shade = 0.0):
		var i = xyz.size()
		var right = (b - a).normalized()
		var n = (c - a).cross(right).normalized()
		var dark = col
		dark.a = maxf(0.06, col.a - shade)
		xyz.append(a); xyz.append(b); xyz.append(c); xyz.append(d)
		colors.append(col); colors.append(col); colors.append(dark); colors.append(dark)
		uv.append(uv0); uv.append(uv0 + Vector2(size.x, 0)); uv.append(uv0 + size); uv.append(uv0 + Vector2(0, size.y))
		for l in 4:
			normal.append(n)
			tangent.append(right.x); tangent.append(right.y); tangent.append(right.z); tangent.append(-1.0)
		idx.append(i); idx.append(i + 1); idx.append(i + 2)
		idx.append(i); idx.append(i + 2); idx.append(i + 3)
	func emit(array_mesh: ArrayMesh, material):
		var a = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = xyz
		a[Mesh.ARRAY_NORMAL] = normal
		a[Mesh.ARRAY_TANGENT] = tangent
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_COLOR] = colors
		a[Mesh.ARRAY_INDEX] = idx
		array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		array_mesh.surface_set_material(array_mesh.get_surface_count() - 1, material)

func init_level(l, settings, logic = false):
	land = l
	cfg = settings
	logical_only = logic
	rng.seed = 58372

func finish_material(k: String):
	if materials.has(k): return materials[k]
	var spec = SURFACES[k]
	var m = ShaderMaterial.new()
	m.shader = load("res://shaders/finish.gdshader")
	var dir = ART + "materials/"
	m.set_shader_parameter("base_tex", load(dir + spec[0] + "_d.webp"))
	m.set_shader_parameter("data_tex", load(dir + spec[0] + "_n.webp"))
	m.set_shader_parameter("stains", load(dir + "steel_d.webp"))
	m.set_shader_parameter("scale_uv", Vector2.ONE / spec[1])
	m.set_shader_parameter("bright", spec[2])
	m.set_shader_parameter("saturation", spec[3])
	m.set_shader_parameter("metalness", spec[4])
	m.set_shader_parameter("rough_bias", spec[5])
	m.set_shader_parameter("normal_scale", spec[6])
	m.set_shader_parameter("stain_amount", spec[7])
	m.set_shader_parameter("painted", spec[8])
	m.set_shader_parameter("glow", 2.54 if k == "bulb" else 0.0)
	m.set_shader_parameter("mip_bias", [2.0, 1.25, 0.5, 0.0, -0.25][int(cfg.texture)])
	materials[k] = m
	return m

func start(id: String, origin: Vector3, yaw = 0.0):
	if anchor != null: seal()
	anchor = Node3D.new()
	anchor.name = id
	location = id
	zone = Transform3D(Basis(Vector3.UP, yaw), origin)
	anchor.transform = zone
	add_child(anchor)
	frame = Transform3D.IDENTITY
	sites[id] = anchor

func site(id):
	var t = land.pads[id]
	start(id, Vector3(t.x, t.h, t.z))

func part(p = Vector3.ZERO, a = 0.0):
	frame = Transform3D(Basis(Vector3.UP, a), p)

func group(k, small) -> Group:
	var detail = 1 if small else 0
	if not buffers.has(detail): buffers[detail] = {}
	if not buffers[detail].has(k): buffers[detail][k] = Group.new()
	return buffers[detail][k]

func seal():
	for kind in buffers:
		var m = ArrayMesh.new()
		for k in buffers[kind]:
			var g: Group = buffers[kind][k]
			g.emit(m, finish_material(k))
			total_polys += int(g.idx.size() / 3.0)
		var inst = MeshInstance3D.new()
		inst.mesh = m
		inst.name = "Детали" if kind == 1 else "Каркас"
		anchor.add_child(inst)
		inst.visibility_range_end = effective_range(132.0 if kind == 1 else 730.0)
		static_list.append([inst, 132.0 if kind == 1 else 730.0])
	for k in prop_batches:
		var a = prop_batches[k]
		var mesh = prop_meshes[k]
		var mult = MultiMesh.new()
		mult.transform_format = MultiMesh.TRANSFORM_3D
		mult.mesh = mesh
		mult.instance_count = a.size()
		var max_size = 0.0
		for i in a.size():
			mult.set_instance_transform(i, a[i])
			max_size = maxf(max_size, mesh.get_aabb().size.length() * a[i].basis.get_scale().length() / 1.73)
		var obj = MultiMeshInstance3D.new()
		obj.multimesh = mult
		anchor.add_child(obj)
		var dist = clampf(max_size * 74.0, 59.0, 380.0)
		obj.visibility_range_end = effective_range(dist)
		props.append([obj, dist])
	for body in collision_bodies.values():
		anchor.add_child(body)
	anchor = null
	buffers = {}
	prop_batches = {}
	collision_bodies = {}

func effective_range(value):
	return minf(land.ranges[int(cfg.view)] + 62.0, value * [0.45, 0.62, 0.78, 1.0, 1.3][int(cfg.view)])

func configure(settings):
	cfg = settings
	for x in static_list: x[0].visibility_range_end = effective_range(x[1])
	for x in props: x[0].visibility_range_end = effective_range(x[1])
	for m in materials.values(): m.set_shader_parameter("mip_bias", [2.0, 1.25, 0.5, 0.0, -0.25][int(cfg.texture)])
	for l in lamp_nodes: l.visible = int(cfg.light) >= 1

func surface(k):
	if k in ["plank", "floor", "door", "wood", "boards", "fence"]: return "wood"
	if k in ["metal", "rust", "roof", "zinc", "enamel", "paint"]: return "metal"
	if k in ["fabric", "rubber"]: return "soft"
	return "stone"

func collider(t: Transform3D, size: Vector3, k = "cement", register = true):
	var key = surface(k)
	if not collision_bodies.has(key):
		var b = StaticBody3D.new()
		b.name = "Коллизия_" + key
		b.set_meta("surface", key)
		collision_bodies[key] = b
	var body = collision_bodies[key]
	var c = CollisionShape3D.new()
	c.transform = t.orthonormalized()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	body.add_child(c)
	var world = zone * c.transform
	if register and world.origin.y + size.y * 0.5 > zone.origin.y + 0.37 and world.origin.y - size.y * 0.5 < zone.origin.y + 1.72:
		blockers.append([world.origin, size, world.basis.get_euler().y])
	return body

func face(g: Group, p: Vector3, r: Vector3, down: Vector3, col: Color, origin: Vector2, shade = 0.0):
	var a = p - (r + down) * 0.5
	g.quad(a, a + r, a + r + down, a + down, origin, Vector2(r.length(), down.length()), col, shade)

func tint_color(color) -> Color:
	if color is Color: return color.srgb_to_linear()
	return Color(color).srgb_to_linear()

func box(p: Vector3, s: Vector3, k: String = "cement", tint = "ffffff", solid = true, rot = Vector3.ZERO, small = false):
	var t = frame * Transform3D(Basis.from_euler(rot), p)
	if solid: collider(t, s, k)
	if logical_only: return
	var g = group(k, small)
	var col = tint_color(tint)
	var x = t.basis.x * s.x
	var y = t.basis.y * s.y
	var z = t.basis.z * s.z
	var cp = t.origin
	var shade = 0.55 if s.y >= 1.3 else 0.12
	var uv = Vector2(p.x - s.x * 0.5, - p.y - s.y * 0.5)
	face(g, cp + z * 0.5, x, - y, col, uv, shade)
	face(g, cp - z * 0.5, - x, - y, col, Vector2(- uv.x - s.x, uv.y), shade)
	face(g, cp + x * 0.5, - z, - y, col, Vector2(- p.z - s.z * 0.5, uv.y), shade)
	face(g, cp - x * 0.5, z, - y, col, Vector2(p.z - s.z * 0.5, uv.y), shade)
	face(g, cp + y * 0.5, x, z, col, Vector2(uv.x, p.z - s.z * 0.5))
	face(g, cp - y * 0.5, x, - z, col * 0.93, Vector2(uv.x, - p.z - s.z * 0.5))

func panel(p: Vector3, s: Vector2, k, tint = "ffffff", rot = Vector3.ZERO, small = true):
	if logical_only: return
	var t = frame * Transform3D(Basis.from_euler(rot), p)
	face(group(k, small), t.origin, t.basis.x * s.x, - t.basis.y * s.y, tint_color(tint), Vector2(p.x, - p.y))

func trim(x, y, z, w, h, d, k = "trim", tint = "d3cbb6", rot = Vector3.ZERO):
	box(Vector3(x, y, z), Vector3(w, h, d), k, tint, false, rot, true)

func pipe(a: Vector3, b: Vector3, r: float, k = "metal", tint = "75787a", n = 8, small = true, cap = true, r2 = -1.0):
	if logical_only: return
	var aa = frame * a
	var bb = frame * b
	var length = aa.distance_to(bb)
	if length < 0.0001: return
	if r2 <= 0: r2 = r
	var up = (bb - aa) / length
	var x = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var z = up.cross(x)
	var col = tint_color(tint)
	var g = group(k, small)
	var step = TAU / n
	for i in n:
		var f = x * cos(i * step) + z * sin(i * step)
		var e = x * cos((i + 1) * step) + z * sin((i + 1) * step)
		g.quad(aa + f * r, bb + f * r2, bb + e * r2, aa + e * r, Vector2(0.0, i * step * r), Vector2(length, step * r), col)
		if cap:
			g.quad(aa, aa + f * r, aa + e * r, aa, Vector2.ZERO, Vector2(r, r), col)
			g.quad(bb, bb + e * r2, bb + f * r2, bb, Vector2.ZERO, Vector2(r2, r2), col)

func line(a: Vector3, b: Vector3, w: float, k, tint, small = true):
	var v = b - a
	var rot = Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < 0.992 else Vector3.RIGHT)
	box((a + b) * 0.5, Vector3(w, w, v.length()), k, tint, false, rot.get_euler(), small)

func saved_mesh(node):
	if node is MeshInstance3D: return node.mesh
	for c in node.get_children():
		var m = saved_mesh(c)
		if m != null: return m
	return null

func art_mesh(key):
	if not prop_meshes.has(key):
		var path = ART + "props/" + key + "/" + key + ".gltf" if not key.begins_with("@") else ART + "models/" + key.substr(1) + ".glb"
		var r = load(path).instantiate()
		prop_meshes[key] = saved_mesh(r)
		if key.begins_with("@"):
			var model = prop_meshes[key]
			for i in model.get_surface_count():
				var mat = model.surface_get_material(i)
				if mat and mat.resource_name.begins_with("k98_"):
					var tag = mat.resource_name.substr(4).get_slice(".", 0)
					model.surface_set_material(i, finish_material(tag))
		r.free()
	return prop_meshes[key]

func prop(key: String, p: Vector3, a = 0.0, scale_factor = 1.0, solid = true):
	var m = art_mesh(key)
	var sz = Vector3.ONE * scale_factor if not scale_factor is Vector3 else scale_factor
	var xf = frame * Transform3D(Basis(Vector3.UP, a), p)
	if solid:
		var rect = m.get_aabb()
		var center = rect.get_center() * sz
		var size = rect.size * sz * Vector3(0.91, 0.98, 0.89)
		collider(xf.translated_local(center), size, "wood" if key in ["crate", "table", "chair", "desk", "wardrobe", "night", "bench", "dead", "stump"] else ("cement" if key in ["roadblock", "stone"] else "metal"))
	if logical_only: return
	if not prop_batches.has(key): prop_batches[key] = []
	prop_batches[key].append(xf.scaled_local(sz))

func container(kind, p: Vector3, ang = 0.0, special = ""):
	var spec = CONTAINERS[kind]
	var m = art_mesh(spec[0])
	var transform = frame * Transform3D(Basis(Vector3.UP, ang), p)
	var node = MeshInstance3D.new()
	node.mesh = m
	node.transform = transform.scaled_local(Vector3.ONE * spec[3])
	node.visibility_range_end = 113.0
	anchor.add_child(node)
	var aabb = m.get_aabb()
	var center = transform.translated_local(aabb.get_center() * spec[3])
	var body = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = aabb.size * spec[3] * 0.96
	body.add_child(cs)
	body.transform = center
	body.set_meta("surface", "metal")
	anchor.add_child(body)
	var rec = {"type": "container", "id": location + "_" + str(loot.size()), "name": spec[1], "pool": spec[2], "node": node, "body": body, "pos": zone * center.origin, "lot": location, "special": special, "kind": kind, "searched": false}
	loot.append(rec)
	return rec

func text_sign(txt: String, p: Vector3, height: float, color = "e6e2d8", a = 0.0, lit = false, large = false):
	if logical_only: return
	var txt_mesh = TextMesh.new()
	txt_mesh.text = txt
	txt_mesh.font = load(ART + "fonts/oswald.ttf")
	txt_mesh.font_size = 96
	txt_mesh.pixel_size = height / 73.0
	txt_mesh.depth = 0.045 if large else 0.003
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.55
	mat.emission_enabled = lit
	if lit:
		mat.emission = Color(color)
		mat.emission_energy_multiplier = 0.78
	txt_mesh.material = mat
	var s = MeshInstance3D.new()
	s.mesh = txt_mesh
	s.transform = frame * Transform3D(Basis(Vector3.UP, a), p)
	s.visibility_range_end = 362.0 if large else 59.0
	if not large: s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anchor.add_child(s)

func lamp(p: Vector3, power = 2.0, radius = 5.3, color = "ffd69c", distance = 75.0):
	if logical_only: return
	var l = OmniLight3D.new()
	l.light_energy = power
	l.omni_range = radius
	l.omni_attenuation = 1.42
	l.light_color = Color(color)
	l.position = frame * p
	l.distance_fade_enabled = true
	l.distance_fade_begin = distance * 0.67
	l.distance_fade_length = distance * 0.32
	l.visible = int(cfg.light) > 0
	l.light_specular = 0.55
	anchor.add_child(l)
	lamp_nodes.append(l)
	return l
