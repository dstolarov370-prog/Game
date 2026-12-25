class_name KGuard
extends CharacterBody3D


signal fired(unit, origin: Vector3, destination: Vector3, contact: Dictionary, damage: float)
signal died(unit, point: Vector3, headshot: bool)
enum Mode {PATROL, ALERT, ENGAGE, SEEK, INSPECT, RETURN, DEAD}
var mode = Mode.PATROL
var player
var nav
var route = PackedVector3Array()
var origin = Vector3.ZERO
var last_seen = Vector3.ZERO
var lead = Vector3.ZERO
var step_goal = Vector3.ZERO
var aim_at = Vector3.ZERO
var route_i = 0
var path = PackedVector3Array()
var path_i = 0
var bearing = 0.0
var grace = 0.0
var sight_range = 65.0
var fov_cos = 0.51
var reaction = 1.0
var delay = 0.0
var vision_clock = 0.05
var memory = 0.0
var alert = 0.0
var patience = 0.0
var state_time = 0.0
var wait = 0.0
var shot_clock = 0.0
var recover = 0.0
var aim_time = 0.0
var followup = 0
var visible_target = false
var body_visible = false
var stalled = 0.0
var step_timer = 0.0
var reload_timer = 0.0
var magazine = 23
var patrol_pause = 0.0
var flanking = 0.0
var cooldown = 0.0
var path_cooldown = 0.0
var last_pos = Vector3.ZERO
var rng = RandomNumberGenerator.new()
var rounds_fired = 0
var role = "guard"
var merc = false
var serial = 0
var hp = 100.0
var armor = 0.0
var phase = 0.0
var tired = 0.0
var destination = Vector3.ZERO
var body_visual
var faction_name = "Охрана"
var district = ""
var stance = 1.0
var active = true
var steps = 0
var mood = 0.0
var max_range_scale = 1.0
var static_sentry = false
var dead_time = 0.0
var sight_point = Vector3.ZERO
var vision_origin = Vector3.ZERO
var shot_source = Vector3.ZERO
var audio_callback = Callable()

func setup(target, planner, job: String, points: PackedVector3Array, start_angle: float, id: int, seed_value: int, protected_time = 9.0):
	player = target
	nav = planner
	role = job
	merc = job == "merc"
	serial = id
	name = ("Дозор" if not merc else "Группа") + str(id)
	faction_name = "Наёмник" if merc else "Охранник"
	route = points
	static_sentry = route.size() == 1
	origin = route[0]
	position = origin + Vector3.UP * 0.12
	bearing = start_angle
	rotation.y = bearing
	rng.seed = seed_value + id * 61933
	phase = rng.randf_range(0, TAU)
	sight_range = rng.randf_range(76.0, 89.0) if merc else rng.randf_range(51.0, 63.0)
	fov_cos = cos(deg_to_rad(62.0 if merc else 53.0))
	reaction = rng.randf_range(0.62, 1.05) if merc else rng.randf_range(0.96, 1.53)
	armor = 59.0 if merc else 22.0
	hp = 109.0 if merc else 88.0
	grace = protected_time
	vision_clock = rng.randf_range(0.016, 0.084)
	patrol_pause = rng.randf_range(1.4, 4.1)
	shot_clock = 0.23
	magazine = 30 if merc else 22
	aim_at = position - basis.z * 6.0 + Vector3.UP * 1.3
	floor_snap_length = 0.37
	floor_max_angle = deg_to_rad(49.0)
	floor_constant_speed = true
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var hit = CollisionShape3D.new()
	hit.position.y = 0.875
	hit.shape = CapsuleShape3D.new()
	hit.shape.radius = 0.312
	hit.shape.height = 1.75
	add_child(hit)

func alive(): return mode != Mode.DEAD

func label(): return Mode.keys()[mode]

func state(value):
	if mode == value: return
	mode = value
	state_time = 0.0
	path_cooldown = 0.0
	path.clear()
	path_i = 0
	if mode != Mode.ENGAGE: followup = 0
	if mode == Mode.RETURN:
		alert = 0.0
		visible_target = false

func eye_point(): return global_position + Vector3.UP * 1.613

func muzzle_point(): return global_position + Vector3.UP * 1.389 + basis.x * 0.136 - basis.z * 0.542

func clear_ray(from: Vector3, to: Vector3, mask = 1) -> bool:
	var q = PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func view_cone(to: Vector3, dist: float) -> bool:
	var delta = to - eye_point()
	if absf(delta.y) > 0.89 * maxf(dist, 2.0): return false
	var local = Vector3(delta.x, 0.0, delta.z).normalized()
	var alignment = - basis.z.dot(local)
	return alignment >= (0.14 if dist < 4.3 else fov_cos)

func can_see() -> bool:
	if grace > 0 or not alive(): return false
	var eye = eye_point()
	var head = player.eye.global_position
	var dist = eye.distance_to(head)
	var limit = sight_range * max_range_scale
	if player.crouched: limit *= 0.73
	elif player.running: limit *= 1.07
	if dist > limit or not view_cone(head, dist): return false
	var chest = player.global_position + Vector3.UP * (player.body_height * 0.682)
	body_visible = clear_ray(eye, chest)
	if body_visible:
		sight_point = chest
		return true
	if clear_ray(eye, head):
		sight_point = head
		return true
	return false

func hear(source: Vector3, radius: float, firearm = false):
	if not alive() or grace > 0.0: return
	var d = global_position.distance_to(source)
	if d >= radius: return
	var clear = clear_ray(eye_point(), source + Vector3.UP * 0.96)
	if not clear and d > radius * (0.52 if firearm else 0.27): return
	if visible_target or (memory > 0.0 and not firearm): return
	var err = clampf(d * (0.09 if clear else 0.26), 1.45, 14.0)
	var lead_xz = Vector3(rng.randf_range(- err, err), 0.0, rng.randf_range(- err, err))
	lead = source + lead_xz
	alert = 5.3 if firearm else 2.85
	if mode == Mode.INSPECT and state_time < 0.6: return
	if mode != Mode.ENGAGE: state(Mode.INSPECT)

func sense(dt):
	var seen = can_see()
	if seen:
		var d = global_position.distance_to(player.global_position)

		last_seen = player.global_position
		aim_at = sight_point
		if not visible_target:
			delay = reaction * (0.5 if memory > 0.0 else 1.0) + d * 0.004
			aim_time = 0.0
			state(Mode.ALERT)
		memory = 4.1 if merc else 2.89
		alert = 7.2 if merc else 5.5
		lead = last_seen
	elif visible_target:
		aim_time = 0.0
		delay = reaction
		state(Mode.SEEK)
		lead = last_seen
	visible_target = seen
	vision_clock = (0.07 if visible_target else (0.116 if memory > 0.0 else 0.17)) + rng.randf() * 0.032

func shoot():
	if not visible_target or delay > 0.0 or grace > 0.0 or shot_clock > 0.0 or reload_timer > 0.0 or recover > 0.25: return
	if not can_see(): return
	var start = muzzle_point()
	if not clear_ray(eye_point(), start): return
	if not clear_ray(start, sight_point): return
	var d = start.distance_to(sight_point)
	var target = sight_point - Vector3.UP * minf(0.13, 0.025 + d * 0.0017)
	var line = (target - start).normalized()
	var across = line.cross(Vector3.UP).normalized()
	var high = across.cross(line).normalized()
	var spread = (0.0146 if merc else 0.0231) * (1.0 + 0.55 * float(velocity.length() > 0.6))
	spread *= 1.0 + 0.71 * maxf(0.0, 1.0 - aim_time * 0.4) + recover
	var rad = clampf(d * spread + 0.114, 0.177, 3.1)
	var ax = rng.randfn(0.0, rad)
	var ay = rng.randfn(-0.012, rad * 0.82)
	var direction = (target + across * ax + high * ay - start).normalized()
	var end = start + direction * maxf(112.0, d + 5.0)
	var q = PhysicsRayQueryParameters3D.create(start, end, 1 | 2 | 4, [get_rid()])
	var result = get_world_3d().direct_space_state.intersect_ray(q)
	if not result.is_empty():
		if result.collider.collision_layer & 4: return
		end = result.position
	rounds_fired += 1
	magazine -= 1
	var damage = rng.randf_range(14.0, 21.0) if merc else rng.randf_range(10.5, 17.5)
	if followup > 0:
		followup -= 1
		shot_clock = rng.randf_range(0.124, 0.191)
	else:
		followup = rng.randi_range(1, 2) if merc else rng.randi_range(0, 1)
		shot_clock = rng.randf_range(0.67, 1.25) if merc else rng.randf_range(0.91, 1.62)
	if magazine <= 0:
		reload_timer = 2.74
		magazine = 30 if merc else 22
		followup = 0
	fired.emit(self, start, end, result, damage)

func receive(amount: float, impact: Vector3, damage_from: Vector3, penetration = 0.0):
	if not alive(): return 0.0
	var y = impact.y - global_position.y
	var headshot = y > 1.431
	var hit = amount
	if headshot:
		hit *= 2.76
	elif y < 0.705: hit *= 0.76
	elif armor > 0.0:
		var absorb = minf(armor, hit * maxf(0.08, (0.405 if merc else 0.224) - penetration))
		hit -= absorb
		armor -= absorb
	hp -= hit
	recover = 0.49
	shot_clock = maxf(shot_clock, 0.33)
	if hp <= 0.0:
		state(Mode.DEAD)
		visible_target = false
		velocity = Vector3.ZERO
		set_deferred("collision_layer", 0)
		set_deferred("collision_mask", 0)
		died.emit(self, impact, headshot)
	else:
		grace = 0.0
		if not visible_target: hear(damage_from, 148.0, true)
	return hit

func face_point(p: Vector3, dt: float):
	var v = p - global_position
	if v.x * v.x + v.z * v.z < 0.01: return
	var target = atan2(- v.x, - v.z)
	bearing = rotate_toward(bearing, target, (3.74 if merc else 2.68) * dt)
	rotation.y = bearing

func goal_vector(goal: Vector3):
	var d = (goal - global_position) * Vector3(1, 0, 1)
	if d.length_squared() < 0.18: return Vector3.ZERO
	if nav == null: return d.normalized()
	if (path.size() == 0 or goal.distance_squared_to(destination) > 12.0 or stalled > 1.12) and path_cooldown <= 0.0:
		path = nav.path(global_position, goal)
		destination = goal
		path_i = 0
		path_cooldown = 0.72 + rng.randf() * 0.32
		stalled = 0.0
	while path_i < path.size() and ((path[path_i] - global_position) * Vector3(1, 0, 1)).length_squared() < 0.115:
		path_i += 1
	if path_i < path.size():
		return ((path[path_i] - global_position) * Vector3(1, 0, 1)).normalized()
	return d.normalized()

func tick(dt: float):
	if not alive():
		dead_time += dt
		if body_visual: body_visual.pose(self, dt)
		return
	grace = maxf(0.0, grace - dt)
	var d = global_position.distance_to(player.global_position)
	if d > 165.0 and memory <= 0.0 and alert <= 0.0 and is_on_floor():
		active = false
		return
	active = true
	state_time += dt
	phase += dt
	shot_clock -= dt
	recover = maxf(0.0, recover - dt)
	memory = maxf(0.0, memory - dt)
	alert = maxf(0.0, alert - dt)
	path_cooldown -= dt
	vision_clock -= dt
	reload_timer = maxf(0.0, reload_timer - dt)
	if vision_clock <= 0.0: sense(dt)
	var wish = Vector3.ZERO
	var speed = 0.0
	if visible_target:
		face_point(last_seen, dt)
		delay -= dt
		if delay <= 0.0:
			state(Mode.ENGAGE)
			aim_time += dt
			shoot()
			if not static_sentry and (merc or state_time > 1.25):
				var side = 1.0 if fmod(phase + serial, 5.9) < 2.95 else -1.0
				var shift = basis.x * side
				if d < 7.0: shift += basis.z * 0.78
				elif merc and d > 27.0: shift -= basis.z * 0.55
				var test = global_position + Vector3.UP * 0.89
				if clear_ray(test, test + shift * 1.6):
					wish = shift.normalized()
					speed = 0.94 if merc else 0.53
	elif mode == Mode.SEEK or mode == Mode.INSPECT:
		if alert <= 0.0:
			state(Mode.RETURN)
		else:
			var to_lead = global_position.distance_to(lead)
			if to_lead > 1.66 and not static_sentry and origin.distance_to(global_position) < (71.0 if merc else 31.0):
				wish = goal_vector(lead)
				speed = 3.54 if merc else 2.38
			if to_lead > 0.65: face_point(lead, dt)
			else:
				bearing += dt * 0.766
				rotation.y = bearing
			if memory <= 0.0 and state_time > 1.2: state(Mode.INSPECT)
	else:
		if mode == Mode.RETURN and origin.distance_to(global_position) < 1.46: state(Mode.PATROL)
		var target = origin if mode == Mode.RETURN else route[route_i]
		if static_sentry:
			bearing += sin(phase * 0.86) * 0.28 * dt
			rotation.y = bearing
		elif global_position.distance_to(target) < 1.32 or stalled > 2.47:
			patrol_pause -= dt
			bearing += sin(phase * 0.9) * 0.36 * dt
			rotation.y = bearing
			if patrol_pause <= 0.0:
				route_i = (route_i + 1) % route.size()
				patrol_pause = rng.randf_range(1.38, 4.18)
				state(Mode.PATROL)
				path.clear()
				stalled = 0.0
		else:
			wish = goal_vector(target)
			face_point(global_position + wish * 2.0, dt)
			speed = 1.53 if merc else 1.112
	if recover > 0.12: speed *= 0.52
	velocity.x = move_toward(velocity.x, wish.x * speed, dt * 11.0)
	velocity.z = move_toward(velocity.z, wish.z * speed, dt * 11.0)
	velocity.y = maxf(velocity.y - 18.0 * dt, -26.0)
	var before = position
	move_and_slide()
	var diff = global_position.distance_to(before)
	if speed > 0.7 and diff < dt * speed * 0.22: stalled += dt
	else: stalled = maxf(0.0, stalled - dt * 0.35)
	if diff > dt * 0.23 and is_on_floor():
		step_timer -= diff
		if step_timer <= 0.0:
			step_timer = 1.04
			steps += 1
			if audio_callback.is_valid() and d < 26.0: audio_callback.call(global_position, speed)
	if body_visual: body_visual.pose(self, dt)
