extends Node


const PREF = preload("res://core/preferences.gd")
const PROFILE = preload("res://core/profile.gd")
const RAID = preload("res://raid/raid.gd")
var p = PROFILE.new()
var cfg = PREF.new()
var desk
var hud
var r
var audio
var page = ""
var options_return = "home"
var pause_return = "game"
var todo = {}
var held = {}
var aim_latch = false
var run_latch = false
var duck_latch = false
var fire_held = false
var aim_held = false
var task_tick = 0.0
var load_time = 0.0
var wait_frames = 0
var result_delay = 0.0
var fixture = false
var fixture_file = ""
var fixture_options = ""
var idle_time = 0.0
var is_closing = false
var focus_lost = false
var shade = 0.0
var preload_world = false
var flash_on = false
var play_started = 0
var shots_since = 0.0
var game_fps = 0.0
var frame_samples = 0
var frame_seconds = 0.0

func _ready():
	get_tree().auto_accept_quit = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().min_size = Vector2i(960, 540)
	cfg.open(fixture_options if fixture else PREF.PATH, fixture)
	cfg.apply(get_viewport(), true)
	p.open(fixture_file if fixture else PROFILE.PROF)
	if ResourceLoader.exists("res://sound/director.gd"):
		audio = load("res://sound/director.gd").new()
		add_child(audio)
		audio.setup(cfg.data)
	var layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = load("res://ui/hud.gd").new()
	layer.add_child(hud)
	hud.hide()
	desk = load("res://ui/desk.gd").new()
	layer.add_child(desk)
	desk.attach(self, p, cfg)
	go("home")
	if p.load_note != "": desk.notice(p.load_note)
	if p.io_error != "": desk.notice(p.io_error, true)

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		close_app()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		focus_lost = true
		if page == "game" or (p.in_raid and page in ["inventory", "journal", "plan"]): go("pause")
		if audio: audio.focus(false)
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		focus_lost = false
		if audio: audio.focus(true)

func close_app():
	if is_closing: return
	is_closing = true
	if p.in_raid and is_instance_valid(r): r.end(false, "Отступление")
	p.save()
	cfg.save()
	if audio:
		audio.queue_free()
		audio = null
		await get_tree().create_timer(.34).timeout
	get_tree().quit()

func active(): return is_instance_valid(r) and r.simulation and not r.is_over

func playing(): return active() and page in ["game", "inventory", "plan", "journal"]

func go(next):
	if next == "settings" and page != "settings": options_return = page
	if next == "pause" and page not in ["settings", "pause"]: pause_return = page
	if not p.in_raid and next in ["game", "pause"]: next = "home"
	if p.in_raid and next in ["market", "home", "result"]: return
	if page == "inventory" and next not in ["inventory", "pause", "settings"]: p.loot_end()
	if next == "game" and active():
		p.loot_end()
		r.arms.sync()
	if next != page:
		held.clear()
		todo.clear()
		fire_held = false
		aim_held = false
		aim_latch = false
		run_latch = false
	page = next
	if not fixture:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if next == "game" else Input.MOUSE_MODE_VISIBLE
	desk.present(next, r)
	hud.visible = next == "game"
	if audio: audio.screen(next, p.in_raid)
	if next == "game": hud.queue_redraw()

func say(txt, urgent = false):
	if page == "game": hud.notice(txt, urgent)
	else: desk.notice(txt, urgent)

func browse():
	if page == "game": go("inventory")

func begin(index, sky0):
	if p.read_only:
		say(p.io_error, true)
		return
	if r != null or p.in_raid: return
	if not p.ready_weapon():
		say("Нужно оружие с патронами. Соберите комплект на складе", true)
		return
	if not p.save():
		say(p.io_error, true)
		return
	r = RAID.new()
	add_child(r)
	r.init_run(p, cfg.data, index, sky0, 0, true)
	r.notice.connect(say)
	r.inventory_requested.connect(browse)
	r.ended.connect(complete)
	r.audio = audio
	load_time = 0.0
	wait_frames = 2
	duck_latch = false
	flash_on = false
	go("load")

func ready_to_move():
	hud.setup(r, cfg)
	if desk.pin != null: r.place_marker(desk.pin)
	if not r.start():
		unload()
		go("plan")
		say("Не удалось сохранить снаряжение", true)
		return
	play_started = Time.get_ticks_msec()
	go("game")
	if focus_lost: go("pause")

func unload():
	hud.unbind()
	if is_instance_valid(r):
		r.visible = false
		r.queue_free()
	r = null

func complete(_report):
	if audio: audio.ambience("")
	result_delay = 0.25
	unload()
	go("result")
	if audio: audio.play_local("success" if p.last_result.success else "defeat", 0.9)

func abandon():
	if active(): r.end(false, "Отступление")

func back():
	match page:
		"game":
			if r.job != "": r.cancel_job()
			else: go("pause")
		"pause": go(pause_return if p.in_raid else "home")
		"settings": go(options_return)
		"inventory", "journal", "plan", "market", "result": go("game" if p.in_raid else "home")
		"home": desk.ask("quit")

func apply_options(window = false):
	cfg.apply(get_viewport(), window)
	if active():
		r.configure(cfg.data)
		hud.align_view()
	if audio: audio.configure(cfg.data)
	if not cfg.save(): say("Не удалось сохранить настройки", true)

func _process(delta):
	if is_closing: return
	var dt = minf(delta, 0.18)
	if not desk: return
	frame_samples += 1
	frame_seconds += delta
	if frame_seconds >= 0.48:
		game_fps = frame_samples / frame_seconds
		frame_seconds = 0.0
		frame_samples = 0
	p.tick_save(dt)
	desk.animate(dt)
	result_delay = maxf(0.0, result_delay - dt)
	if page == "load":
		load_time += delta
		if wait_frames > 0:
			wait_frames -= 1
		elif r.phase >= RAID.LAST_PHASE:
			ready_to_move()
		else:
			if r.load_step(): wait_frames = 2
			desk.queue_redraw()
	elif playing():
		r.frame(dt)
		if page == "game": hud.update_display(dt, game_fps)
	if audio: audio.pulse(dt)

func _physics_process(dt):
	if not playing(): return
	var controls = {}
	if page == "game" and not focus_lost:
		controls = todo
		todo = {}
		controls.move = Vector2(float(held.has("right")) - float(held.has("left")), float(held.has("back")) - float(held.has("forward"))).limit_length(1.0)
		controls.lean = float(held.has("lean_r")) - float(held.has("lean_l"))
		controls.crouch = duck_latch if cfg.data.toggle_crouch else held.has("crouch")
		controls.slow = held.has("slow")
		controls.aim = aim_latch if cfg.data.toggle_aim else aim_held
		controls.fire = fire_held
		controls.hold = held.has("sprint")
		controls.sprint = (run_latch if cfg.data.toggle_sprint else held.has("sprint")) and not controls.aim
		if controls.move.y >= 0.0: run_latch = false
	r.tick(dt, controls)

func event_code(ev):
	return ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode

func action_for(code):
	for id in cfg.binds:
		if cfg.binds[id] == code: return id
	return ""

func _input(ev):
	if not desk or is_closing: return
	if ev is InputEventKey and ev.pressed and not ev.echo and event_code(ev) == KEY_F11 and not fixture:
		cfg.set_value("mode", 1 if cfg.data.mode == 0 else 0)
		apply_options(true)
		return
	if page != "game":
		if page != "load" and result_delay <= 0.0: desk.control(ev)
		return
	if not active(): return
	if ev is InputEventMouseMotion:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not fixture: return
		var ratio = lerpf(1.0, float(cfg.data.ads_gain) / 0.65, r.player.aiming)
		var motion = ev.screen_relative
		if motion == Vector2.ZERO: motion = ev.relative
		r.player.turn(motion, cfg.data.sensitivity * ratio, cfg.data.inverse)
	elif ev is InputEventKey and not ev.echo:
		var code = event_code(ev)
		if code == KEY_ESCAPE and ev.pressed:
			back()
			return
		var action = action_for(code)
		if action == "": return
		if not ev.pressed:
			held.erase(action)
			return
		held[action] = true
		match action:
			"jump", "mode", "reload", "interact": todo[action] = true
			"primary", "secondary", "pistol": todo["switch"] = action
			"sprint": run_latch = not run_latch
			"crouch": duck_latch = not duck_latch
			"bandage", "heal", "food": todo.quick = 4 + ["bandage", "heal", "food"].find(action)
			"inventory": go("inventory")
			"objectives": go("journal")
			"map": go("plan")
			"time": hud.list_exits()
			"flash":
				flash_on = not flash_on
				if r.effects: r.effects.light(flash_on)
				r.sound("safety", 0.63)
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			fire_held = ev.pressed
			if ev.pressed: todo.pull = true
		if ev.button_index == MOUSE_BUTTON_RIGHT:
			aim_held = ev.pressed
			if ev.pressed:
				aim_latch = not aim_latch
				run_latch = false
		if ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			todo.wheel = -1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1
