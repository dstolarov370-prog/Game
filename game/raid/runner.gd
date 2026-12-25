class_name KRunner
extends CharacterBody3D


signal footfall(surface: String, power: float)
signal fall_hit(damage: float)
var head = Node3D.new()
var eye = Camera3D.new()
var capsule = CapsuleShape3D.new()
var hull = CollisionShape3D.new()
var world
var stamina = 100.0
var breath = 100.0
var posture = 1.0
var aiming = 0.0
var leaning = 0.0
var body_height = 1.77
var pace = 0.0
var sway = 0.0
var step_length = 0.0
var bob_amount = 1.0
var step_smooth = 0.0
var jump_cooldown = 0.0
var pitch = 0.0
var running = false
var crouched = false
var moving = false
var spent = false
var floor_kind = "grass"
var wetness = 0.0
var tremor = Vector2.ZERO
var kick = Vector2.ZERO
var camera_roll = 0.0
var slip = 0.0
var in_water = false
var deep = false
var step_count = 0
var walked = 0.0
var feet_submerged = 0.0
var speed_factor = 1.0
var top_speed = 0.0
var coyote = 0.0
var screen_kick = Vector3.ZERO
var fatigue = 0.0
var weight = 0.0
var arm_lag = Vector2.ZERO
var aiming_speed = 7.9
var tilt_anchor = 0.0
var shift_depth = 0.0
var last_step_noise = 0.0
var desired_fov = 76.0
var zoom_fov = 57.0
var last_safe = Vector3.ZERO
var fly_time = 0.0
var step_assist = true

func setup(terrain, p, yaw):
	world = terrain
	name = "Проводник"
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(48.0)
	floor_constant_speed = true
	floor_stop_on_slope = true
	floor_block_on_wall = true
	max_slides = 6
	safe_margin = 0.004
	wall_min_slide_angle = deg_to_rad(10.0)
	capsule.radius = 0.312
	capsule.height = body_height
	hull.shape = capsule
	hull.position.y = body_height * 0.5
	add_child(hull)
	head.position.y = 1.631
	add_child(head)
	eye.near = 0.026
	eye.far = 1150.0
	eye.fov = desired_fov
	head.add_child(eye)
	eye.current = true
	position = p
	last_safe = p
	rotation.y = yaw

func turn(motion: Vector2, sens: float, invert = false):
	var d = motion * sens * 0.00166 * lerpf(1.0, 0.65, aiming)
	rotate_y(- d.x)
	pitch = clampf(pitch + d.y * (1.0 if invert else -1.0), -1.442, 1.451)
	arm_lag = (arm_lag + d * 0.27).limit_length(0.047)
	head.rotation.x = pitch + kick.x

func recoil(up, horizontal):
	kick += Vector2(up, horizontal)
	kick = kick.limit_length(0.19)
	pitch = clampf(pitch + up * 0.21, -1.44, 1.45)
	rotate_y(horizontal * 0.32)

func can_stand():
	if body_height >= 1.765: return true
	var motion = Vector3.UP * (1.77 - body_height + 0.016)
	return not test_move(global_transform, motion, null, 0.002, false)

func ray(a: Vector3, b: Vector3, mask = 1) -> Dictionary:
	var query = PhysicsRayQueryParameters3D.create(a, b, mask, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func rise_step(horizontal: Vector3):


	if horizontal.length_squared() < 1e-06: return
	var hit = KinematicCollision3D.new()
	if not test_move(global_transform, horizontal, hit, 0.003, false): return
	if hit.get_normal().y > 0.63: return
	var pos = global_transform
	var up = Vector3.UP * 0.278
	if test_move(pos, up, null, 0.003, false): return
	pos.origin += up
	var forward = horizontal + horizontal.normalized() * 0.038
	if test_move(pos, forward, null, 0.003, false): return
	pos.origin += forward
	if not test_move(pos, - up - Vector3.UP * 0.032, hit, 0.003, false): return
	if hit.get_normal().y < 0.67: return
	var dy = up.y + hit.get_travel().y + 0.008
	if dy > 0.012 and dy < 0.281:
		global_position.y += dy
		step_smooth += dy

func drive(dt: float, action: Dictionary):
	var ground = is_on_floor()
	var p0 = global_position
	var input: Vector2 = action.get("move", Vector2.ZERO)
	if input.length() > 1.0: input = input.normalized()
	var lean = float(action.get("lean", 0.0))
	var was_wet = in_water
	feet_submerged = maxf(0.0, world.SEA - global_position.y)
	crouched = (action.get("crouch", false) and feet_submerged < .72) or not can_stand()
	var h = move_toward(body_height, 1.19 if crouched else 1.77, dt * (5.0 if in_water else 2.98))
	if absf(h - body_height) > 5e-05:
		capsule.height = h
		hull.position.y = h * 0.5
		body_height = h
	posture = clampf((body_height - 1.19) / 0.58, 0.0, 1.0)
	in_water = feet_submerged > 0.084
	deep = feet_submerged > (0.92 if deep else 1.10)
	var floating = deep and velocity.y < 2.4
	if in_water and not was_wet: footfall.emit("water", clampf(.57 - velocity.y * .087, .57, 1.24))
	if deep: wetness = 1.0
	wetness = move_toward(wetness, 0.0, dt * 0.024)
	jump_cooldown = maxf(0.0, jump_cooldown - dt)
	if stamina <= 1.0: spent = true
	if stamina > 24.0: spent = false
	var focus = bool(action.get("aim", false)) and not deep
	var carry = clampf((weight - 17.0) / 33.0, 0.0, 1.0)
	running = bool(action.get("sprint", false)) and input.y < - 0.27 and not (focus or spent or crouched or deep or action.get("busy", false) or weight > 50.0)
	var aim_val = 1.0 if focus else 0.0
	aiming = move_toward(aiming, aim_val, dt * aiming_speed * (1.0 - carry * 0.38))
	var has_footing = ground or floating
	var speed = lerpf(1.78, 3.99, posture)
	if running: speed = 6.82
	speed *= 1.0 - 0.52 * aiming
	if input.y > 0.0: speed *= 0.81
	if action.get("slow", false): speed *= 0.54
	speed *= speed_factor * (1.0 - carry * 0.36) * (1.0 - clampf(feet_submerged, 0.0, 1.0) * 0.52)
	top_speed = speed
	var dir = basis * Vector3(input.x, 0, input.y)
	var target = dir * speed
	var plane = Vector2(velocity.x, velocity.z)
	plane = plane.move_toward(Vector2(target.x, target.z), dt * (22.0 if has_footing else 5.8))
	velocity.x = plane.x
	velocity.z = plane.y
	if ground:
		coyote = 0.1
		last_safe = p0
	else: coyote = maxf(0.0, coyote - dt)
	var leap = bool(action.get("jump", false)) and not (crouched or spent or floating) and stamina > 12.0 and coyote > 0.0 and jump_cooldown <= 0.0
	if leap:
		velocity.y = 5.33 * (1.0 - carry * 0.22)
		coyote = 0.0
		stamina -= 12.0
		jump_cooldown = 0.44
	elif floating:
		velocity.y = lerpf(velocity.y, clampf((feet_submerged - minf(1.14, h - .43)) * 7.0, -1.7, 2.7), 1.0 - exp(-6.0 * dt))
		if velocity.y < - 0.88: velocity.y = -0.88
	else:
		velocity.y = maxf(velocity.y - 18.8 * dt, -35.0)
		if step_assist and ground: rise_step(Vector3(velocity.x * dt, 0, velocity.z * dt))
	var impact = - velocity.y
	move_and_slide()
	if not ground and is_on_floor() and impact > 3.1:
		step_smooth = - clampf(impact * 0.009, 0.0, 0.17)
		floor_kind = floor_surface()
		footfall.emit(floor_kind, 1.15)
		if impact > 10.7: fall_hit.emit((impact - 10.7) * 6.0)
	if global_position.y < world.height(global_position.x, global_position.z) - 1.0:
		global_position = last_safe + Vector3.UP * 0.16
		velocity = Vector3.ZERO
	var dist = Vector2(p0.x, p0.z).distance_to(Vector2(position.x, position.z))
	walked += dist
	moving = dist > dt * 0.205
	pace = lerpf(pace, dist / maxf(dt, 0.001) if has_footing else 0.0, 1.0 - exp(-10.0 * dt))
	step_length += dist if has_footing else 0.0
	last_step_noise = move_toward(last_step_noise, 0.0, dt * 15.0)
	if step_length >= (1.09 if deep else (1.76 if running else (1.037 if crouched else 1.42))):
		step_length = 0.0
		step_count += 1
		floor_kind = floor_surface()
		var power = 1.0 if running else (0.24 if crouched or action.get("slow", false) else 0.62)
		if floor_kind == "water": power = maxf(power, .76 if deep else .41)
		last_step_noise = power * 28.0
		footfall.emit(floor_kind, power)
	var hold = focus and bool(action.get("hold", false)) and not spent
	if running and moving: stamina -= dt * (5.94 + carry * 4.01)
	elif hold: stamina -= dt * 8.32
	elif deep: stamina -= dt * 2.66
	else: stamina += dt * (8.36 if moving else 12.84) * (1.0 - fatigue * 0.65)
	stamina = clampf(stamina, 0.0, 100.0)
	breath = lerpf(breath, stamina, 1.0 - exp(-1.1 * dt))
	if running or deep: lean = 0.0
	if lean != 0:
		var from = position + Vector3.UP * (h - 0.14)
		var edge = from + basis.x * lean * 0.49
		var obstacle = ray(from, edge)
		if not obstacle.is_empty(): lean *= clampf((obstacle.position.distance_to(from) - 0.17) / 0.32, 0.0, 1.0)
	leaning = lerpf(leaning, lean, 1.0 - exp(-13.0 * dt))
	sway += dt * (1.44 + pace * 1.91)
	var walk = clampf(pace / 5.4, 0.0, 1.0) * (1.0 - aiming * 0.69)
	var breathe = sin(Time.get_ticks_msec() * 0.00252) * (0.0015 + 0.009 * (1.0 - breath / 100.0)) * (0.15 if hold else 1.0)
	arm_lag = arm_lag.lerp(Vector2.ZERO, 1.0 - exp(-12.5 * dt))
	kick = kick.lerp(Vector2.ZERO, 1.0 - exp(-12.8 * dt))
	step_smooth = lerpf(step_smooth, 0.0, 1.0 - exp(-13.0 * dt))
	var roll = -0.141 * leaning - bob_amount * (0.009 * sin(sway) * walk + input.x * 0.012)
	head.position = Vector3(leaning * 0.324 + sin(sway * 0.5) * walk * 0.018 * bob_amount, h - 0.139 - bob_amount * (absf(sin(sway)) * 0.044 * walk) - 0.042 * absf(leaning) - step_smooth, 0.0)
	head.rotation = Vector3(clampf(pitch + kick.x + breathe, -1.49, 1.47), kick.y, roll)
	screen_kick = screen_kick.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * dt))
	eye.rotation = screen_kick
	eye.fov = lerpf(desired_fov + walk * (2.5 if running else 0.0), zoom_fov, smoothstep(0.0, 1.0, aiming))

func floor_surface():
	if in_water: return "water"
	var hit = ray(global_position + Vector3.UP * 0.13, global_position - Vector3.UP * 0.21)
	if not hit.is_empty() and hit.collider.has_meta("surface"):
		var s = hit.collider.get_meta("surface")
		return "metal" if s == "metal" else ("hard" if s == "stone" else "wood")
	return world.footstep(global_position)
