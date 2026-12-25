class_name KFighter
extends Node3D


const CERT = preload("res://view/equipment.gd")
const HIP = Vector3(0.106, 0.892, 0.01)
const KNEE = Vector3(0.111, 0.49, -0.043)
const WAIST = Vector3(0.0, 1.023, 0.026)
const SHOULDER = Vector3(0.0, 1.41, -0.04)
const NECK = Vector3(0.0, 1.485, -0.052)
const STOCK = Vector3(0.11, 1.382, -0.38)
static var styles = {}
static var additions = {}
var art
var pieces = {}
var model
var stride = 0.0
var motion = 0.0
var lift = 0.0
var recoil = 0.0
var aim_pitch = 0.0
var local_walk = Vector3.FORWARD
var forward = 0.0
var flank = 0.0
var fall_dir = 1.0
var fallen = false
var last_pose = -3.0
var home
var end_muzzle = Vector3.ZERO
var preview = false
var compact = false
var age = 0.0
var profile_version = -1
var detail_weapon
var weapon_parts = {}
var weapon_id = ""
var near_weapon = false

func setup(unit = null):
	var mature = (unit and unit.merc)
	preview = unit == null
	compact = not mature and not preview
	var pattern = 0 if preview else unit.serial % 3
	var variant = pattern + (3 if mature else 0)
	if not styles.has(variant):
		var factory = CERT.new()
		factory.alternate = mature
		factory.pattern = pattern
		styles[variant] = factory
	art = styles[variant]
	model = art.model("actor", self, pieces)
	if not additions.has(mature):
		additions[mature] = preload("res://view/field_kit.gd").new().build(mature)
	for part in additions[mature]:
		var details = MeshInstance3D.new()
		details.name = "Оснастка"
		details.mesh = additions[mature][part]
		details.visibility_range_end = 32.0 if not preview else 0.0
		details.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pieces[part].add_child(details)
	pieces.Short.visible = compact
	pieces.Long.visible = not compact
	pieces.Pack.visible = mature or preview
	pieces.Helm.visible = preview or mature or (unit.serial % 4 != 2)
	if compact:
		for part in [pieces.Short, pieces.Long]: part.extra_cull_margin = 0.26
	stride = 0.34 if preview else float(unit.serial) * 0.54
	if not preview:
		fall_dir = -1.0 if unit.serial % 2 == 0 else 1.0

func display_weapon(key):
	if weapon_id == key: return
	weapon_id = key
	if detail_weapon: detail_weapon.queue_free()
	detail_weapon = null
	weapon_parts.clear()
	pieces.Short.visible = false
	pieces.Long.visible = false
	if key.is_empty(): return
	detail_weapon = art.model("arms/" + key, pieces.Arms, weapon_parts)
	detail_weapon.position = STOCK
	detail_weapon.rotation.y = .112

func rotate_at(origin: Vector3, rot: Vector3):
	var b = Basis.from_euler(rot)
	return Transform3D(b, origin - b * origin)

func outfit(profile, slot = "primary"):
	if profile_version == profile.version: return
	profile_version = profile.version
	for p in [["helmet", "Helm"], ["armor", "Vest"], ["pack", "Pack"], ["rig", "Rig"]]:
		pieces[p[1]].visible = not profile.worn(p[0]).is_empty()
	var chosen = profile.worn(slot)
	if chosen.is_empty(): chosen = profile.worn("secondary")
	if chosen.is_empty(): chosen = profile.worn("pistol")
	compact = chosen.get("key", "") in ["pm", "kedr"]
	display_weapon(chosen.get("key", ""))

func fire():
	recoil = 1.0

func muzzle():
	return end_muzzle

func pose(unit, dt):
	if fallen: return
	var alive = unit.alive() if unit else true
	var elapsed = unit.phase if unit else age
	age += dt
	var spd = 0.0
	var vel = Vector3.ZERO
	var firing = false
	var reload0 = 0.0
	var pain = 0.0
	var head_motion = 0.0
	var timer = 0.0
	if unit:
		var d = unit.global_position.distance_squared_to(unit.player.global_position)
		if not near_weapon and d < 26.0 * 26.0:
			if not detail_weapon: display_weapon("kedr" if compact else "k74")
			near_weapon = true
			detail_weapon.visible = true
			pieces.Long.visible = false
			pieces.Short.visible = false
		elif near_weapon and d > 34.0 * 34.0:
			near_weapon = false
			detail_weapon.visible = false
			pieces.Long.visible = not compact
			pieces.Short.visible = compact
		if alive and d > 9000.0 and last_pose > -1.0 and age - last_pose < 0.1: return
		last_pose = age
		vel = unit.global_basis.inverse() * unit.velocity
		spd = Vector2(vel.x, vel.z).length()
		firing = alive and unit.visible_target
		pain = clampf(unit.recover * 2.0, 0.0, 1.0)
		if unit.reload_timer > 0.0: reload0 = sin(PI * unit.reload_timer / 2.74)
		if firing:
			var direction = (unit.aim_at - unit.eye_point()).normalized()
			aim_pitch = lerpf(aim_pitch, clampf(asin(direction.y), -0.66, 0.64), 1.0 - exp(-10.0 * dt))
		else:
			aim_pitch = lerpf(aim_pitch, 0.0, 1.0 - exp(-4.0 * dt))
			head_motion = 0.13 * sin(elapsed * 0.91) + 0.065 * sin(elapsed * 1.76)
		if not alive:
			timer = minf(1.0, unit.dead_time / 0.841)
			if timer <= 0.08:
				var a = unit.global_position + Vector3.UP * 0.54
				var b = a + unit.global_basis.z * fall_dir * 1.61
				if not unit.clear_ray(a, b): fall_dir = - fall_dir
		forward = lerpf(forward, - vel.z / maxf(0.2, spd), 1.0 - exp(-11.0 * dt))
		flank = lerpf(flank, vel.x / maxf(0.2, spd), 1.0 - exp(-10.0 * dt))
	motion = lerpf(motion, clampf(spd / 1.07, 0.0, 1.0), 1.0 - exp(-12.0 * dt))
	lift = lerpf(lift, 1.0 if firing else 0.0, 1.0 - exp(-8.9 * dt))
	recoil *= exp(-12.94 * dt)
	stride += dt * clampf(spd * 4.06, 2.5, 9.26)
	var t = sin(stride)
	var walk = motion * t
	var run = clampf(spd * 0.47 - 0.52, 0.0, 1.0)
	var yaw = walk * 0.064
	var height = motion * (0.025 * absf(t) - 0.036)
	var dead = smoothstep(0.035, 0.945, timer)
	var pitch = -0.054 - motion * 0.062 - pain * 0.23 - reload0 * 0.116 + sin(elapsed * 2.48) * 0.008
	var torso = rotate_at(WAIST, Vector3(pitch + 0.21 * dead * fall_dir, yaw, flank * motion * - 0.09 + pain * 0.06))
	torso.origin += Vector3(0.02 * walk, height, 0.017 * motion)
	var hold = (-0.263 if compact else - 0.204) if not preview else (-0.82 if weapon_id.is_empty() else -0.388)
	var arm_ang = lerpf(hold, aim_pitch + 0.087, lift) + recoil * 0.061 + 0.033 * motion * absf(t) - 0.31 * run - 0.42 * reload0 - 0.52 * dead
	var hands = torso * rotate_at(SHOULDER, Vector3(arm_ang, 0.02 + reload0 * 0.21 + 0.04 * walk, -0.07 * lift - 0.32 * reload0))
	var neck = torso * rotate_at(NECK, Vector3(aim_pitch * 0.73 + lift * 0.026 - pain * 0.24 + 0.044, head_motion, -0.14 * lift - 0.431 * dead))
	for k in ["Head", "Helm"]: pieces[k].transform = neck
	for k in ["Torso", "Rig", "Pack", "Vest"]: pieces[k].transform = torso
	for k in ["Arms", "Long", "Short"]: pieces[k].transform = hands
	end_muzzle = to_global(hands * (STOCK + Vector3(-0.074, 0.0, -0.381 if compact else - 0.638)))
	if near_weapon:
		end_muzzle = detail_weapon.to_global(Vector3(0,0,-.381 if compact else -.656))
		if weapon_parts.has("Bolt"): weapon_parts.Bolt.position.z = recoil * .042
		if weapon_parts.has("Mag"): weapon_parts.Mag.position.y = -.123 * pow(maxf(0.,reload0),4)
	for side in [1.0, -1.0]:
		var sx = "R" if side > 0 else "L"
		var sign_vec = Vector3(side, 1.0, 1.0)
		var travel = walk * side
		var curl = clampf(cos(stride) * side, 0.0, 1.0) * motion
		var tilt = smoothstep(0.12, 0.71, timer)
		var bend = 0.104 + curl * (0.5 + 0.62 * run)
		var thigh = rotate_at(HIP * sign_vec, Vector3(0.063 + travel * forward * (0.39 + 0.196 * run) + bend * 0.416, 0.02 * side, 0.148 * side + travel * flank * 0.31 + side * 0.21 * dead))
		thigh.origin.y += height
		var shin = thigh * rotate_at(KNEE * sign_vec, Vector3(- bend - 0.282 * tilt + dead * 0.23, 0.0, 0.0))
		pieces["Thigh" + sx].transform = thigh
		pieces["Shin" + sx].transform = shin
	if dead > 0.0:
		var rot = Basis.from_euler(Vector3(fall_dir * dead * 1.526, 0.0, -0.174 * sin(PI * dead)))
		transform = Transform3D(rot, Vector3(0.061 * dead, 0.146 * dead, 0.19 * dead * fall_dir))
		if timer >= 1.0: fallen = true
