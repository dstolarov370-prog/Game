extends SubViewport
## Lit model of the equipped outfit. Render to a transparent texture only when
## the base is visible. Other screens (including raids) incur no drawing cost.
var fighter
var angle = .53
var goal = .53
var age = 0.0
var until_draw = 0.0
var low = false
var camera = Camera3D.new()
var key_light
var framing = 0.0
var zoom = 0.0

func setup(cfg):
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	gui_disable_input = true
	add_child(camera)
	camera.fov = 29
	camera.environment = Environment.new()
	var env = camera.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0,0,0,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e7edf3")
	env.ambient_light_energy = .49
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_radius = .146
	env.ssao_intensity = 2.1
	key_light = lamp(Vector3(-2,3,-2),"ffdda9", 2.25)
	lamp(Vector3(1,1,1),"c4e0fe", 2.74)
	lamp(Vector3(1,.5,-1),"bedfff", .36)
	fighter = preload("res://view/fighter.gd").new()
	add_child(fighter)
	fighter.setup()
	configure(cfg)

func lamp(at, hue, strength):
	var light = DirectionalLight3D.new()
	add_child(light)
	light.position = at
	light.light_color = Color(hue)
	light.light_energy = strength
	light.directional_shadow_max_distance = 5.0
	light.shadow_bias = .026
	light.shadow_normal_bias = .71
	light.look_at(Vector3.ZERO)
	return light

func configure(cfg):
	low = cfg.light < 2
	size = Vector2i(512,648) if low else Vector2i(880,1112)
	camera.environment.ssao_enabled = not low and RenderingServer.get_current_rendering_method() == "forward_plus"
	msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	key_light.shadow_enabled = cfg.shadow > 0

func refresh(profile):
	fighter.outfit(profile)
	until_draw = 0.0
	advance(.001, false)

func advance(dt, active):
	age += dt
	until_draw -= dt
	angle = lerpf(angle,goal,1.-exp(-dt*15.))
	framing = lerpf(framing,zoom,1.-exp(-dt*9.))
	if until_draw > 0.0 and not active: return
	var step = maxf(dt,age)
	age = .0
	until_draw = (1./30. if absf(angle-goal)+absf(framing-zoom)>.003 else (1./8. if low else 1./18.))
	camera.position = Vector3(.0,1.222+framing*.29,-2.63+framing*1.14)
	camera.look_at(Vector3(0,camera.position.y,0))
	fighter.rotation.y = angle
	fighter.pose(null,step)
	render_target_update_mode = SubViewport.UPDATE_ONCE
