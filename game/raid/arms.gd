class_name KArms
extends RefCounted


var raid
var profile
var player
var rng = RandomNumberGenerator.new()
var slot = "primary"
var gun = {}
var spec = {}
var last_key = ""
var last_uid = -1
var cycle = 0.0
var dry_timer = 0.0
var since_shot = 3.0
var recoil_bias = 0.0
var burst = 0
var pending = ""
var job = ""
var duration = 0.0
var remaining = 0.0
var load_key = ""
var busy = false
var loaded_event = false
var bolt_event = false
var obstruction = 0.0
var scoped = false
var hit_phase = 0.0
var kill_phase = 0.0
var head_phase = 0.0
var last_impact = Vector3.ZERO
var fired_this_tick = false
var fresh_press = false
var cached_version = -1
const DISTS = {"k74": 215.0, "sokol": 375.0, "pm": 61.0, "kedr": 79.0, "toz": 35.0}
const SLOTS = ["primary", "secondary", "pistol"]

func setup(r, seed0):
	raid = r
	player = r.player
	profile = r.profile
	rng.seed = seed0 + 18361
	sync(true)

func sync(force = false):
	if cached_version == profile.version and not force: return
	cached_version = profile.version
	var candidate = profile.worn(slot)
	if candidate.is_empty():
		for target in SLOTS:
			candidate = profile.worn(target)
			if not candidate.is_empty():
				slot = target
				break
	var uid = candidate.get("uid", -1)
	if uid == last_uid and not force: return
	cancel()
	last_uid = uid
	last_key = candidate.get("key", "")
	gun = candidate
	spec = {} if gun.is_empty() else profile.db.info(gun)
	player.zoom_fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(player.desired_fov) * 0.5) / spec.get("optic", 1.0)))
	player.aiming_speed = 10.67 if last_key == "pm" else (5.12 if last_key == "sokol" else 7.62)
	recoil_bias = 0.0
	if raid.viewmodel: raid.viewmodel.wield(last_key)

func reserve():
	if gun.is_empty(): return 0
	return profile.amount(ammo_key())

func ammo_key():
	if gun.is_empty(): return ""
	if gun.rounds > 0: return gun.loaded
	if profile.amount(gun.loaded) > 0: return gun.loaded
	for key in profile.db.options(gun):
		if profile.amount(key) > 0: return key
	return gun.loaded

func cancel():
	job = ""
	remaining = 0.0
	duration = 0.0
	busy = false
	loaded_event = false
	bolt_event = false

func progress() -> float:
	return 0.0 if duration <= 0.0 else clampf(1.0 - remaining / duration, 0.0, 1.0)

func action(name, t):
	job = name
	duration = t
	remaining = duration
	busy = true
	loaded_event = false
	bolt_event = false

func change(target):
	if target == slot or target not in SLOTS or profile.worn(target).is_empty() or job == "swap": return false
	pending = target
	cancel()
	action("swap", 0.48)
	raid.sound("equip")
	return true

func scroll(delta):
	var index = SLOTS.find(slot)
	for j in [1, 2]:
		var target = SLOTS[posmod(index + j * delta, 3)]
		if not profile.worn(target).is_empty(): return change(target)
	return false

func toggle():
	if gun.is_empty() or busy: return
	if not spec.auto:
		raid.message("Только одиночный огонь")
		return
	gun.fire = not gun.fire
	profile.changed()
	raid.sound("safety")
	raid.message("Автоматический огонь" if gun.fire else "Одиночный огонь")

func reload(key = ""):
	if busy or gun.is_empty() or raid.job != "" or player.deep: return false
	if gun.rounds >= spec.capacity:
		raid.message("Магазин полон")
		return false
	load_key = key if key != "" and gun.rounds == 0 and key in profile.db.options(gun) else ammo_key()
	if profile.amount(load_key) == 0:
		raid.message("Нужны патроны · " + profile.db.info(load_key).short)
		return false
	action("reload", spec.reload)
	raid.sound("shell" if last_key == "toz" else "magout")
	raid.noise(10.0)
	return true

func advance(dt):
	if not busy: return
	remaining -= dt
	var t = progress()
	if job == "swap" and t >= 0.5 and not loaded_event:
		var left = remaining
		var len0 = duration
		slot = pending
		sync(true)
		action("swap", len0)
		remaining = left
		loaded_event = true
	if job == "reload" and not loaded_event and t >= (0.76 if last_key == "toz" else 0.69):
		var want = 1 if last_key == "toz" else spec.capacity - gun.rounds
		var loans = 0
		for item in profile.items:
			if item.key == load_key and item.issue and profile.held(item): loans += item.n
		var given = profile.remove_units(load_key, want)
		if given > 0:
			gun.loaded = load_key
			gun.rounds += given
			if loans > 0:
				for item in profile.items:
					if item.key == load_key and item.issue and profile.held(item): loans -= item.n
				gun.loan_rounds = gun.get("loan_rounds", 0) + loans
			profile.changed()
		loaded_event = true
		if last_key != "toz": raid.sound("magin")
	if job == "reload" and last_key != "toz" and not bolt_event and t >= .81:
		bolt_event = true
		raid.sound("bolt", .79)
	if remaining <= 0.0:
		var another = job == "reload" and last_key == "toz" and gun.rounds < spec.capacity and profile.amount(gun.loaded) > 0
		cancel()
		if another: reload()

func update_clearance():


	if gun.is_empty():
		obstruction = 0.0
		return
	var eye = player.eye.global_position
	var axis = player.eye.global_basis
	var origin = eye - axis.y * 0.111 + axis.x * 0.067
	var reach = 0.642 if last_key != "pm" else 0.37
	var hit = player.ray(eye, origin - axis.z * reach)
	obstruction = 0.0 if hit.is_empty() else clampf(1.0 - eye.distance_to(hit.position) / reach, 0.0, 1.0)

func tick(dt, controls):
	fired_this_tick = false
	sync()
	advance(dt)
	cycle = maxf(- dt, cycle - dt)
	since_shot += dt
	dry_timer -= dt
	hit_phase = maxf(0.0, hit_phase - dt)
	kill_phase = maxf(0.0, kill_phase - dt)
	head_phase = maxf(0.0, head_phase - dt)
	recoil_bias = move_toward(recoil_bias, 0.0, dt * 1.18)
	if since_shot > 0.264: burst = 0
	update_clearance()
	scoped = last_key == "sokol" and player.aiming > 0.97 and not busy and obstruction < 0.22
	if raid.job != "" or player.deep: return
	if controls.get("switch", "") != "": change(controls["switch"])
	if controls.get("wheel", 0) != 0: scroll(controls.wheel)
	if controls.get("mode", false): toggle()
	if controls.get("reload", false): reload()
	var pulled = bool(controls.get("pull", false))
	if pulled and job == "reload" and last_key == "toz" and gun.get("rounds", 0) > 0: cancel()
	if busy or player.running or gun.is_empty(): return
	if pulled or (bool(controls.get("fire", false)) and gun.fire): fire()

func fire():
	if cycle > 0.0 or busy or gun.is_empty() or raid.job != "" or player.deep: return false
	if obstruction > 0.26:
		if dry_timer < 0.0:
			raid.message("Ствол упирается в препятствие")
			dry_timer = 0.64
		return false
	if gun.rounds <= 0:
		if dry_timer < 0.0:
			raid.sound("dry")
			raid.message("R   Перезарядить" if reserve() > 0 else "Нет патронов")
			dry_timer = 0.73
		return false
	gun.rounds -= 1
	if gun.get("loan_rounds", 0) > 0: gun.loan_rounds -= 1
	profile.changed()
	var ammo = profile.db.items[gun.loaded]
	var from = player.eye.global_position
	var axis = player.eye.global_basis
	var count = 8 if gun.loaded == "buck" else 1
	var spread = spec.spread if gun.loaded != "slug" else 0.0037
	spread *= 1.0 + float(player.pace > 1.3) * 0.88 + maxf(0.0, 1.0 - player.stamina / 30.0) * 0.54
	spread += 0.012 * pow(1.0 - player.aiming, 2.0) + burst * 0.00044
	if player.crouched: spread *= 0.77
	if not player.is_on_floor(): spread *= 2.2
	var hit_any = false
	var tracer_end = from - axis.z * 500.0
	var impact_events = []
	for j in count:
		var ray = (- axis.z + axis.x * rng.randfn(0.0, spread) + axis.y * rng.randfn(0.0, spread)).normalized()
		var to = from + ray * 487.0
		var trace = player.ray(from, to, 1 | 4)
		if trace.is_empty(): continue
		var p = trace.position
		if j == 0: tracer_end = p
		last_impact = p
		var foe = trace.collider
		var distance = from.distance_to(p)
		var value = DISTS[last_key] * (1.57 if gun.loaded == "slug" else 1.0)
		var attenuation = lerpf(1.0, 0.39, smoothstep(value * 0.41, value * 1.69, distance))
		if foe is KGuard and foe.alive():
			var damage = spec.damage * ammo.mult * attenuation * rng.randf_range(0.95, 1.07)
			foe.receive(damage, p, player.global_position, ammo.pen)
			hit_any = true
			hit_phase = 0.124
		if j < 4: impact_events.append(trace)
	if hit_any: raid.report.hits += 1
	raid.report.shots += 1
	raid.noise(118.0 if last_key == "sokol" else (62.0 if last_key in ["pm", "kedr"] else 96.0), true)
	raid.player_shot(last_key, from, tracer_end, impact_events)
	var impulse = (0.0136 + 0.0068 * (1.0 - player.aiming)) * spec.recoil * (0.76 if player.crouched else 1.0)
	player.recoil(impulse * rng.randf_range(0.78, 1.21), impulse * rng.randf_range(-0.491, 0.446))
	recoil_bias = minf(1.0, recoil_bias + 0.18)
	since_shot = 0.0
	fired_this_tick = true
	cycle += 60.0 / spec.rpm
	burst = mini(7, burst + 1)
	return true
