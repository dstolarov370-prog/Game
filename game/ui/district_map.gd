extends "res://ui/locker.gd"
const MAP_RECT = Rect2(48, 128, 1180, 826)
const MAP_BOUNDS = Vector2(640, 448)
const SMALL = ["stop", "tower", "hunting", "shed", "relay", "pier"]
const HIDDEN = ["east", "west", "boat"]
var chart_focus = Vector2.ZERO
var chart_scale = 1.0
var pin = null
var panning = false
var pan_from = Vector2.ZERO
var pan_origin = Vector2.ZERO
var pan_distance = 0.0
var tracked_req = false
var map_hover = ""
var area_keys = {}
var note_pos = null
var note_text = ""
var show_grid = true
var show_names = true

func target_for(q):
	if q.is_empty(): return null
	if p.amount(q.key) > 0:
		return RAID.EXITS[RAID.STARTS[spawn_index].exit].pos
	return pad_pos(q.pad)

func pad_pos(key):
	if key == "island": return Vector2(-161.0, -142.0)
	var pad = pads.get(key, {})
	return Vector2(pad.x, pad.z) if not pad.is_empty() else null

func zoom_unit(): return MAP_RECT.size.x / (MAP_BOUNDS.x * 2.0) * chart_scale

func to_screen(v): return MAP_RECT.get_center() + (v - chart_focus) * zoom_unit()

func from_screen(v): return chart_focus + (v - MAP_RECT.get_center()) / zoom_unit()

func guard_chart():
	var m = MAP_BOUNDS * (1.0 - 1.0 / chart_scale)
	chart_focus = chart_focus.clamp(- m, m)

func zoom_chart(v, at):
	var world = from_screen(at)
	chart_scale = clampf(chart_scale * (1.46 if v < 0 else 1.0 / 1.46), 1.0, 5.4)
	chart_focus = world - (at - MAP_RECT.get_center()) / zoom_unit()
	guard_chart()

func map_mark(pos):
	if p.in_raid: r.place_marker(pos)
	else: pin = pos
	tap("radio", 0.32)
	queue_redraw()

func pan_chart():
	pan_distance = maxf(pan_distance, ptr.distance_to(pan_from))
	chart_focus = pan_origin - (ptr - pan_from) / zoom_unit()
	guard_chart()

func chart_key(kind, key):
	match kind:
		"start":
			spawn_index = int(key)
			pin = null
		"weather": sky_index = int(key)
		"recenter":
			chart_focus = Vector2.ZERO
			chart_scale = 1.0
		"zoom": zoom_chart(-1 if key == "plus" else 1, MAP_RECT.get_center())
		"centreme":
			chart_scale = 2.6
			chart_focus = here()
			guard_chart()
		"exit": map_mark(RAID.EXITS[key].pos)
		"pad": map_mark(pad_pos(key))
		"names": show_names = not show_names
		"grid": show_grid = not show_grid
		"qmark": map_mark(target_for(p.selected_task()))
		"beacon": map_mark(r.lake_target() if p.in_raid else RAID.HARBOR.TRANSMITTER)
		"entry":
			if p.ready_weapon() and not p.read_only: app.begin(spawn_index, WEATHER[sky_index])
			else: nav("inventory")
		"focus": focused = key
		"track":
			if p.select_task(focused):
				pin = null
				if p.in_raid: r.seed_marker()
				notice("На компасе отмечено поручение «" + p.selected_task().title + "»")
				tap("radio", 0.37)
			else: notice(p.last_error, true)
		"notes_map":
			var pt = target_for(db.quests[focused])
			nav("plan")
			if pt != null:
				chart_scale = 2.14
				chart_focus = pt
				guard_chart()
				map_mark(pt)

func here():
	if p.in_raid: return Vector2(r.player.position.x, r.player.position.z)
	return RAID.STARTS[spawn_index].pos

func mist_label(at, text, c = HI):
	var n = tw(text, 19, SEMI)
	var x = clampf(at.x - n * 0.5 - 5, MAP_RECT.position.x + 4, MAP_RECT.end.x - n - 12)
	var y = at.y + 14
	if y + 25.0 > MAP_RECT.end.y: y = at.y - 41.0
	if y < MAP_RECT.position.y + 1 or y > MAP_RECT.end.y - 29: return
	t(x + 5.0, y, text, 19, c, SEMI, n + 5.0, LEFT, true)

func chart_symbols():
	var rect = MAP_RECT
	var inside = rect.grow(-17.0)
	var q = p.selected_task()
	var destination = target_for(q)
	var chosen = here()
	var ex = r.exits() if p.in_raid else [RAID.STARTS[spawn_index].exit, "boat"]
	var lake = spawn_index == RAID.LAKE_START or (p.in_raid and r.called)
	if lake: destination = r.lake_target() if p.in_raid else RAID.HARBOR.TRANSMITTER
	var goal = r.waypoint if p.in_raid else (pin if pin != null else destination)
	var naming = show_names
	if naming:
		var all_pads = pads.keys()
		all_pads.append("island")
		for key in all_pads:
			if key in HIDDEN or (chart_scale < 1.25 and key in SMALL): continue
			var at = to_screen(pad_pos(key))
			if not inside.has_point(at): continue
			var selected = key == "island" if lake else not q.is_empty() and q.pad == key
			var title = pads[key].title if key != "island" else "Остров"
			if key == "island" and lake:
				title = "Рация · 03"
				at = to_screen(RAID.HARBOR.TRANSMITTER)
			if key == "motel": title = "Мотель"
			if key == "checkpoint": title = "КПП «Юг»"
			var action = "beacon" if key == "island" and lake else "pad/" + key
			var hover = mark(action, Rect2(at - Vector2(32, 21), Vector2(64, 57)))
			if hover: draw_circle(at, 24.0, shade(HI, 0.16))
			var c = YELLOW if selected or hover else (Color("b8c0b5") if key in SMALL else PAPER)
			mist_label(at + Vector2(0, 13 if selected else 0), title, c)
			if selected:
				draw_arc(at, 24.0, 0.0, TAU, 44, shade(AMBER, 0.78), 1.6, true)
				draw_circle(at, 18.0, Color("171b19ee"), true, -1, true)
				glyph("task", at.x, at.y, 22, AMBER)
			else:
				draw_circle(at, 5.4, Color("101414"), true, -1, true)
				draw_circle(at, 3.0, shade(c, 0.86), true, -1, true)
	if p.in_raid and r.until_exit("boat") < RAID.HARBOR.CROSSING and r.until_exit("boat") > 0.:
		var ship = r.harbor.hull_body.position
		var buoy = to_screen(Vector2(ship.x,ship.z))
		if inside.has_point(buoy) and buoy.distance_to(to_screen(RAID.EXITS.boat.pos)) > 32.:
			draw_circle(buoy,12.,Color("131919"))
			draw_arc(buoy,12.,0.,TAU,28,COOL,1.5,true)
			draw_colored_polygon(PackedVector2Array([buoy+Vector2(-5,-6),buoy+Vector2(5,-6),buoy+Vector2(5,2),buoy+Vector2(0,8),buoy+Vector2(-5,2)]),COOL)
	for id in ex:
		var def = RAID.EXITS[id]
		var pos = to_screen(def.pos)
		if not inside.has_point(pos): continue
		var open = r.until_exit(id) <= .0 if p.in_raid else def.open <= .0
		var b = Rect2(pos - Vector2(18, 18), Vector2(36, 36))
		var hot = mark("exit/" + id, b.grow(5.0))
		var fg = COOL if open else PAPER
		draw_rect(b, Color("162921e8") if open else Color("1c2226eb"))
		stroke(b, fg, 1.8 if not hot else 3.0)
		glyph("exit" if open else "lock", pos.x, pos.y, 23, fg)
		if id in ["east", "west"]: mist_label(pos + Vector2(-51 if id == "east" else 54, -57), def.name, fg)
		if id == "boat": mist_label(pos + Vector2(-11, 6), "Причал", fg)
	if not p.in_raid:
		for i in RAID.STARTS.size():
			var start = RAID.STARTS[i]
			var pos = to_screen(start.pos)
			if not inside.has_point(pos): continue
			var hot = mark("start/" + str(i), Rect2(pos - Vector2(23, 23), Vector2(46, 46)))
			var c = HI if i == spawn_index else PAPER
			draw_circle(pos, 18.0, AMBER if i == spawn_index else INK, true, -1, true)
			draw_arc(pos, 18.0, 0.0, TAU, 28, c if hot or i != spawn_index else AMBER, 1.8, true)
			label(Rect2(pos - Vector2(19.0, 18.0), Vector2(38, 36)), "АБВГ"[i], 19, INK if i == spawn_index else c, SEMI)
			if i == spawn_index: draw_arc(pos, 22.0 + fposmod(time, 1.66) * 10.0, 0.0, TAU, 40, shade(AMBER, 1.0 - fposmod(time, 1.66) / 1.66), 1.8, true)
	else:
		var pos = to_screen(chosen)
		if inside.has_point(pos):
			var f = - r.player.global_basis.z
			var dir = Vector2(f.x, f.z).normalized()
			var side = dir.rotated(PI * 0.5)
			var aim = PackedVector2Array([pos + dir * 20.0, pos - dir * 10.0 + side * 12.0, pos - dir * 5.0, pos - dir * 10.0 - side * 12.0])
			draw_circle(pos, 22.0, Color("14302bda"))
			draw_arc(pos, 23.0, 0.0, TAU, 42, HI, 1.65, true)
			draw_colored_polygon(aim, HI)
			draw_arc(pos, 30.0 + fposmod(time, 1.0) * 9, 0.0, TAU, 42, shade(HI, 0.58 * (1.0 - fposmod(time, 1.0))), 1.5, true)
	if goal != null:
		var target = to_screen(goal)
		var pos = target.clamp(inside.position, inside.end)
		var b = Rect2(pos - Vector2(12, 12), Vector2(24, 24))
		draw_arc(pos, 26.0, 0.0, TAU, 36, shade(AMBER, 0.7), 2.0, true)
		notch(b.grow(9), YELLOW, 9.0, 2.0)
		if not target.is_equal_approx(pos):
			var dir = (target - pos).normalized()
			draw_colored_polygon(PackedVector2Array([pos + dir * 11.0, pos - dir * 9.0 + dir.orthogonal() * 8.0, pos - dir * 9.0 - dir.orthogonal() * 8.0]), YELLOW)
		elif goal != destination and not goal in [RAID.EXITS[ex[0]].pos, RAID.EXITS.boat.pos]:
			draw_circle(pos, 15.0, Color("302315df"), true, -1, true)
			glyph("pin", pos.x, pos.y, 22, AMBER)

func draw_chart():
	var rect = MAP_RECT
	var media = tex("atlas.webp")
	draw_rect(rect, INK)
	if media:
		var axes = MAP_BOUNDS * 2.0
		var src = Rect2((chart_focus + MAP_BOUNDS - MAP_BOUNDS / chart_scale) * 2.0, axes * 2.0 / chart_scale)
		draw_texture_rect_region(media, rect, src, Color("e4e9e6"), false, true)
	mark("chart", rect)
	var corner = rect.position
	var end = rect.end
	if show_grid:
		for i in 10:
			var wx = (i - 5) * 128
			var x = to_screen(Vector2(wx, 0.0)).x
			if x >= corner.x and x <= end.x: line(x, corner.y, x, end.y, Color("151e20aa"), 1.0)
			var x0 = x + 64.0 * zoom_unit()
			if x0 > corner.x + 8 and x0 <= end.x - 10:
				t(x0 - 12, corner.y - 33, "АБВГДЕЖЗИК" [i], 16, MUTED, MONO)
		for j in 7:
			var wz = j * 128 - 448
			var y = to_screen(Vector2(0.0, wz)).y
			if y >= corner.y and y <= end.y:
				line(corner.x, y, end.x, y, Color("151e20aa"), 1.0)
				for ix in 10:
					var x = to_screen(Vector2(ix * 128 - 640, wz)).x
					if rect.grow(-8).has_point(Vector2(x, y)):
						line(x - 5, y, x + 5, y, Color("10171dd4"), 2.0)
						line(x, y - 5, x, y + 5, Color("10171dd4"), 2.0)
			var y0 = y + 64.0 * zoom_unit()
			if y0 > corner.y + 4 and y0 < end.y - 4: t(corner.x - 30, y0 - 12, str(j + 1), 17, MUTED, MONO)
	chart_symbols()
	stroke(rect, Color("555f57"), 1.65)
	notch(rect, PAPER, 14.0, 2.0)
	var n = chart_scale > 3.4
	var dist = 50 if n else 100
	var width = dist * zoom_unit()
	solid(corner.x + 17, end.y - 56, width + 47, 41, Color("0e1314cc"))
	t(corner.x + 31, end.y - 53, "%d м" % dist, 17, HI, MONO)
	solid(corner.x + 32, end.y - 27, width, 3, PAPER)
	line(corner.x + 32, end.y - 34, corner.x + 32, end.y - 26, PAPER, 2)
	line(corner.x + 32 + width, end.y - 34, corner.x + 32 + width, end.y - 26, PAPER, 2)
	for j in range(4):
		var rect0 = Rect2(end.x - 65, corner.y + 17 + 54 * j, 48, 47)
		button(["zoom/plus", "zoom/minus", "centreme", "recenter"][j], rect0, ["+", "−", "", "1×"][j], 5, "", true, 22)
		if j == 2: glyph("target", rect0.get_center().x, rect0.get_center().y, 23, HI)
	for j in 2:
		var active = show_grid if j == 0 else show_names
		var btn = Rect2(end.x - 302 + j * 144, end.y - 57, 139, 42)
		button("grid" if j == 0 else "names", btn, "Сетка" if j == 0 else "Места", 6 if active else 5, "yes" if active else "", true, 17)
	if MAP_RECT.has_point(ptr) and hovered == "chart" and not panning:
		var world = from_screen(ptr)
		var x = clampf(ptr.x + 22, corner.x + 14, end.x - 165)
		var y = clampf(ptr.y + 15, corner.y + 2, end.y - 45)
		var zone = Vector2i((world + MAP_BOUNDS) / 128.0)
		var sector = "АБВГДЕЖЗИК" [clampi(zone.x, 0, 9)] + str(clampi(zone.y + 1, 1, 7))
		var text = "%s  ·  %d м" % [sector, roundi(world.distance_to(here()))]
		solid(x, y, 145, 35, shade(INK, 0.8))
		label(Rect2(x, y, 145, 35), text, 17, PAPER, MONO)

func exit_rows(x, y, width):
	t(x, y, "ЭВАКУАЦИЯ", 18, MUTED, MONO)
	t(x + 249, y, "Удержание 8 с", 18, MUTED, UI, width - 249, END)
	var at = y + 38.0
	var list = r.exits() if p.in_raid else [RAID.STARTS[spawn_index].exit, "boat"]
	for id in list:
		var def = RAID.EXITS[id]
		var dist = def.pos.distance_to(here())
		var left = r.until_exit(id) if p.in_raid else def.open
		var b = Rect2(x, at, width, 71)
		var hot = mark("exit/" + id, b)
		var c = COOL if left <= 0 else MUTED
		draw_rect(b, shade(c, 0.135 if hot else 0.042))
		glyph("exit" if left <= 0 else "lock", x + 29, at + 35, 25, c)
		t(x + 57, at + 7, def.name, 21, HI, SEMI)
		t(x + 58, at + 36, "Открыто" if left <= 0 else ("Откроется через " + clock(left) if p.in_raid else "Через 10 минут или по рации"), 18, c, UI)
		t(x + width - 148, at + 20, "%d м" % roundi(dist), 19, HI, MONO, 127, END)
		at += 78

func plan():
	deck(0.954)
	draw_chart()
	solid(1259, 116, 1, 843, LINE)
	var x = 1294
	var w = 565
	var q = p.selected_task()
	if p.in_raid:
		var goal = r.waypoint
		topic(x, 120, w, "Ключи", clock(RAID.LIMIT - r.elapsed))
		var loc = here()
		var address = Vector2i(((loc + MAP_BOUNDS) / 128.0).floor())
		var zone = "АБВГДЕЖЗИК" [clampi(address.x, 0, 9)] + str(clampi(address.y + 1, 1, 7))
		metric(x, 203, w, "pin", "Позиция", zone)
		metric(x, 265, w, "target", "До отметки", "%d м" % roundi(goal.distance_to(loc)) if goal != null else "—")
		exit_rows(x, 363, w)
		var lake = spawn_index == RAID.LAKE_START or r.called
		t(x, 612, "ПЕРЕПРАВА   /   03" if lake else "ПОРУЧЕНИЕ", 18, AMBER, MONO)
		if lake:
			var early = r.lake_target() == RAID.HARBOR.TRANSMITTER
			var title = "Сигнал с острова" if early else ("Катер на месте" if r.has_signaled else "На причал")
			var hint = "Найдите рацию под мигающей антенной на острове. Вызовите катер и уйдите на нём, чтобы получить ещё 3 200 ₽." if early else "Со стороны озера подплывите к жёлтому трапу. Поднимитесь на настил, укройтесь за ящиками и дождитесь эвакуации."
			t(x, 657, title, 27, HI, SEMI)
			paragraph(x, 710, w, hint, 21, PAPER, UI, 30)
			button("beacon", Rect2(x, 882, 264, 57), "Где рация" if early else "Где трап", 6, "pin")
		elif not q.is_empty():
			t(x, 657, q.title, 27, HI, SEMI)
			paragraph(x, 710, w, q.hint, 21, PAPER, UI, 30)
			button("qmark", Rect2(x, 882, 264, 57), "Показать цель", 6, "pin")
		else: t(x, 657, "Поручения выполнены", 24, HI)
		button("nav/journal", Rect2(x + 282, 882, 271, 57), "Поручения", 0, "task")
	else:
		t(x, 113, "КЛЮЧИ", 38, HI, TITLE)
		t(x + 211, 131, "1,15 км²   /   25 минут", 19, MUTED, MONO, w - 211, END)
		t(x, 197, "ТОЧКА ВХОДА", 18, MUTED, MONO)
		for i in RAID.STARTS.size():
			var d = RAID.STARTS[i]
			var rect = Rect2(x, 222 + i * 58, w, 54)
			var hot = mark("start/%d" % i, rect)
			var current = i == spawn_index
			var tint = AMBER if current else MUTED
			draw_rect(rect, shade(tint, 0.143 if current or hot else 0.057))
			stroke(rect, shade(tint, 0.77 if current else 0.21))
			var at = rect.position
			draw_circle(at + Vector2(32, 27), 17.5, tint, true, -1, true)
			label(Rect2(at.x + 12, at.y + 6, 40, 40), "АБВГ"[i], 18, INK, SEMI)
			t(x + 67, at.y + 3, d.name, 20, HI, SEMI)
			t(x + 67, at.y + 27, d.area, 17, PAPER)
			if current: glyph("yes", x + w - 36, at.y + 27, 24, AMBER)
		t(x, 459, "ОБСТАНОВКА", 18, MUTED, MONO)
		t(x + 301, 459, HOUR[sky_index], 18, MUTED, MONO, w - 301, END)
		for i in 3: button("weather/%d" % i, Rect2(x + i * 191, 495, 182, 53), FORECAST[i], 6 if i == sky_index else 5, "yes" if i == sky_index else "", true, 20)
		exit_rows(x, 586, w)
		solid(x, 796, w, 1, LINE)
		t(x, 818, "ДОПОЛНИТЕЛЬНЫЙ МАРШРУТ" if spawn_index == RAID.LAKE_START else "ПОРУЧЕНИЕ", 17, AMBER, MONO)
		if spawn_index == RAID.LAKE_START:
			t(x, 855, "Сигнал с острова", 23, HI, SEMI)
			t(x, 896, "Рация → причал   •   +3 200 ₽", 18, PAPER, UI)
		elif not q.is_empty():
			t(x, 855, q.title, 23, HI, SEMI)
			t(x, 896, q.area + "    •    +" + money(q.reward), 18, PAPER, UI)
		else: t(x, 855, "Свободный выход", 23, HI, SEMI)
		button("nav/journal", Rect2(x + 363, 850, 202, 54), "Поручения", 5, "task")
	bar()
	var edge = key_legend(50, 1020, "Esc", "Назад")
	edge = key_legend(edge, 1020, "ЛКМ", "Метка / сдвиг")
	edge = key_legend(edge, 1020, "ПКМ", "Снять")
	key_legend(edge, 1020, "Колесо", "Масштаб")
	if not p.in_raid:
		glyph("mass", 1147, 1036, 25, MUTED)
		t(1170, 1023, "%.1f кг" % p.mass(), 21, HI, SEMI)
		button("nav/inventory", Rect2(1280, 1005, 224, 60), "Снаряжение", 0, "bag")
		button("entry", Rect2(1522, 1005, 338, 60), "НАЧАТЬ РЕЙД" if p.ready_weapon() else "ВЗЯТЬ ОРУЖИЕ", 1, "arrow", not p.read_only)
	else: button("resume", Rect2(1522, 1005, 338, 60), "ПРОДОЛЖИТЬ", 1, "arrow")

func mission_progress(q):
	if q.id in p.done: return "Выполнено"
	if p.amount(q.key) > 0: return "Вынесите из района" if p.in_raid else "Возьмите на выход"
	return "Найти и вынести"

func journal():
	deck(0.929)
	var x = 55
	topic(x, 117, 544, "Поручения", "%02d / %02d" % [p.done.size(), db.tasks.size()])
	for i in db.tasks.size():
		var q = db.tasks[i]
		var b = Rect2(x, 187 + i * 111, 544, 99)
		var hot = mark("focus/" + q.id, b)
		var active = focused == q.id
		var done = q.id in p.done
		var target = p.tracked == q.id
		var color = COOL if done else AMBER if target else MUTED
		var sel = AMBER if active else color
		draw_rect(b, shade(INK, 0.69))
		fade(b, shade(sel, 0.139 if active or hot else 0.052), shade(sel, 0.044))
		stroke(b, shade(sel, 0.73 if active else 0.16), 1.52)
		if active: solid(x, b.position.y, 4, b.size.y, sel)
		t(x + 26, b.position.y + 27, "%02d" % (i + 1), 25, color, MONO)
		t(x + 99, b.position.y + 15, q.title, 23, HI if not done else MUTED, SEMI)
		t(x + 99, b.position.y + 52, q.area, 19, MUTED)
		glyph("yes" if done else ("pin" if target else "next"), b.end.x - 41, b.get_center().y, 26, color)
	solid(638, 115, 1, 843, LINE)
	var q = db.quests.get(focused, db.tasks[0])
	var done = q.id in p.done
	var active = p.tracked == q.id
	var title = "ПОРУЧЕНИЕ %02d     /     " % (db.tasks.find(q) + 1)
	title += "ЗАКРЫТО" if done else ("НА КОМПАСЕ" if active else "ДОСТУПНО")
	var rx = 688
	var w = 1169
	var z = Rect2(rx, 120, w, 299)
	var media = tex("atlas.webp")
	var centre = pad_pos(q.pad)
	var unit = 2.48
	var origin = (centre + MAP_BOUNDS) * 2.0 - z.size / unit
	var dims = z.size * 2.0 / unit
	origin = origin.clamp(Vector2.ZERO, media.get_size() - dims)
	draw_texture_rect_region(media, z, Rect2(origin, dims), Color("d4d9ce"), false, true)
	fade(z, Color("0e1415ec"), Color("0e141513"))
	var point = z.position + ((centre + MAP_BOUNDS) * 2.0 - origin) * unit * 0.5
	draw_arc(point, 38.0, 0.0, TAU, 48, AMBER, 2.0, true)
	draw_circle(point, 22.0, Color("171b1bed"))
	glyph("task" if not done else "yes", point.x, point.y, 28, AMBER if not done else COOL)
	notch(z, FAINT, 12.0, 2.0)
	var co = COOL if done else AMBER
	t(rx + 36, 154, title, 17, co, MONO)
	t(rx + 33, 216, q.title, 40, HI, SEMI, 532, LEFT, true)
	glyph("pin", rx + 52, 340, 25, co)
	t(rx + 84, 323, q.area, 24, PAPER, UI, 488, LEFT, true)
	var item = db.info(q.key)
	t(rx, 465, "ЦЕЛЬ", 18, MUTED, MONO)
	t(rx, 501, mission_progress(q), 24, co, SEMI)
	paragraph(rx, 556, 652, q.hint, 22, PAPER, UI, 34)
	var item_box = Rect2(rx + 744, 463, 425, 205)
	draw_rect(item_box, shade(INK, 0.8))
	var tint = TIER[item.tier]
	fade(item_box, shade(tint, 0.109), shade(tint, 0.02), true)
	stroke(item_box, shade(tint, 0.5))
	photo(icon_tex(q.key), Rect2(item_box.position + Vector2(17, 12), Vector2(391, 128)))
	label(Rect2(item_box.position.x, 607, 425, 48), item.title, 21, HI, SEMI)
	solid(rx, 713, w, 1, LINE)
	t(rx, 751, "ВОЗНАГРАЖДЕНИЕ", 18, MUTED, MONO)
	glyph("credit", rx + 16, 806, 29, COOL)
	t(rx + 45, 783, "+" + money(q.reward), 30, COOL, SEMI)
	t(rx + 276, 787, "+%d опыта" % q.xp, 26, HI, SEMI)
	paragraph(rx, 859, 691, "Награда придёт автоматически после эвакуации с предметом. Можно выполнить несколько поручений за один выход.", 20, MUTED)
	button("notes_map", Rect2(1432, 754, 425, 67), "Показать на карте", 0, "map")
	button("track", Rect2(1432, 847, 425, 65), "ВЫПОЛНЕНО" if done else ("НА КОМПАСЕ" if active else "ОТСЛЕЖИВАТЬ"), 1, "pin", not done and not active)
	bottom("Все поручения доступны одновременно. На компасе можно закрепить одно.")
