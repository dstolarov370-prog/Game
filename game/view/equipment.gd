class_name KEquipment
extends RefCounted

const PATH = "res://assets/models/"
const SCHEMA = {

	"park": [0, "gun", 5.13, 0.65, 0.37, 0.71, 0.13, 0.97, 0.0],
	"blued": [0, "gun", 5.46, 0.74, 0.29, 0.71, 0.09, 0.88, 0.0],
	"hardware": [0, "gun", 5.79, 0.81, 0.31, 0.73, 0.16, 1.02, 0.0],
	"polymer": [0, "rubber", 3.97, 0.025, 0.61, 0.295, 0.217, 1.0, 0.0],
	"bakelite": [0, "leather", 2.81, 0.09, 0.443, 0.497, 0.17, 1.0, 0.0],
	"brass": [0, "gun", 3.22, 0.77, 0.233, 0.576, 0.09, 1.24, 0.0],
	"mark": [0, "rubber", 3.0, 0.095, 0.42, 0.0, 0.0, 1.1, 0.0],
	"lens": [0, "gun", 1.6, 0.81, 0.103, 0.0, 0.0, 1.02, 0.0],
	"walnut": [1, "timber", 2.23, 0.045, 0.38, 0.91, 0.34, 1.07, 0.0],
	"fatigue": [2, "cloth", 2.44, 0.0, 0.79, 0.0, 0.89, 1.02, 0.94],
	"cloth": [2, "cloth", 3.1, 0.0, 0.83, 0.0, 1.0, 1.0, 0.0],
	"webbing": [2, "cloth", 4.67, 0.0, 0.725, 0.0, 1.04, 1.0, 0.0],
	"stitch": [2, "cloth", 2.12, 0.0, 0.876, 0.0, 0.54, 1.08, 0.0],
	"hide": [3, "leather", 4.6, 0.016, 0.66, 0.71, 0.852, 1.0, 0.0],
	"sole": [3, "rubber", 4.06, 0.016, 0.685, 0.45, 0.53, 0.92, 0.0],
	"skin": [4, "leather", 3.86, 0.0, 0.614, 0.0, 0.23, 1.07, 0.0],
	"wool": [2, "cloth", 5.81, 0.0, 0.875, 0.0, 1.04, 1.07, 0.0]
}
var hands = false
var alternate = false
var pattern = 0
var mats = {}
var gain = 1.0

func surface(tag):
	if tag in mats: return mats[tag]
	var a = SCHEMA.get(tag, SCHEMA.park)
	var m = ShaderMaterial.new()
	m.shader = load("res://shaders/kit.gdshader")
	var tex = ["steel", "stock", "weave", "steel", "weave"][a[0]]
	m.set_shader_parameter("finish", load("res://assets/wear/" + tex + ".webp"))
	m.set_shader_parameter("detail", load("res://assets/materials/" + a[1] + "_n.webp"))
	var keys = ["substrate", "", "repetition", "metal", "dull", "scratches", "grain", "gain", "camouflage"]
	for i in keys.size():
		if i != 1: m.set_shader_parameter(keys[i], a[i])
	m.set_shader_parameter("hands", hands)
	m.set_shader_parameter("visor", tag == "lens" and not hands)
	m.set_shader_parameter("field_grade", alternate)
	if tag == "fatigue":
		m.set_shader_parameter("pattern_offset", [Vector2.ZERO, Vector2(.46,.21), Vector2(.17,.63)][pattern])
		m.set_shader_parameter("hue", [Color.WHITE, Color("e0d9bd"), Color("adc9ac")][pattern])
	if tag == "webbing" and pattern == 2: m.set_shader_parameter("hue", Color("c9b091"))
	m.set_shader_parameter("camera_gain", gain)
	if alternate:
		if tag == "fatigue":
			m.set_shader_parameter("hue", [Color("92adb0"), Color("b1b8af"),Color("aab5cb")][pattern])
			m.set_shader_parameter("camouflage", 0.24)
		if tag in ["cloth", "webbing"]: m.set_shader_parameter("hue", Color("b2b69e"))
	if tag == "mark": m.set_shader_parameter("lum", 0.073)
	mats[tag] = m
	return m

func field_of_view(scale0):
	if absf(scale0 - gain) < 0.00024: return
	gain = scale0
	for material in mats.values(): material.set_shader_parameter("camera_gain", gain)

func bind(node, parts):
	if node is MeshInstance3D:
		for j in node.mesh.get_surface_count():
			var source = node.mesh.surface_get_material(j)
			if not source: continue
			var tag = source.resource_name.trim_prefix("k98_").get_slice(".", 0)
			node.set_surface_override_material(j, surface(tag))
		if hands:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			node.ignore_occlusion_culling = true
			node.extra_cull_margin = 1.0
			node.lod_bias = 3.8
		else:
			node.visibility_range_end = 279.0
		var key = str(node.name).get_slice("_", 1)
		parts[key] = node
	for ch in node.get_children(): bind(ch, parts)

func model(id, parent, parts = {}):
	var asset = load(PATH + id + ".glb").instantiate()
	parent.add_child(asset)
	bind(asset, parts)
	return asset
