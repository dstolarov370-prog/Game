extends "res://ui/painter.gd"
const PREF = preload("res://core/preferences.gd")
const DIRECTIONS = ["С", "СВ", "В", "ЮВ", "Ю", "ЮЗ", "З", "СЗ"]
var r
var player
var arms
var prefs
var vital
var opts = {}
var clock_fx = 0.0
var notes = []
var actual_fps = 0.0
var show_until = 0.0
var overlay = ColorRect.new()
var shader = ShaderMaterial.new()
var compass_pi = 0.0
var ui_scale = 1.0
var pace = 0.0

func _ready():
	super()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.show_behind_parent = true
	shader.shader = load("res://shaders/eyepiece.gdshader")
	overlay.material = shader
	add_child(overlay)

func setup(raid, settings = null):
	r = raid
	player = r.player
	arms = r.arms
	vital = r.vitals
	prefs = PREF.new() if settings == null else settings
	opts = prefs.data
	notes.clear()
	show_until = 0.0
	overlay.visible = true
	align_view()

func align_view():
	super()
	if not overlay: return
	overlay.position = viewport_box.position
	overlay.size = canvas
	shader.set_shader_parameter("ratio", canvas.x / canvas.y)

func unbind():
	r = null
	player = null
	vital = null
	arms = null
	notes.clear()
	hide()

func update_display(dt, fps0 = 0.0):
	if not visible or not is_instance_valid(r): return
	time += dt
	clock_fx += dt
	actual_fps = fps0
	for i in range(notes.size() - 1, -1, -1):
		notes[i][2] -= dt
		if notes[i][2] <= 0.0: notes.remove_at(i)
	queue_redraw()

func notice(txt, urgent = false):
	for n in notes:
		if n[0] == txt:
			n[2] = 2.9
			return
	notes.append([txt, urgent, 2.9])
	if notes.size() > 3: notes.pop_front()

func list_exits():
	if r: show_until = r.elapsed + 6.0

func face_player(): return Vector2(player.position.x, player.position.z)

func compass():
	var f = - player.eye.global_basis.z
	compass_pi = atan2(f.x, - f.z)
	var degree = rad_to_deg(compass_pi)
	var yaw = posmod(roundi(degree), 360)
	var y = viewport_box.position.y + 14.0
	var angle = 3
	var x0 = center.x
	for k in range(roundi(degree / angle) - 24, roundi(degree / angle) + 25):
		var dir = posmod(k * angle, 360)
		var dx = (k * angle - degree) * 6.36
		if absf(dx) < 31.0: continue
		var x = roundf(x0 + dx)
		var a = 1.0 - smoothstep(269.0, 450.0, absf(dx))
		var major = (dir % 15) == 0
		var named = (dir % 45) == 0
		var h = 11.0 if named else (7.0 if major else 3.0)
		var color = HI if major else PAPER
		solid(x - 1, y, 3.0, h + 1.0, shade(Color.BLACK, 0.47 * a))
		solid(x, y, 1.4, h, shade(color, a * 0.93))
		if major and absf(dx) > 43.0:
			t(x - 29, y + 13, DIRECTIONS[int(dir / 45)] if named else str(dir), 19 if named else 16, shade(color, a * (0.91 if named else 0.8)), SEMI if named else MONO, 58, MID, a > 0.25)
	solid(x0 - 32.0, y + 1.0, 64.0, 39.0, shade(INK, 0.62))
	label(Rect2(x0 - 30, y, 60, 38), "%03d" % yaw, 24, HI, MONO, MID, true)
	solid(x0 - 10, y + 38.0, 20.0, 2.1, AMBER)
	if r.waypoint != null and opts.markers:
		var v = r.waypoint - face_player()
		var a = wrapf(atan2(v.x, - v.y) - compass_pi, - PI, PI)
		var w = clampf(rad_to_deg(a) * 6.36, -456, 456)
		var x = x0 + w
		var high = y + 54.0
		if absf(w) >= 455.0:
			glyph("next" if w > 0 else "prev", x, high, 20, AMBER)
		else:
			poly([0, -8, 7, 0, 0, 8, -7, 0], shade(INK, 0.7), Vector2(x, high), 1.4)
			poly([0, -8, 7, 0, 0, 8, -7, 0], AMBER, Vector2(x, high))
		t(x - 55, high + 10, "%d м" % roundi(v.length()), 17, HI, SEMI, 110, MID, true)

func reticle():
	var x = center.x
	var y = center.y
	if arms.scoped:
		var pupil = 0.296 * canvas.y
		var c = Color(0.014, 0.012, 0.009, 0.96)
		draw_arc(center, pupil - 1.0, 0.0, TAU, 140, Color(0, 0, 0, 0.86), 5.0, true)
		draw_arc(center, pupil + 4.0, 0.0, TAU, 140, shade(INK, 0.75), 2.0, true)
		var tick = pupil * 0.047
		for i in 4:
			var u = Vector2.RIGHT.rotated(PI * 0.5 * i)
			var v = u.orthogonal()
			draw_line(center + u * 4.0, center + u * pupil, c, 1.67, true)
			if i != 3: draw_line(center + u * pupil * 0.64, center + u * pupil, c, 4.2, true)
			for j in range(1, 14):
				var m = center + u * (tick * j)
				var h = (9.5 if j % 5 == 0 else 4.6)
				draw_line(m - v * h, m + v * h, c, 1.6, true)
			if i == 1:
				for j in [5, 10]:
					t(x + 13.0, y + tick * j - 8, str(j), 13, c, MONO)
		line(x - 6, y, x + 6, y, Color("ef3321"), 1.8)
		line(x, y - 6, x, y + 6, Color("ef3321"), 1.8)
		draw_circle(center, 2.7, Color("ff684a"), true, -1, true)
		t(x + pupil * 0.41, y + pupil * 0.55, "4×", 16, shade(c, 0.75), MONO)
	elif player.aiming > 0.73 and not arms.busy and arms.last_key in ["k74", "kedr"]:
		var a = smoothstep(0.73, 0.95, player.aiming)
		var dot = Color("ff3626")
		draw_circle(center, 10.0, shade(dot, a * 0.14), true, -1, true)
		draw_circle(center, 5.0, shade(dot, a * 0.39), true, -1, true)
		draw_circle(center, 2.64, shade(dot, a), true, -1, true)
		draw_circle(center, 1.4, shade(Color("ffb67f"), a), true, -1, true)
	elif player.aiming < 0.22 and r.job == "" and not player.running and not arms.busy and not player.deep:
		draw_circle(center, 3.15, Color(0, 0, 0, 0.54), true, -1, true)
		draw_circle(center, 2.06, shade(HI, 0.92), true, -1, true)
	if opts.hits and (arms.hit_phase > 0.0 or arms.kill_phase > 0.0):
		var k = arms.kill_phase > 0.0
		var alpha = clampf(maxf(arms.hit_phase * 14.0, arms.kill_phase * 6.0), 0.0, 1.0)
		for i in range(4):
			var d = Vector2(1.0, 1.0).normalized().rotated(i * PI * 0.5)
			var a = center + d * (14.0 + (1.0 - alpha) * 9.0)
			draw_line(a, a + d * 9, shade(Color.BLACK, alpha * 0.55), 4.0, true)
			draw_line(a, a + d * 9, shade(Color("f29164") if k else HI, alpha), 2.0, true)
	if vital.direction_time > 0.0:
		var angle = vital.angle - PI * 0.5
		var color = shade(BAD, clampf(vital.direction_time * 1.6, 0.0, 1.0))
		draw_arc(center, 144.0, angle - 0.34, angle + 0.34, 26, shade(Color.BLACK, color.a * 0.52), 7.5, true)
		draw_arc(center, 142.0, angle - 0.32, angle + 0.32, 26, color, 4.4, true)
		var u = Vector2.RIGHT.rotated(angle)
		draw_colored_polygon(PackedVector2Array([center + u * 161, center + u * 148 + u.orthogonal() * 7, center + u * 148 - u.orthogonal() * 7]), color)

func interaction():
	var fkey = prefs.label("interact")
	var a = center + Vector2(0, 69)
	if r.close_exit != "":
		var def = r.EXITS[r.close_exit]
		var left = r.until_exit(r.close_exit)
		var name0 = def.name
		var b = Rect2(center.x - 264, viewport_box.position.y + 133, 528, 87)
		draw_rect(b, Color("0c1212ce"))
		solid(b.position.x, b.position.y, b.size.x, 2, AMBER if left > 0 else COOL)
		t(b.position.x, b.position.y + 9, name0, 23, HI, SEMI, b.size.x, MID)
		var txt = "До прибытия катера    " + clock(left) if left > 0 else "Эвакуация    %.1f с" % maxf(0.0, r.EXIT_SECONDS - r.exit_hold)
		t(b.position.x, b.position.y + 41, txt, 21, AMBER if left > 0 else COOL, SEMI, b.size.x, MID)
		if left <= 0.0: meter(b.position.x, b.end.y - 4, b.size.x, 4, r.exit_hold / r.EXIT_SECONDS, COOL)
	if r.job != "" or arms.busy:
		var title = r.job_text if r.job != "" else ("Перезарядка" if arms.job == "reload" else "Смена оружия")
		var progress = r.progress() if r.job != "" else arms.progress()
		var w = clampf(tw(title, 20, SEMI) + 40.0, 222.0, 530.0)
		solid(a.x - w * 0.5, a.y, w, 45, shade(INK, 0.74))
		label(Rect2(a.x - w * 0.5, a.y, w, 42), title, 20, HI, SEMI)
		meter(a.x - w * 0.5, a.y + 44, w, 3.5, progress, AMBER)
	elif not r.look_target.is_empty() and player.aiming < 0.53:
		var obj = r.look_target
		var text = r.focus_text(obj)
		var w = maxf(174, tw(text, 22, SEMI) + 85 + tw(fkey, 19, MONO) - 14)
		var top = a.y - 16
		solid(a.x - w * 0.5, top, w, 49, shade(INK, 0.77))
		var end = keycap(a.x - w * 0.5 + 9, top + 8, fkey, 33.0, HI)
		t(end + 14, top + 9, text, 22, HI, SEMI)
		if obj.type != "door": t(center.x - 260, top + 53, obj.get("name", "Контейнер"), 19, HI, UI, 520, MID, true)
	elif arms.obstruction > 0.36 and not arms.gun.is_empty():
		glyph("close", a.x, a.y - 39, 18, BAD)

func vital_strip(left, bottom):
	var x = left + 74
	var y = bottom - 197
	var alpha = 0.66 if vital.health > 85.0 else 0.83
	gradient_glow(Vector2(x, y + 64), 152.0, shade(Color.BLACK, 0.5), 13)
	doll(Vector2(x, y), 130.0, vital.damage, shade(HI, alpha))
	t(x - 36, y + 137, str(ceili(vital.health)), 23, HI if vital.health > 33 else BAD, MONO, 72, MID, true)
	var pos = y + 14
	var details = []
	if vital.bleeding > 0.0: details.append(["water", BAD, prefs.label("bandage") + "  Кровотечение"])
	if vital.stim > 0.0: details.append(["cross", COOL, clock(vital.stim)])
	if vital.energy < 25.0: details.append(["energy", YELLOW, str(ceili(vital.energy))])
	if vital.water < 25.0: details.append(["water", Color("86beed"), str(ceili(vital.water))])
	if r.profile.mass() > 38.0: details.append(["mass", YELLOW, "%.1f кг" % player.weight])
	for a in details:
		glyph(a[0], x + 53, pos, 22, a[1])
		t(x + 73, pos - 13, a[2], 18, a[1], SEMI, -1, LEFT, true)
		pos += 28
	var w = 380.0
	var y0 = bottom - 49.0
	var x0 = (center.x - left) / ui_scale - w * 0.5 + left
	var stamina = player.breath if player.aiming > 0.5 else player.stamina
	var tint = HI if stamina > 23 else BAD
	solid(x0 - 2, y0 - 2, w + 4, 9, shade(INK, 0.5))
	meter(x0, y0, w, 5, stamina * 0.01, shade(tint, 0.85), shade(LINE, 0.67))
	solid(x0 + w * 0.5 - 3, y0, 6, 5, shade(INK, 0.88))
	if player.crouched: t(x0, y0 - 33, "Присяд", 18, HI, SEMI, -1, LEFT, true)
	if player.aiming > 0.62 or stamina < 98.0: glyph("energy", x0 + w + 19, y0 + 2, 20, tint)

func magazine(right, bottom):
	if arms.gun.is_empty():
		t(right - 279, bottom - 73, "Без оружия", 21, HI, UI, 230, END, true)
		return
	var x = right - 255
	var y = bottom - 143
	var clip = arms.gun.rounds
	var color = HI if clip > ceil(arms.spec.capacity * 0.19) else YELLOW if clip > 0 else BAD
	fade(Rect2(x - 82, y, 302, 105), shade(INK, 0.0), shade(INK, 0.42))
	t(x, y + 7, arms.spec.short, 20, PAPER, SEMI, 198, END, true)
	t(x + 35, y + 34, "%02d" % clip, 44, color, COND, 88, END, true)
	t(x + 127, y + 55, "/ %d" % arms.reserve(), 21, HI, MONO, 75, LEFT, true)
	glyph("bullet" if arms.gun.fire else "target", x + 47, y + 70, 24, HI)
	if clip == 0 and arms.reserve() > 0 and not arms.busy: t(x - 95, y - 31, prefs.label("reload") + "   Перезарядить", 19, YELLOW, SEMI, 293, END, true)

func extract_list():
	var x = viewport_box.end.x - 64
	var y = viewport_box.position.y + 38
	var left = r.LIMIT - r.elapsed
	var opened = show_until > r.elapsed or (r.intro > 0.0 and opts.hints) or (r.called and r.until_exit("boat") > -6.)
	if left < 185.0 or opened or opts.hints:
		t(x - 124, y, clock(left), 25, BAD if left < 185.0 else shade(HI, 0.89), MONO, 124, END, true)
	if not opened: return
	y += 51.0
	for id in r.exits():
		var exit = r.EXITS[id]
		var remain = r.until_exit(id)
		var txt = exit.name + "    " + ("%d м" % roundi(r.exit_distance(id)))
		var c = COOL if remain <= 0 else PAPER
		fade(Rect2(x - 386, y, 397, 53), shade(INK, 0.0), shade(INK, 0.64))
		t(x - 345, y + 10, txt, 21, c, SEMI, 345, END, true)
		y += 49
		if remain > 0.0:
			var status = ("Катер в пути  " if remain < r.HARBOR.CROSSING else "До прибытия  ") if id == "boat" else "До открытия  "
			t(x - 302, y, status + clock(remain), 17, PAPER, SEMI, 302, END, true)
			y += 25

func intro_help():
	if r.intro <= 0.0 or not opts.hints or player.aiming > 0.28: return
	var x = viewport_box.position.x + 63
	var y = viewport_box.position.y + 154.0
	var a = clampf(minf(r.intro, 6.4 - r.intro) * 2.9, 0.0, 1.0)
	var area = r.start_data.area
	var q = r.profile.selected_task()
	fade(Rect2(x - 12, y - 16, 480, 145), shade(INK, 0.54 * a), shade(INK, 0.0))
	t(x, y, "КЛЮЧИ   /   " + r.start_data.name.to_upper(), 16, shade(PAPER, a), MONO)
	t(x, y + 19, area, 32, shade(HI, a), SEMI)
	var txt = prefs.label("map") + "   Карта      " + prefs.label("objectives") + "   Поручения      " + prefs.label("time") + "   Выходы"
	t(x, y + 77, txt, 19, shade(HI, a), UI)
	if r.start_index == r.LAKE_START:
		t(x, y + 117, "◇  Вызовите катер по рации на острове", 20, shade(YELLOW, a), SEMI, -1, LEFT, a > 0.5)
	elif not q.is_empty():
		t(x, y + 117, "◇  " + q.title + "  ·  " + q.area, 20, shade(YELLOW, a), SEMI, -1, LEFT, a > 0.5)

func _draw():
	if not is_instance_valid(r) or not player: return
	var s = viewport_box.position
	var e = viewport_box.end
	opts = prefs.data
	ui_scale = float(opts.hud_scale) * 0.01
	shader.set_shader_parameter("optic", arms.scoped)
	shader.set_shader_parameter("impact", vital.pain)
	shader.set_shader_parameter("strain", clampf((52.0 - vital.health) / 46.0, 0.0, 1.0))
	shader.set_shader_parameter("moisture", player.wetness)
	shader.set_shader_parameter("plunge", float(player.deep))
	shader.set_shader_parameter("now", r.elapsed)
	fade(Rect2(s, Vector2(canvas.x, 101)), Color(0, 0, 0, 0.52), Color(0, 0, 0, 0), true)
	if opts.compass: compass()
	reticle()
	interaction()
	extract_list()
	intro_help()
	if opts.fps: t(s.x + 33, s.y + 31, "%d FPS" % roundi(actual_fps), 18, PAPER, MONO, -1, LEFT, true)
	draw_set_transform(Vector2(s.x, e.y) * (1.0 - ui_scale), 0.0, Vector2.ONE * ui_scale)
	vital_strip(s.x, e.y)
	draw_set_transform(e * (1.0 - ui_scale), 0.0, Vector2.ONE * ui_scale)
	magazine(e.x, e.y)
	draw_set_transform(Vector2.ZERO, 0.0)
	var y = e.y - 174
	for j in range(notes.size() - 1, -1, -1):
		var n = notes[j]
		var a = clampf(n[2] * 2.0, 0.0, 1.0)
		var col = BAD if n[1] else HI
		var w = tw(n[0], 21, SEMI) + 46
		solid(center.x - w * 0.5, y, w, 42, shade(INK, a * 0.66))
		label(Rect2(center.x - w * 0.5, y, w, 42), n[0], 21, shade(col, a))
		y -= 45
