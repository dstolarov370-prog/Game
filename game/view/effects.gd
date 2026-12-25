extends Node3D
## All transient meshes and lights are bounded. No physics bodies per round.
const PLUMES = 44
const DEBRIS = 128
const SCARS = 48
const COLORS = {"stone": "b49e85", "wood": "aa754b", "metal": "ffb757", "soft": "605344", "dirt": "8f764b"}
var raid
var eye
var rng = RandomNumberGenerator.new()
var torch = SpotLight3D.new()
var blasts = []
var flash_life = []
var puffs = []
var bits = []
var marks = []
var puff_slot = 0
var chip_slot = 0
var scar_slot = 0
var flash_slot = 0
var quality = 0
var shower
var indoors = false
var check_roof = 0.0
var sprites = QuadMesh.new()
var cloud = ShaderMaterial.new()
var chip_mesh = BoxMesh.new()
var shell_mesh = CylinderMesh.new()
var mats = {}

func setup(scene):
	raid = scene
	eye = raid.player.eye
	rng.seed = raid.raid_seed + 9314
	torch.name = "Фонарь"
	eye.add_child(torch)
	torch.position = Vector3(.083, -.074, -.46)
	torch.rotation.y = .012
	torch.spot_range = 39
	torch.spot_angle = 24
	torch.spot_angle_attenuation = 2.45
	torch.light_energy = 14
	torch.light_color = Color("ffeac4")
	torch.light_specular = .38
	torch.light_volumetric_fog_energy = .22
	torch.visible = false
	for i in 4:
		var lamp = OmniLight3D.new()
		lamp.light_color = Color("ffad60")
		lamp.light_energy = 0
		lamp.omni_range = 4.5
		lamp.light_specular = .53
		lamp.light_volumetric_fog_energy = .22
		add_child(lamp)
		blasts.append(lamp)
		flash_life.append(0.0)
	cloud.shader = preload("res://shaders/puff.gdshader")
	sprites.material = cloud
	chip_mesh.size = Vector3.ONE
	shell_mesh.height = .039
	shell_mesh.top_radius = .005
	shell_mesh.bottom_radius = .0055
	shell_mesh.radial_segments = 8
	shell_mesh.rings = 0
	for key in ["water", "stone", "metal", "dirt", "wood", "brass", "shell"]:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(COLORS.get(key, {"water":"c2dfdf", "brass":"bf934a","shell":"9f3325"}.get(key,"cccccc")))
		if key in ["brass", "shell", "water"]:
			mat.metallic = .21 if key != "brass" else .81
			mat.roughness = .23
		if key == "metal":
			mat.emission_enabled = true
			mat.emission = Color("ff9e42")
			mat.emission_energy_multiplier = 5.6
		mats[key] = mat
	if raid.weather == "mist": make_rain()
	configure(raid.settings)

func make_rain():
	shower = MultiMeshInstance3D.new()
	var mesh = MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = QuadMesh.new()
	mesh.mesh.size = Vector2(.009,.196)
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/drizzle.gdshader")
	mesh.mesh.material = mat
	mesh.instance_count = 1250
	for i in mesh.instance_count:
		var pos = Vector3(rng.randf()*14, rng.randf()*8, rng.randf()*14)
		mesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
		mesh.set_instance_color(i, Color(rng.randf(),1,1))
	shower.multimesh = mesh
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shower.ignore_occlusion_culling = true
	shower.custom_aabb = AABB(Vector3(-10,-10,-10), Vector3.ONE*20)
	add_child(shower)

func configure(options):
	quality = int(options.effects)
	torch.shadow_enabled = options.shadow >= 2
	if shower: shower.multimesh.visible_instance_count = [0, 260, 570, 920, 1250][quality]

func light(on):
	torch.visible = on

func instance(pool, index, mesh):
	if index >= pool.size():
		var node = MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(node)
		pool.append({"node":node, "life":0.0})
	var entry = pool[index]
	entry.node.mesh = mesh
	entry.node.visible = true
	return entry

func puff(pos, velocity, size, duration, tint, kind = 0):
	var fx = instance(puffs, puff_slot, sprites)
	puff_slot = (puff_slot + 1) % PLUMES
	fx.velocity = velocity
	fx.node.position = pos
	fx.size = size
	fx.duration = duration
	fx.life = duration
	fx.node.basis = eye.global_basis.scaled(Vector3.ONE * size)
	fx.node.set_instance_shader_parameter("spin", rng.randf() * 6.28)
	fx.node.set_instance_shader_parameter("tint", tint)
	fx.node.set_instance_shader_parameter("progress", 0.0)
	fx.node.set_instance_shader_parameter("kind", kind)

func chip(pos, velocity, dims, duration, material):
	var casing = material in ["brass", "shell"]
	var fx = instance(bits, chip_slot, shell_mesh if casing else chip_mesh)
	chip_slot = (chip_slot + 1) % DEBRIS
	fx.life = duration
	fx.duration = duration
	fx.velocity = velocity
	fx.node.material_override = mats[material]
	fx.node.position = pos
	fx.rot = rng.randf_range(-18.0,18.0)
	fx.node.basis = Basis.from_euler(Vector3(rng.randf()*3.,rng.randf()*3.,0.)).scaled_local(dims)

func shot(origin, own, enemy):
	if not own and enemy.body_visual: origin = enemy.body_visual.muzzle()
	if origin.distance_squared_to(eye.global_position) > 16900: return
	var size = .118 if own else .52
	if own and raid.arms.last_key in ["toz", "sokol"]: size *= 1.36
	var alpha = .56 if own else 1.0
	if own and raid.arms.scoped: alpha = .16
	puff(origin, Vector3.ZERO, size*rng.randf_range(.85,1.31), .065, Color(1,1,1,alpha), 1)
	if quality > 0:
		var lamp = blasts[flash_slot]
		lamp.position = origin
		lamp.light_energy = 1.5 if own else 4.4
		flash_life[flash_slot] = .066
		flash_slot = (flash_slot + 1) % blasts.size()
		var lift = Vector3(.12,.26,.03) - eye.global_basis.z * (.66 if own else -.31)
		puff(origin,lift,size*1.37,.49, Color(.62,.61,.57,.27 if own else .48))
	if quality >= 2 and own:
		var casing = "shell" if raid.arms.last_key == "toz" else "brass"
		var velocity = Vector3(2.05,rng.randf_range(.84,1.46),rng.randf_range(-.46,.43))
		chip(eye.to_global(Vector3(.073,-.064,-.187)),eye.global_basis*velocity,Vector3.ONE*.59,.64,casing)

func spray(pos, power):
	if quality == 0 or pos.distance_squared_to(eye.global_position) > 6400: return
	puff(pos + Vector3.UP*.12, Vector3.UP*.61*power, .41*power, .48, Color(.81,.92,.88,.69))
	for i in quality * 5:
		var v = Vector3(rng.randf_range(-1,1),rng.randf_range(1.48,4.62),rng.randf_range(-1,1))*power
		chip(pos,v,Vector3(.008,.029,.009)*power,.19*v.y,"water")

func impact(hit):
	if hit.is_empty() or not hit.has("collider"): return
	var target = hit.collider
	var pos = hit.position
	if target == raid.player or pos.distance_squared_to(eye.global_position) > 13225: return
	var normal = hit.normal
	if normal.is_zero_approx(): return
	var mat = raid.hit_surface(hit)
	var color = Color(COLORS.get(mat,"9e9582"), .56)
	if mat != "metal":
		puff(pos + normal*.06,normal*.35 + Vector3(.18,.41,.0), .52, .76, color)
	if quality == 0 or mat == "soft": return
	if mat == "metal": puff(pos, normal*.92,.32,.079,Color(1,1,1,.95),1)
	for i in (quality + 1) * (3 if mat == "metal" else 1):
		var speed = normal*rng.randf_range(.8,2.8)+Vector3(rng.randf_range(-1.43,1.43),rng.randf_range(.07,2.45),rng.randf_range(-1.43,1.43))
		var dims = Vector3(.004,.064,.004) if mat == "metal" else Vector3(.014,.024,.012)
		chip(pos + normal*.015, speed, dims,rng.randf_range(.11,.37),mat)
	if quality < 2 or not target is StaticBody3D or mat == "dirt": return
	var mark = instance(marks, scar_slot, sprites)
	scar_slot = (scar_slot + 1) % SCARS
	var node = mark.node
	node.position = pos + normal*.006
	var up = Vector3.RIGHT if absf(normal.y) > .93 else Vector3.UP
	node.basis = Basis.looking_at(-normal,up).scaled(Vector3.ONE*rng.randf_range(.072,.136))
	node.set_instance_shader_parameter("kind", 2)
	node.set_instance_shader_parameter("spin", rng.randf()*6.28)
	node.set_instance_shader_parameter("tint", Color("675949"))
	node.visibility_range_end = 38

func tick(dt):
	if shower:
		shower.position = eye.global_position
		check_roof -= dt
		if check_roof <= 0:
			check_roof = .18
			indoors = not raid.player.ray(shower.position,shower.position+Vector3.UP*9).is_empty()
			shower.visible = not indoors
	for i in blasts.size():
		if flash_life[i] <= 0: continue
		flash_life[i] -= dt
		blasts[i].light_energy *= exp(-dt*43.) if flash_life[i] > .0 else 0.
	for fx in puffs:
		if fx.life <= 0: continue
		fx.life -= dt
		fx.node.visible = fx.life > .0
		if not fx.node.visible: continue
		var t = 1.0 - fx.life/fx.duration
		fx.node.position += fx.velocity*dt
		fx.node.basis = eye.global_basis.scaled(Vector3.ONE*fx.size*(1.+t*1.54))
		fx.node.set_instance_shader_parameter("progress",t)
	for fx in bits:
		if fx.life <= .0: continue
		fx.life -= dt
		fx.node.visible = fx.life > .0
		if not fx.node.visible: continue
		fx.velocity.y -= 9.81*dt
		fx.node.position += fx.velocity*dt
		fx.node.basis = fx.node.basis.rotated(Vector3.RIGHT,fx.rot*dt)
