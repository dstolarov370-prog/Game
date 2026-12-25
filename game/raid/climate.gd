class_name KClimate
extends Node3D

var light = DirectionalLight3D.new()
var env = Environment.new()
var context = WorldEnvironment.new()
var sky = Sky.new()
var sky_mat = PanoramaSkyMaterial.new()
var weather = "clear"
var land: KLand
var sundir = Vector3(-0.71, 0.61, 0.35).normalized()
var high_renderer = false

func setup(terrain, sky_type = "clear"):
	weather = sky_type
	land = terrain
	high_renderer = RenderingServer.get_current_rendering_method() == "forward_plus"
	add_child(context)
	context.environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var dusk = weather == "dusk"
	var mist = weather == "mist"
	var hdri = load("res://assets/evening.hdr") if dusk else load("res://assets/afternoon.hdr")
	sky_mat.panorama = hdri
	sky_mat.energy_multiplier = 0.53 if dusk else 1.16
	env.sky_rotation.y = deg_to_rad(100.0)
	env.background_energy_multiplier = 0.94 if dusk else 1.09
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.82, 0.87, 0.98)
	env.ambient_light_energy = 0.38 if dusk else 0.44
	env.ambient_light_sky_contribution = 0.87
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.35
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.076
	env.adjustment_saturation = 0.88
	env.fog_enabled = true
	env.fog_light_color = Color("adb5b5") if not dusk else Color("c4aea4")
	env.fog_density = 0.0023
	env.fog_sky_affect = 0.13
	env.fog_aerial_perspective = 0.26
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.19
	env.glow_bloom = 0.025
	env.glow_intensity = 0.54
	env.glow_hdr_threshold = 1.85
	env.glow_strength = 0.85
	light.name = "Солнце"
	add_child(light)
	if dusk: sundir = Vector3(-0.81, 0.165, 0.56).normalized()
	light.position = sundir * 150
	light.look_at(Vector3.ZERO)
	light.light_color = Color("ffdbab") if not dusk else Color("ffbf85")
	light.light_energy = 1.67 if not dusk else 1.44
	if mist:
		light.light_energy = 0.94
		light.light_color = Color("fdf5df")
		sky_mat.energy_multiplier = 0.79
	light.shadow_bias = 0.038
	light.shadow_normal_bias = 1.45
	light.shadow_blur = 1.45
	light.directional_shadow_blend_splits = true
	light.directional_shadow_split_1 = 0.055
	light.directional_shadow_split_2 = 0.18
	light.directional_shadow_split_3 = 0.45
	light.directional_shadow_fade_start = 0.81
	light.light_angular_distance = 0.44
	land.water.set_shader_parameter("sky_tex", hdri)
	land.water.set_shader_parameter("solar", sundir)
	land.water.set_shader_parameter("sky_gain", 0.42 if dusk else 0.48)
	land.ground.set_shader_parameter("wet", 0.34 if mist else 0.035)
	land.water.set_shader_parameter("ripple", 1.38 if mist else (0.64 if dusk else 0.92))
	land.water.set_shader_parameter("rain", 1.0 if mist else 0.0)

func configure(settings):
	env.adjustment_brightness = settings.get("gamma", 100) * 0.01
	env.adjustment_contrast = 1.076 * settings.get("contrast", 100) * 0.01
	var q = int(settings.light)
	var s = int(settings.shadow)
	var v = int(settings.view)
	var r = int(settings.reflect)
	var fx = int(settings.effects)
	light.shadow_enabled = s != 0
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if s >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance = [40, 66, 100, 156, 215][s]
	light.light_angular_distance = [0.0, 0.0, 0.0, 0.33, 0.48][s]
	if DisplayServer.get_name() != "headless":
		RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 3072, 4096, 8192][s], true)
		RenderingServer.directional_soft_shadow_filter_set_quality([0, 1, 2, 3, 4][s])
	env.fog_density = maxf(0.0056 if weather == "mist" else 0.00165, 1.23 / land.ranges[v])
	env.ssao_enabled = high_renderer and q >= 2
	env.ssao_radius = 1.15
	env.ssao_power = 1.32
	env.ssao_detail = 0.56
	env.ssao_intensity = 1.86
	env.ssil_enabled = high_renderer and q >= 3
	env.ssil_radius = 3.4
	env.ssil_intensity = 0.88
	env.ssil_sharpness = 0.83
	env.ssr_enabled = high_renderer and r >= 3
	env.ssr_max_steps = 92 if r == 4 else 58
	env.ssr_fade_in = 0.14
	env.ssr_fade_out = 1.74
	env.volumetric_fog_enabled = high_renderer and q >= 3
	env.volumetric_fog_density = 0.012 if weather == "mist" else 0.00172
	env.volumetric_fog_length = 117.0
	env.volumetric_fog_anisotropy = 0.51
	env.volumetric_fog_albedo = Color("b5bdc9")
	env.volumetric_fog_sky_affect = 0.19
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.glow_enabled = fx >= 2
