class_name KFirstPerson
extends Node3D


const POSE = {
	"k74": [Vector3(0.123, -0.139, -0.236), 0.094, 0.211, 0.652, 0.256],
	"kedr": [Vector3(0.121, -0.129, -0.238), 0.077, 0.192, 0.383, 0.174],
	"sokol": [Vector3(0.116, -0.154, -0.318), 0.091, 0.252, 0.778, 0.302],
	"toz": [Vector3(0.134, -0.117, -0.222), 0.042, 0.207, 0.696, 0.347],
	"pm": [Vector3(0.092, -0.101, -0.364), 0.027, 0.381, 0.173, 0.063]
}
var art = preload("res://view/equipment.gd").new()
var raid
var player
var arms
var loaded = ""
var pivot = Node3D.new()
var root_gun
var pieces = {}
var caches = {}
var rigs = {}
var hands
var reaching
var shell
var kick = 0.0
var smooth_block = 0.0
var sprint = 0.0
var action = 0.0
var scope_cut = false
var draw_scale = 0.432
var near_gain = 1.0
var route_aim = 0.0
var raised = 0.0
var sway_pos = Vector3.ZERO
var recoil_turn = Vector3.ZERO
var muzzle_pos = Vector3.ZERO
var idle_time = 0.0
var impulse = 0.0

func setup(game):
	raid = game
	player = raid.player
	arms = raid.arms
	name = "Руки"
	art.hands = true
	scale = Vector3.ONE * draw_scale
	player.eye.near = 0.014
	add_child(pivot)

func wield(key):
	if root_gun: root_gun.visible = false
	if hands: hands.visible = false
	loaded = key
	if loaded == "":
		root_gun = null
		pieces = {}
		return
	if not key in caches:
		pieces = {}
		root_gun = art.model("arms/" + key, pivot, pieces)
		caches[key] = [root_gun, pieces]
	else:
		root_gun = caches[key][0]
		pieces = caches[key][1]
	root_gun.visible = true
	pivot.position = POSE[key][0]
	pivot.rotation = Vector3.ZERO
	muzzle_pos = Vector3(0.0, 0.0, - POSE[key][3])
	arms_pose()

func arms_pose():
	if hands: hands.visible = false
	if not ResourceLoader.exists("res://assets/models/arms/hold_" + loaded + ".glb"): return
	if loaded not in rigs:
		var parts = {}
		rigs[loaded] = [art.model("arms/hold_" + loaded, pivot, parts), parts]
	hands = rigs[loaded][0]
	hands.visible = true

func muzzle():
	return pivot.to_global(muzzle_pos)

func fire():
	impulse = 1.0
	kick = minf(kick + arms.spec.recoil, 2.0)

func tick(dt):
	idle_time += dt
	if scope_cut != arms.scoped:
		scope_cut = arms.scoped
		for mat in art.mats.values(): mat.set_shader_parameter("ads", 1.0 if scope_cut else 0.0)
	if loaded == "": return
	kick *= exp(-13.0 * dt)
	impulse *= exp(-23.0 * dt)
	var spec = POSE[loaded]
	var zoom = smoothstep(0.0, 1.0, player.aiming)
	var hold = 1.0 - zoom
	smooth_block = lerpf(smooth_block, arms.obstruction, 1.0 - exp(-14.0 * dt))
	sprint = lerpf(sprint, 1.0 if player.running and player.moving else 0.0, 1.0 - exp(-10.0 * dt))
	action = lerpf(action, 1.0 if raid.job != "" or player.deep else 0.0, 1.0 - exp(-11.0 * dt))
	var target = spec[0].lerp(Vector3(0.0, - spec[1], - spec[2]), zoom)
	var orient = Vector3(0.055, 0.099, -0.042) * hold
	var phase = player.sway
	var stride = clampf(player.pace / 5.1, 0.0, 1.0) * player.bob_amount
	var amt = hold + 0.044
	var walk = Vector3(sin(phase * 0.5) * stride * 0.015, absf(cos(phase)) * stride * 0.013 - 0.003 + sin(idle_time * 2.11) * 0.003, sin(phase) * stride * 0.007)
	target += walk * amt
	orient += Vector3(sin(phase) * stride * 0.017 + player.arm_lag.y * 0.42, player.arm_lag.x * 0.484, sin(phase * 0.5) * stride * 0.044) * amt
	target += Vector3(player.arm_lag.x * 0.34, player.arm_lag.y * 0.35 - clampf(player.velocity.y, -4.0, 4.0) * 0.003, 0.0) * amt
	var lower = maxf(smooth_block * 0.86, sprint)
	target += Vector3(0.032, -0.032, -0.016) * lower + Vector3(0.034, -0.109, 0.014) * action
	orient += Vector3(-0.32, 0.42, -0.5) * lower + Vector3(-0.28, -0.38, -0.61) * action
	if arms.job == "swap":
		var down = sin(arms.progress() * PI)
		target.y -= 0.31 * down
		orient.x -= 0.87 * down
	if arms.job == "reload":
		var t = arms.progress()
		var wave = smoothstep(0.0, 0.19, t) * (1.0 - smoothstep(0.76, 1.0, t))
		orient += Vector3(0.269, 0.14, -0.862) * wave
		target += Vector3(-0.014, 0.033, -0.078) * wave
	target.z += (0.026 * kick + 0.015 * impulse) * (1.0 - 0.71 * zoom)
	orient += Vector3(kick * 0.056, impulse * 0.012, kick * 0.013) * (1.0 - 0.75 * zoom)
	pivot.position = target
	pivot.rotation = orient
	for n in ["Bolt", "Mag", "Pump"]:
		if n in pieces: pieces[n].transform = Transform3D.IDENTITY
	if "Bolt" in pieces: pieces.Bolt.position.z += impulse * (0.031 if loaded == "pm" else 0.049)
	if "Pump" in pieces:
		var step = smoothstep(0.113, 0.291, arms.since_shot) * (1.0 - smoothstep(0.321, 0.537, arms.since_shot))
		pieces.Pump.position.z = 0.111 * step
	if arms.job == "reload":
		var t = arms.progress()
		if "Mag" in pieces:
			var down = smoothstep(0.174, 0.36, t) * (1.0 - smoothstep(0.51, 0.695, t))
			pieces.Mag.position = Vector3(-0.118, -0.387, 0.014) * down
			pieces.Mag.rotation.x = - down * 0.21
		if "Bolt" in pieces and loaded != "toz":
			pieces.Bolt.position.z += smoothstep(0.723, 0.81, t) * (1.0 - smoothstep(0.84, 0.88, t)) * 0.056
	var factor = tan(deg_to_rad(player.eye.fov) * 0.5) / tan(deg_to_rad(60.0) * 0.5)
	art.field_of_view(factor * lerpf(1.0, 1.38, zoom))
	if hands: pose_hands(dt)

func pose_hands(_dt):
	var left = rigs[loaded][1].Left
	left.transform = Transform3D.IDENTITY
	var shift = Vector3.ZERO
	var spin = Quaternion.IDENTITY
	var turn = 0.0
	var hook = Vector3(0.0, -0.026, - POSE[loaded][4])
	if loaded == "pm": hook = Vector3(-0.011, -0.086, -0.014)
	if loaded == "kedr": hook = Vector3(-0.012, -0.123, -0.082)
	if "Pump" in pieces: shift = pieces.Pump.position
	if arms.job == "reload":
		var t = arms.progress()
		var lift = smoothstep(0.012, 0.202, t) * (1.0 - smoothstep(0.708, 0.897, t))
		var close = Vector3(-0.053, -0.132, -0.114)
		if loaded == "pm": close = Vector3(-0.038, -0.138, 0.026)
		if loaded == "kedr": close = Vector3(-0.027, -0.155, -0.083)
		if loaded == "sokol": close = Vector3(-0.055, -0.123, -0.116)
		if loaded == "toz": close = Vector3(-0.043, -0.09, -0.118)
		var down = Vector3.ZERO
		if "Mag" in pieces: down = pieces.Mag.position * 0.71
		if loaded == "toz":
			lift = smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.72, 1.0, t))
			down = Vector3(-0.1, -0.12, 0.04) * (1.0 - smoothstep(0.23, 0.667, t))
		shift = (close + down - hook) * lift
		shift.x -= sin(PI * lift) * 0.076
		shift.y -= sin(PI * lift) * 0.077
		spin = Quaternion.from_euler(Vector3(-0.27, 0.33, -0.17) * lift)
		if loaded != "toz" and loaded != "pm" and t > 0.715:
			var draw = smoothstep(0.715, 0.788, t) * (1.0 - smoothstep(0.849, 0.997, t))
			shift = shift.lerp(Vector3(-0.067, -0.023, -0.113) - hook, draw)
			shift.x -= sin(draw * PI) * 0.044
	if action > 0.0:
		shift += Vector3(-0.148, 0.017, -0.079) * action
		spin = spin.slerp(Quaternion.from_euler(Vector3(-0.14, 0.04, -0.36)), action)
	left.transform = Transform3D(Basis(spin), hook + shift - Basis(spin) * hook)
	if loaded == "sokol":
		pieces.Lens.visible = player.aiming < 0.975
		pieces.Sight.visible = player.aiming < 0.975
