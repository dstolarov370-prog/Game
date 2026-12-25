extends "res://ui/painter.gd"


const RAID = preload("res://raid/raid.gd")
const PREF = preload("res://core/preferences.gd")
const HEADER = [
	["home", "База", "home", 145], ["inventory", "Снаряжение", "bag", 223],
	["market", "Торговля", "trade", 179], ["journal", "Поручения", "task", 193], ["plan", "Карта", "map", 145]]
const IN_FIELD = [["inventory", "Снаряжение", "bag", 229], ["journal", "Поручения", "task", 205], ["plan", "Карта", "map", 155]]
const WEATHER = ["clear", "mist", "dusk"]
const FORECAST = ["Ясно", "Морось", "Закат"]
const HOUR = ["15:20", "08:50", "19:10"]
const DAYS = ["Воскресенье", "Понедельник", "Вторник", "Среда", "Четверг", "Пятница", "Суббота"]
const BASE_COLOR = Color("111516")
const BAR = Color("111516f2")
const BORDER = Color("394041")
var app
var p
var r
var cfg
var db
var page = ""
var previous = ""
var front = ""
var ptr = Vector2(-100, -100)
var old_ptr = Vector2(-100, -100)
var parallax = Vector2.ZERO
var zones = []
var hovered = ""
var htime = 0.0
var pressed = ""
var held_mouse = false
var since = 0.0
var toast_list = []
var modal = ""
var boot = 0.0
var subject = ""
var pads = {}
var spawn_index = 0
var sky_index = 0
var focused = "ledger"
var hue = Color.WHITE
var layer_name = ""
var changed_time = 0.0
var area_page = 0
var arrival
var face
var exhibit
var rotating = false
const ROTATE_AREA = Rect2(950, 112, 860, 703)
var ui_interactive = true

func attach(owner_node, profile, prefs):
	app = owner_node
	p = profile
	db = p.db
	cfg = prefs
	arrival = tex("arrival.png")
	face = tex("watchman.png")
	if DisplayServer.get_name() != "headless" and cfg.data.effects > 0:
		exhibit = preload("res://view/portrait.gd").new()
		add_child(exhibit)
		exhibit.setup(cfg.data)
		face = exhibit.get_texture()
	for a in JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/district.json")).pads:
		pads[a.id] = a
	focused = p.tracked
	time = 0.0

func present(next, raid):
	if page != next: previous = page
	page = next
	rotating = false
	if page == "home" and exhibit:
		exhibit.configure(cfg.data)
		exhibit.refresh(p)
	since = 0.0
	r = raid
	modal = ""
	pressed = ""
	held_mouse = false
	hovered = ""
	zones.clear()
	if next == "journal":
		focused = p.tracked
		if focused == "" and db.tasks.size() > 0: focused = db.tasks[0].id
	visible = page != "game"
	if visible:
		ptr = get_local_mouse_position()
		queue_redraw()

func viewport_point(event): return get_global_transform_with_canvas().affine_inverse() * event.position

func hover_at(at):
	for j in range(zones.size() - 1, -1, -1):
		if zones[j][1].has_point(at): return zones[j][0]
	return ""

func mark(id, rect):
	if id == "": return false
	zones.append([id, rect])
	return id == hovered and ui_interactive

func nav(tab):
	if app: app.go(tab)

func notice(txt, urgent = false):
	if txt == "": return
	for f in toast_list:
		if f[0] == txt:
			f[2] = 3.17
			return
	toast_list.append([txt, urgent, 3.17])
	if toast_list.size() > 3: toast_list.pop_front()
	queue_redraw()

func tips():
	var y = 918
	for i in range(toast_list.size() - 1, -1, -1):
		var row = toast_list[i]
		var a = clampf(minf(row[2] * 3.8, (3.18 - row[2]) * 8.0), 0.0, 1.0)
		var w = clampf(106.0 + tw(row[0], 21, SEMI), 360.0, 1140.0)
		var rect = Rect2(960 - w * 0.5, y + 8.0 * (1.0 - a), w, 55.0)
		var color = BAD if row[1] else COOL
		draw_rect(rect, shade(INK, 0.96 * a))
		stroke(rect, shade(color, 0.58 * a))
		solid(rect.position.x, rect.position.y, 4, 55, shade(color, a))
		glyph("alert" if row[1] else "yes", rect.position.x + 33, rect.get_center().y, 23, shade(color, a))
		label(rect.grow_side(SIDE_LEFT, -30), row[0], 21, shade(HI, a))
		y -= 60

func animate(dt):
	boot += dt
	if page == "home" and exhibit: exhibit.advance(dt, rotating)
	time += dt
	since += dt
	parallax = parallax.lerp((ptr - center) / 1920.0, 1.0 - exp(-5.0 * dt))
	htime += dt
	for i in range(toast_list.size() - 1, -1, -1):
		toast_list[i][2] -= dt
		if toast_list[i][2] < 0.0: toast_list.remove_at(i)
	if visible and (page == "home" or page == "load" or page == "plan" or htime < 0.75 or since < 0.65 or held_mouse or not toast_list.is_empty()):
		queue_redraw()

func tap(key = "tap", power = 1.0):
	if app.audio: app.audio.play_local(key, power)

func confirm(ok, info = "", sound0 = "zip"):
	if ok:
		tap(sound0, 0.65)
		if info != "": notice(info)
	else:
		notice(p.last_error if p.last_error != "" else "Действие недоступно", true)
		tap("deny", 0.75)
	queue_redraw()
	return ok

func logo(x, y, sz):
	draw_texture_rect(SYMBOL, Rect2(x, y, sz, sz), false)

func money_display(x, y, w):
	var sum = money(p.cash)
	var text_w = tw(sum, 24, SEMI)
	glyph("credit", x + w - text_w - 27.0, y + 17.0, 26.0, MUTED)
	t(x, y + 1, sum, 24, HI, SEMI, w, END)

func social_bar():
	var field = p.in_raid
	var y = 11.0
	solid(viewport_box.position.x, viewport_box.position.y, canvas.x, - viewport_box.position.y + 83.0, Color("0c1011f4"))
	solid(viewport_box.position.x, 82, canvas.x, 1, Color("4b5251"))
	logo(47, 16, 50)
	var tx = 112
	t(tx, 16, "КРОМКА", 30, HI, TITLE)
	t(tx + tw("КРОМКА", 30, TITLE) + 7, 16, "98", 30, AMBER, TITLE)
	var x = 280.0
	if mark("nav/" + ("pause" if field else "home"), Rect2(34, 7, 215, 67)): solid(43, 77, 190, 2, AMBER)
	for item in (IN_FIELD if field else HEADER):
		var b = Rect2(x, 0, item[3], 82)
		var choose = mark("nav/" + item[0], b)
		var active = page == item[0]
		var c = AMBER if active else (HI if choose else MUTED)
		if choose or active:
			fade(b, shade(c, 0.0), shade(c, 0.13 if active else 0.065), true)
			solid(x + 2, 79, item[3] - 4, 3, c)
		var x0 = b.get_center().x - (tw(item[1], 22, SEMI) + 37.0) * 0.5
		glyph(item[2], x0 + 12.0, 42, 24, c)
		t(x0 + 38.0, 27, item[1], 22, c, SEMI)
		x += item[3] + 5.0
	if field:
		t(1156, 26, "КЛЮЧИ    /    РЕЙД %03d" % p.raid_seq, 21, MUTED, MONO)
		glyph("clock", 1558, 41, 25, MUTED)
		t(1583, 23, clock(RAID.LIMIT - r.elapsed), 28, BAD if r.elapsed > RAID.LIMIT - 180 else HI, MONO)
	else:
		var level = p.rank_level()
		glyph("rank", 1330, 41, 27, AMBER)
		t(1356, 22, p.HUD_TAG, 21, HI, SEMI)
		var prev = int(pow(level - 1.0, 2) * 350.0)
		meter(1357, 56, 102, 3, (p.stats.xp - prev) / float(p.next_rank() - prev), AMBER)
		t(1431, 24, "%02d" % level, 19, AMBER, MONO)
		money_display(1495, 24, 200)
	solid(1725, 24, 1, 35, LINE)
	icon_button("nav/settings", "gear", Rect2(1740, y, 58, 60), page == "settings")
	icon_button("nav/pause" if field else "quit", "close" if field else "power", Rect2(1807, y, 58, 60))

func bar():
	solid(viewport_box.position.x, 990, canvas.x, viewport_box.end.y - 990, BAR)
	solid(viewport_box.position.x, 990, canvas.x, 1, LINE)

func key_legend(x, y, key, what):
	var end = keycap(x, y, key, 30.0, MUTED)
	t(end + 11, y + 2, what, 19, MUTED, UI)
	return end + tw(what, 19, UI) + 44.0

func bottom(tip = "", launch = true):
	bar()
	var back = "В рейд" if p.in_raid else "На базу"
	if mark("back", Rect2(40, 999, 168, 69)): back = "Назад"
	var edge = key_legend(52, 1020, "Esc", back)
	if tip != "": t(edge + 20, 1021, tip, 20, MUTED, UI, 1240.0)
	if launch:
		if p.in_raid: button("resume", Rect2(1537, 1004, 329, 62), "ПРОДОЛЖИТЬ", 1, "arrow")
		else: button("nav/plan", Rect2(1537, 1004, 329, 62), "ПОДГОТОВКА К РЕЙДУ", 1, "arrow")

func icon_button(id, k, b, active = false):
	var hot = mark(id, b)
	var c = (AMBER if active else HI) if hot or active else MUTED
	if hot: draw_rect(b, shade(c, 0.08))
	glyph(k, b.get_center().x, b.get_center().y, 27, c)

func button(id, b, txt, style = 0, icon = "", enabled = true, sz = 0):
	var hot = mark(id, b) if enabled else false
	var bias = clampf(htime * 8.0, 0.0, 1.0) if hot else 0.0
	var pressed0 = hot and id == pressed
	var fg = HI
	var bg = Color("242b2d")
	var border = Color("505859")
	var accent = style in [1, 4]
	var font = TITLE if accent else SEMI
	if sz == 0: sz = 25 if accent else 20
	if style == 1:
		bg = AMBER
		border = YELLOW
		fg = INK
	elif style == 2:
		bg = Color("372822")
		border = shade(BAD, 0.63)
		fg = BAD
	elif style == 3:
		bg = Color("28362f")
		border = shade(COOL, 0.65)
		fg = COOL
	elif style == 4:
		bg = Color("ecece5")
		border = HI
		fg = INK
	elif style == 5:
		bg = Color("101415c7")
		border = Color("616b6a")
	elif style == 6:
		bg = Color("393329")
		border = shade(AMBER, 0.65)
		fg = YELLOW
	if not enabled:
		bg = Color("1a1e1e")
		border = EDGE
		fg = FAINT
	if hot:
		bg = bg.lerp(Color.WHITE, 0.16 * bias)
		border = HI
	if pressed0: bg = bg.darkened(0.3)
	if accent:
		var cut = minf(b.size.y * 0.23, 13.0)
		var corner = Vector2(b.end.x - cut, b.end.y)
		draw_colored_polygon(PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), Vector2(b.end.x, b.end.y - cut), corner, Vector2(b.position.x, b.end.y)]), bg)
		solid(b.position.x, b.position.y, b.size.x, 2.0, border)
		solid(b.position.x, b.position.y, 2.0, b.size.y, border)
	else:
		draw_rect(b, bg)
		stroke(b, border, 1.0)
	var content = b
	if icon != "":
		if icon == "arrow":
			content = content.grow_side(SIDE_RIGHT, -36)
			glyph(icon, b.end.x - 36 + bias * 4, b.get_center().y, 29, fg)
		else:
			var offset = minf(tw(txt, sz, font) + 37, b.size.x - 22.0) * 0.5
			glyph(icon, b.get_center().x - offset + 11, b.get_center().y, 23, fg)
			content = content.grow_side(SIDE_LEFT, -36)
	label(content, txt, sz, fg, font)
	return hot

func topic(x, y, w, txt, subtitle = ""):
	solid(x, y + 42, w, 1.0, BORDER)
	t(x, y, txt, 25, HI, SEMI, w)
	if subtitle != "": t(x, y + 6, subtitle, 18, MUTED, MONO, w, END)

func deck(opacity = 0.94):
	draw_rect(viewport_box, INK)
	if arrival: cover(arrival, viewport_box, Color(0.61, 0.71, 0.69, 0.68))
	draw_rect(viewport_box, shade(BASE_COLOR, opacity))
	var s = viewport_box.position
	fade(Rect2(s.x, s.y, canvas.x, 680.0), Color("2126296f"), Color("21262900"), true)
	fade(Rect2(s.x, 478, canvas.x, viewport_box.end.y - 478), Color("0a0d0d00"), Color("070909af"), true)

func shade_game(factor = 0.55):
	draw_rect(viewport_box, shade(INK, factor))
	fade(Rect2(viewport_box.position.x, viewport_box.position.y, canvas.x * 0.64, canvas.y), shade(INK, 0.89), shade(INK, 0.0))

func ping(id, key, txt, x, y, w, active = false):
	var area = Rect2(x, y, w, 50)
	var hot = mark(id, area)
	var c = AMBER if active else (HI if hot else MUTED)
	if hot or active: draw_rect(area, shade(c, 0.08))
	glyph(key, x + 23, y + 25, 23, c)
	t(x + 44, y + 10, txt, 22, c, SEMI, w - 48.0)
	if active: solid(x, y + 49, w, 2, AMBER)
	return x + w

func metric(x, y, w, k, caption, value, color = HI):
	glyph(k, x + 14, y + 15, 24, MUTED)
	t(x + 39, y + 1, caption, 20, MUTED)
	t(x + 44, y - 1, value, 23, color, SEMI, w - 44, END)

func popup_back(rect):
	draw_rect(viewport_box, Color(0, 0, 0, 0.68))
	draw_rect(rect.grow(6), Color(0, 0, 0, 0.31))
	draw_rect(rect, Color("1b2122"))
	fade(Rect2(rect.position, Vector2(rect.size.x, 90)), Color("ffffff0b"), Color("ffffff00"), true)
	stroke(rect, Color("545d5b"), 1.0)
	solid(rect.position.x, rect.position.y, 75, 3, AMBER)
	zones.clear()
