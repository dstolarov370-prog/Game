class_name KRaid
extends Node3D


signal notice(text: String, urgent: bool)
signal inventory_requested()
signal ended(result: Dictionary)
signal marker_changed()
const LIMIT = 1500.0
const SIGNAL_TIME = 600.0
const EXIT_SECONDS = 8.0
const HARBOR = preload("res://raid/harbor.gd")
const LAKE_START = 3
const STARTS = [
	{"name": "Южный просёлок", "pos": Vector2(-66.0, 126.0), "look": Vector2(-39.0, 76.0), "exit": "east", "area": "Мотель «Ласточка»"},
	{"name": "Сосновый перелесок", "pos": Vector2(-450.0, 9.0), "look": Vector2(-464.0, -61.0), "exit": "east", "area": "Липки"},
	{"name": "Железнодорожная насыпь", "pos": Vector2(493.0, 150.0), "look": Vector2(482.0, 76.0), "exit": "west", "area": "Товарная"},
	{"name": "Восточный берег", "pos": Vector2(-38.0, -170.0), "look": HARBOR.TRANSMITTER, "exit": "west", "area": "Радиомаяк на острове"}
]
const EXITS = {
	"west": {"name": "Западная застава", "pos": Vector2(-612.2, 82.0), "range": 8.6, "open": 0.0, "code": "01"},
	"east": {"name": "Восточный пост", "pos": Vector2(613.2, -41.0), "range": 8.6, "open": 0.0, "code": "02"},
	"boat": {"name": "Причал", "pos": Vector2(-207.0, -61.0), "range": 5.8, "open": SIGNAL_TIME, "code": "03"}
}
const DEFAULTS = {"view": 3, "texture": 3, "light": 3, "shadow": 3, "reflect": 3, "effects": 3, "plant": 3, "fov": 92.0, "bob": 0.65, "sensitivity": 1.0, "inverse": false}
const LABELS = ["План района", "Перепады высот", "Покрытие дорог", "Погода и свет", "Лесной массив", "Строительные материалы"]
const BONUS_PHASES = ["Проходы и укрытия", "Подготовка снаряжения", "Расстановка патрулей", "Проверка связи", "Выход на позицию"]
const LAST_PHASE = 20
const LAND = preload("res://raid/land.gd")
const LEVEL = preload("res://raid/district.gd")
const GROVE = preload("res://raid/grove.gd")
const ROUTES = preload("res://raid/routes.gd")
const CLIMATE = preload("res://raid/climate.gd")
const RUNNER = preload("res://raid/runner.gd")
const GUN = preload("res://raid/arms.gd")
const HEALTH = preload("res://raid/vitals.gd")
const POSTS = preload("res://raid/patrols.gd")
var profile
var planet
var land
var climate
var player
var level
var grove
var guards = []
var nav
var arms
var vitals
var weather = "clear"
var start_index = 0
var start_data = {}
var raid_seed = 0
var rng = RandomNumberGenerator.new()
var simulation = false
var draw_enabled = false
var is_over = false
var elapsed = 0.0
var report = {}
var look_target = {}
var focus_clock = 0.0
var bodies = []
var point_lookup = {}
var interaction_cells = {}
var animating = []
var job = ""
var job_left = 0.0
var job_duration = 0.0
var job_text = ""
var job_data = {}
var aimed = false
var exit_hold = 0.0
var close_exit = ""
var has_signaled = false
var called = false
var boat_time = SIGNAL_TIME
var harbor
var waypoint = null
var viewmodel
var effects
var audio
var settings = {}
var tick_number = 0
var last_steps = 0
var last_version = 0
var phase = -1
var scale_profile = {}
var best_frame = 0
var tip_active = false
var intro = 0.0
var exit_warning = 0.0
var watch_direction = 0.0
var footfalls = 0
var drop_num = 0
var combat_at = -30.0
var spent_guide = 0.0
var spawn = Vector3.ZERO
var sound_zone = ""
var entered_at = 0.0
var time_go = 0.0

func init_run(data, cfg = {}, selection = 0, sky0 = "clear", seed0 = 0, render = true):
	profile = data
	draw_enabled = render and DisplayServer.get_name() != "headless"
	start_index = clampi(selection, 0, STARTS.size() - 1)
	start_data = STARTS[start_index]
	weather = sky0 if sky0 in ["clear", "mist", "dusk"] else "clear"
	raid_seed = (Time.get_ticks_usec() + int(Time.get_unix_time_from_system())) if seed0 == 0 else seed0
	rng.seed = raid_seed
	settings = DEFAULTS.duplicate()
	settings.merge(cfg, true)
	name = "Ключи"
	visible = false
	report = {"kills": 0, "heads": 0, "shots": 0, "hits": 0, "opened": 0, "meters": 0, "time": 0,
		"reason": "", "point": "", "weather": weather, "spawn": start_data.name, "seed": raid_seed, "guards": 0, "mercs": 0}

func load_title(index):
	if index < LABELS.size(): return LABELS[index]
	if index <= 15: return LEVEL.PHASES[index - 6]
	return BONUS_PHASES[mini(4, index - 16)]

func load_step():
	if phase >= LAST_PHASE: return true
	var stamp = Time.get_ticks_msec()
	phase += 1
	match phase:
		0:
			land = LAND.new()
			add_child(land)
			land.read()
			spawn = land.point(start_data.pos.x, start_data.pos.y, 0.128)
		1:
			land.create_collision()
		2:
			if draw_enabled:
				land.create_materials()
				land.create_tiles()
				land.configure(settings)
		3:
			if draw_enabled:
				climate = CLIMATE.new()
				add_child(climate)
				climate.setup(land, weather)
				climate.configure(settings)
		4:
			grove = GROVE.new()
			add_child(grove)
			grove.wind = 1.54 if weather == "mist" else 0.87
			grove.setup(land, settings, draw_enabled)
		5:
			level = LEVEL.new()
			add_child(level)
			level.init_level(land, settings, not draw_enabled)
		16:
			harbor = HARBOR.new()
			add_child(harbor)
			harbor.setup(self)
			nav = ROUTES.new()
			nav.prepare(land, level, grove)
			for x in level.loot: index_object(x)
			for door in level.doors: index_object(door)
		17:
			player = RUNNER.new()
			add_child(player)
			var diff = start_data.look - start_data.pos
			player.setup(land, spawn, atan2(- diff.x, - diff.y))
			player.footfall.connect(footstep)
			player.fall_hit.connect(fall_damage)
			vitals = HEALTH.new()
			vitals.setup(self, raid_seed)
			player_settings()
			arms = GUN.new()
			arms.setup(self, raid_seed)
		18:
			guards = POSTS.new().create(self)
		19:
			if draw_enabled: install_presentation()
		20:
			if draw_enabled: grove.update_patch(player.position, true)
			seed_marker(true)
		_:
			level.build_step(phase - 6)
	scale_profile[phase] = Time.get_ticks_msec() - stamp
	return phase == LAST_PHASE

func install_presentation():

	if ResourceLoader.exists("res://view/first_person.gd"):
		viewmodel = load("res://view/first_person.gd").new()
		player.eye.add_child(viewmodel)
		viewmodel.setup(self)
		viewmodel.wield(arms.last_key)
	if ResourceLoader.exists("res://view/fighter.gd"):
		for enemy in guards:
			var actor = load("res://view/fighter.gd").new()
			enemy.add_child(actor)
			actor.setup(enemy)
			enemy.body_visual = actor
			actor.pose(enemy, 0.0)
	if ResourceLoader.exists("res://view/effects.gd"):
		effects = load("res://view/effects.gd").new()
		add_child(effects)
		effects.setup(self)

func player_settings():

	player.desired_fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(float(settings.fov)) * 0.5) * 9.0 / 16.0))
	player.bob_amount = settings.bob
	player.weight = profile.mass()

func configure(cfg):
	settings.merge(cfg, true)
	player_settings()
	if arms and not arms.spec.is_empty(): player.zoom_fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(player.desired_fov) * 0.5) / arms.spec.optic))
	if draw_enabled:
		land.configure(settings)
		climate.configure(settings)
		grove.configure(settings)
		level.configure(settings)
		harbor.configure(settings)
		if effects: effects.configure(settings)

func start():
	if phase != LAST_PHASE or is_over or simulation: return false
	if not profile.embark(): return false
	visible = true
	simulation = true
	time_go = Time.get_ticks_msec()
	intro = 6.4
	if audio: audio.ambience(weather)
	return true

func seed_marker(initial = false):
	if initial and start_index == LAKE_START:
		waypoint = HARBOR.TRANSMITTER
		return
	var q = profile.selected_task()
	if q.is_empty(): return
	if profile.amount(q.key) > 0:
		waypoint = EXITS[start_data.exit].pos
		return
	var p = land.pads.get(q.pad, {})
	waypoint = Vector2(p.x, p.z) if not p.is_empty() else Vector2(-161, -142)

func lake_target():
	if called or until_exit("boat") <= HARBOR.NOTICE:
		return Vector2(HARBOR.LADDER.x,HARBOR.LADDER.z)
	return HARBOR.TRANSMITTER

func place_marker(p):
	waypoint = p
	marker_changed.emit()

func index_object(obj):
	var p = object_pos(obj)
	var cell = Vector2i(floori(p.x / 6.0), floori(p.z / 6.0))
	if not cell in interaction_cells: interaction_cells[cell] = []
	interaction_cells[cell].append(obj)
	if obj.has("body"): point_lookup[obj.body.get_instance_id()] = obj

func object_pos(obj):
	if obj.type == "door": return obj.body.to_global(obj.local)
	return obj.pos

func message(txt, urgent = false): notice.emit(txt, urgent)

func sound(key, vol = 1.0):
	if audio: audio.play_local(key, vol)

func sound_at(key, p, vol = 1.0, dist = 35.0):
	if audio: audio.spatial(key, p, vol, dist)

func noise(radius, firearm = false):
	for g in guards:
		if g.global_position.distance_squared_to(player.position) <= radius * radius: g.hear(player.position, radius, firearm)

func footstep(surface, power):
	footfalls += 1
	if surface == "water":
		var at = player.global_position + player.global_basis.x * (.16 if footfalls % 2 else -.16)
		at.y = land.SEA
		land.splash(at, power)
		if effects: effects.spray(at, power * .45)
	sound("step_" + surface, power * 0.86)
	noise(27.5 * power)

func guard_step(p, speed):
	var diff = player.position.distance_to(p)
	if diff > 26.0: return
	var mat = land.footstep(p)
	if mat == "water": land.splash(p, .58)
	var vol = 0.77 if player.ray(player.eye.global_position, p + Vector3.UP * 0.57).is_empty() else 0.227
	sound_at("step_" + mat, p, vol * clampf(speed * 0.67, 0.6, 1.0), 26.0)

func fall_damage(amount):
	vitals.hurt(amount, "Падение")

func enemy_shot(unit, origin, destination, hit, damage):
	if is_over: return
	combat_at = elapsed
	report["incoming"] = report.get("incoming", 0) + 1
	if audio:
		var distance = player.eye.global_position.distance_to(origin)
		audio.after(distance / 343.0, "k74" if unit.merc else "kedr", origin, 1.2, 161.0)
		if unit.reload_timer > 0.0:
			audio.after(.3, "magout", origin, .61, 24.0)
			audio.after(1.87, "magin", origin, .79, 24.0)
	if effects: effects.shot(origin, false, unit)
	var wet = water_strike(origin, destination)
	if unit.body_visual: unit.body_visual.fire()
	if hit.get("collider") == player:
		vitals.hurt(damage, unit.faction_name + " · " + ("К-74" if unit.merc else "Рысь"), hit.position, origin, 0.37 if unit.merc else 0.17)
	elif not hit.is_empty() and not wet:
		impact_sound(hit)
		if effects: effects.impact(hit)
	var v = Geometry3D.get_closest_point_to_segment(player.eye.global_position, origin, destination)
	if v.distance_to(player.eye.global_position) < 1.3 and hit.get("collider") != player:
		sound("crack", 0.68)
		player.screen_kick.z += rng.randf_range(-0.004, 0.005)

func player_shot(key, from, destination, hits):
	combat_at = elapsed
	sound(key, 1.0)
	if audio and not player.in_water and player.floor_surface() in ["metal", "hard", "wood"]:
		var at = player.global_position + player.global_basis.x * 1.06
		audio.after(.74 if key == "toz" else .47, "brass", at, .35, 11.0)
	if viewmodel: viewmodel.fire()
	var origin = from + player.eye.global_basis * Vector3(0.11, -0.127, -0.57)
	if viewmodel: origin = viewmodel.muzzle()
	if effects: effects.shot(origin, true, null)
	if hits.is_empty(): water_strike(from, destination)
	for i in hits.size():
		var hit = hits[i]
		if water_strike(from, hit.position, i == 0): continue
		if effects: effects.impact(hit)
		if i == 0: impact_sound(hit)

func water_strike(origin, destination, audible = true):
	var point = land.water_hit(origin, destination)
	if point == null: return false
	land.splash(point, 1.3)
	if effects: effects.spray(point, 1.0)
	if audible: sound_at("splash", point, 1.15, 52.0)
	return true

func hit_surface(hit):
	var target = hit.collider
	var material = target.get_meta("surface", "stone")
	if target == player or target is KGuard: material = "soft"
	elif target.name == "Почва": material = "dirt"
	return material

func impact_sound(hit):
	if not hit.has("collider"): return
	sound_at("hit_" + hit_surface(hit), hit.position, 0.78, 41.0)

func enemy_down(unit, impact, headshot):
	report.kills += 1
	if headshot: report.heads += 1
	if unit.merc: report.mercs += 1
	else: report.guards += 1
	arms.kill_phase = 0.27
	arms.head_phase = 0.4 if headshot else 0.0
	sound_at("down", impact, 0.88, 34.0)
	var pos = unit.global_position + Vector3.UP * 0.314
	var bag = {"type": "body", "name": unit.faction_name, "id": "body_" + str(unit.serial), "pos": pos,
		"pool": "army", "special": "", "searched": false, "lot": unit.district, "kind": "body", "enemy": unit}
	var supply = ["k74", "ps", "fieldkit", "helm"] if unit.merc else ["kedr", "p", "wrap", "tag"]
	var stuff = []
	for k in supply:
		var it = profile.db.empty(k, 29 if k == "ps" else (18 if k == "p" else 1))
		it.found = it.n
		if "rounds" in it: it.rounds = maxi(0, mini(it.rounds, unit.magazine))
		if "hp" in it: it.hp = roundi(it.hp * 0.61)
		stuff.append(it)
	if rng.randf() > 0.38:
		var bonus = profile.db.empty(profile.db.pick("army", rng, unit.merc))
		bonus.found = 1
		stuff.append(bonus)
	bag.contents = stuff
	bodies.append(bag)
	index_object(bag)

func can_reach(obj, max_dist = 2.75):
	if obj.is_empty(): return false
	var from = player.eye.global_position
	var p = object_pos(obj)
	if from.distance_squared_to(p) > max_dist * max_dist: return false
	var ray = player.ray(from, p, 1 | 4)
	return ray.is_empty() or ray.collider == obj.get("body") or (obj.type == "body" and ray.position.distance_to(p) < 0.22)

func trace_focus():
	if harbor.at_ladder(player): return HARBOR.CLIMB
	if player.deep: return {}
	var eye = player.eye.global_position
	var f = - player.eye.global_basis.z
	var hit = player.ray(eye, eye + f * 2.64, 1 | 4)
	if not hit.is_empty():
		var id = hit.collider.get_instance_id()
		if id in point_lookup:
			var direct = point_lookup[id]
			if can_reach(direct, 2.92): return direct
	var best = 0.0
	var found = {}
	var center = Vector2i(floori(eye.x / 6.0), floori(eye.z / 6.0))
	for ix in range(-1, 2):
		for iz in range(-1, 2):
			var key = center + Vector2i(ix, iz)
			if not key in interaction_cells: continue
			for obj in interaction_cells[key]:
				var v = object_pos(obj) - eye
				var d = v.length()
				if d > 2.61 or d < 0.05: continue
				var angle = f.dot(v / d)
				var limit = 0.891 if obj.type == "body" else 0.926
				if obj.type == "door" and d < 1.21: limit = 0.64
				if angle < limit: continue
				var strength = angle - 0.028 * d
				if strength <= best or not can_reach(obj): continue
				best = strength
				found = obj
	return found

func focus_text(obj):
	if obj.is_empty(): return ""
	if obj.type == "climb": return "Подняться по трапу"
	if obj.type == "signal":
		if has_signaled: return "Катер на месте · отметить трап"
		if called or boat_time - elapsed <= HARBOR.NOTICE: return "Отметить трап"
		return "Вызвать катер"
	if obj.type == "door":
		if obj.lock != "": return "Открыть ключом · 107" if profile.amount(obj.lock) > 0 else "Заперто · ключ 107"
		return "Закрыть" if obj.open else "Открыть"
	if obj.searched:
		if obj.get("contents", []).is_empty(): return "Пусто"
		return "Осмотреть"
	return "Обыскать"

func handle_door(obj):
	if obj.busy: return
	if obj.lock != "":
		if profile.amount(obj.lock) == 0:
			message("Ключ от № 107 лежит в коробе у стойки регистрации")
			sound("locked")
			return
		obj.lock = ""
		sound("safety")
	obj.open = not obj.open
	obj.busy = true
	obj.blend = 0.0
	obj.a = obj.body.rotation.y
	obj.b = obj.angle if obj.open else 0.0
	animating.append(obj)
	noise(12.0)
	sound("door", 0.74)

func animate_doors(dt):
	for obj in animating.duplicate():
		obj.blend = minf(1.0, obj.blend + dt * 2.91)
		obj.body.rotation.y = lerpf(obj.a, obj.b, smoothstep(0.0, 1.0, obj.blend))
		if obj.blend >= 1.0:
			obj.busy = false
			animating.erase(obj)

func interact():
	if is_over or arms.busy: return false
	if job != "":
		cancel_job()
		return false
	look_target = trace_focus()
	if look_target.is_empty(): return false
	if look_target.type == "climb":
		harbor.climb_start = player.position
		action("climb",look_target,1.74,"Подъём на причал")
		sound("step_metal",.61)
		noise(21.)
		return true
	if look_target.type == "signal":
		if called or boat_time - elapsed <= HARBOR.NOTICE:
			place_marker(lake_target())
			sound("radio",.42)
			message("Причал отмечен на компасе")
			return true
		action("signal", look_target, 3.4, "Передача координат · канал 03")
		sound("radio", .86)
		return true
	if look_target.type == "door":
		handle_door(look_target)
		return true
	action("search", look_target, 0.18 if look_target.searched else (1.48 if look_target.type == "body" else 1.05), "Обыск")
	sound("search", 0.78)
	noise(7.0)
	return true

func action(type0, data, seconds, label0):
	job = type0
	job_data = data
	job_duration = seconds
	job_left = seconds
	job_text = label0

func cancel_job():
	job = ""
	job_left = 0.0
	job_duration = 0.0
	job_text = ""
	job_data = {}

func use(it):
	if arms.busy or job != "" or is_over or player.deep: return false
	if not vitals.valid(it):
		message("Сначала возьмите предмет")
		return false
	if not vitals.helpful(it):
		message("Сейчас это не требуется")
		return false
	var d = profile.db.info(it)
	action("use", it, d.seconds, d.title)
	sound("med" if d.cat == "med" else "drink", 0.73)
	noise(8.0)
	return true

func quick_use(n):
	var item = vitals.quick(n)
	if item.is_empty():
		message("Нет подходящей провизии" if n == 6 else "Нет подходящих лекарств")
		return
	use(item)

func progress():
	return 0.0 if job_duration <= 0.0 else 1.0 - job_left / job_duration

func advance_job(dt):
	if job == "": return
	if (player.deep and job != "climb") or (job in ["search", "signal"] and not can_reach(job_data, 2.93)):
		cancel_job()
		return
	job_left -= dt
	if job == "climb":
		for offset in [.52,.93,1.31]:
			if job_left <= offset and job_left + dt > offset: sound("step_metal", .55)
		harbor.climb(player, minf(1.,progress()))
		if job_left <= 0.: sound("step_wood",.78)
	if job_left > 0.0: return
	var thing = job_data
	var mode = job
	cancel_job()
	if mode == "signal":
		called = true
		boat_time = minf(boat_time, elapsed + HARBOR.NOTICE)
		report["called"] = true
		place_marker(lake_target())
		sound("radio", .87)
		message("Вызов принят · жёлтый трап отмечен на компасе")
		message("Патруль услышал сигнал", true)
		for guard in guards:
			if guard.district in ["pier","boat"]:
				guard.hear(land.point(-208,-39), 147., true)
	elif mode == "use": vitals.apply(thing)
	elif mode == "search":
		if not thing.searched:
			report.opened += 1
			if not thing.has("contents"): thing.contents = profile.db.generate(thing.pool, thing.special, rng)
		profile.loot_begin(thing)
		sound("zip", 0.77)
		inventory_requested.emit()

func exits() -> Array:
	return [start_data.exit, "boat"]

func exit_distance(id) -> float:
	return EXITS[id].pos.distance_to(Vector2(player.position.x, player.position.z))

func until_exit(id):
	return (boat_time if id == "boat" else EXITS[id].open) - elapsed

func exit_tick(dt):
	harbor.tick(self, dt)
	if not called and waypoint == HARBOR.TRANSMITTER and until_exit("boat") <= HARBOR.NOTICE and job != "signal":
		place_marker(lake_target())
		message("Катер выйдет по расписанию · идите к причалу")
	if elapsed >= boat_time and not has_signaled:
		has_signaled = true
		message("Катер на месте. Доступен выход через причал")
		sound("radio")
	var within = ""
	for id in exits():
		var exit = EXITS[id]
		var dist = exit_distance(id)
		if dist <= exit.range and (id != "boat" or (job != "climb" and player.position.y > 1.91)):
			within = id
			break
	if within != close_exit:
		if exit_hold > 0.1 and within == "": message("Эвакуация прервана")
		close_exit = within
		exit_hold = 0.0
	if within != "" and until_exit(within) <= 0.:
		exit_hold += dt
		if exit_hold >= EXIT_SECONDS: end(true, EXITS[within].name)
	var edge = minf(640.0 - absf(player.position.x), 448.0 - absf(player.position.z))
	exit_warning = maxf(0.0, exit_warning - dt)
	if edge < 9.0 and within == "" and exit_warning <= 0.0:
		exit_warning = 8.0
		message("Граница района · выходы отмечены на карте", true)

func tick(dt, command = {}):
	if not simulation or is_over: return
	tick_number += 1
	elapsed += dt
	intro = maxf(0.0, intro - dt)
	var controls = command.duplicate()
	if profile.version != last_version:
		last_version = profile.version
		player.weight = profile.mass()
		arms.sync()
	if controls.get("cancel", false):
		cancel_job()
		arms.cancel()
	if controls.get("interact", false): interact()
	if controls.get("quick", 0) > 0: quick_use(controls.quick)
	if job != "" and (controls.get("pull", false) or (job != "climb" and controls.get("sprint", false))): cancel_job()
	if arms.busy or job != "" or arms.gun.is_empty() or arms.obstruction > 0.26: controls.aim = false
	controls.busy = arms.busy or job != ""
	if job != "climb": player.drive(dt, controls)
	animate_doors(dt)
	advance_job(dt)
	arms.tick(dt, controls)
	vitals.tick(dt)
	for guard in guards:
		if vitals.health <= 0.0: break
		guard.tick(dt)
	if vitals.health <= 0.0:
		end(false, vitals.cause)
		return
	if elapsed >= LIMIT:
		end(false, "Время вышло")
		return
	exit_tick(dt)
	if is_over: return
	focus_clock -= dt
	if focus_clock <= 0.0:
		look_target = trace_focus()
		focus_clock = 0.074
	if not profile.active.is_empty() and not can_reach(profile.active, 3.42): profile.loot_end()
	if viewmodel: viewmodel.tick(dt)
	land.tick_rings(dt)
	if effects: effects.tick(dt)
	if audio:
		audio.update_game(self, dt)

func frame(_dt):
	if not draw_enabled or not simulation: return
	grove.update_patch(player.position)

func end(success, why):
	if is_over or not simulation: return
	is_over = true
	simulation = false
	report.time = floori(elapsed)
	report.meters = roundi(player.walked)
	report.reason = why
	report.point = close_exit if success else ""
	var result = profile.finish(success, report)
	ended.emit(result)
