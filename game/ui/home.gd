extends "res://ui/panel.gd"


var result_group = 0
var result_scroll = 0
var load_hint = 0

func background():
	var full = viewport_box.grow(24.0)
	var dx = parallax.x * 21.0 + sin(time * 0.078) * 8.0
	full.position += Vector2(- dx, parallax.y * (-16.0) + cos(time * 0.072) * 9.0)
	cover(arrival, full, Color("bcaa8e"))
	var v = viewport_box
	fade(v, Color("090e10f7"), Color("111d2305"))
	fade(Rect2(v.position, Vector2(1060 - v.position.x, v.size.y)), Color("080e10ca"), Color("0e181900"))
	fade(Rect2(v.position, Vector2(v.size.x, 414.0 - v.position.y)), Color("111b21c0"), Color("1d232300"), true)
	fade(Rect2(v.position.x, 485.0, v.size.x, v.end.y - 485.0), Color("090e0e00"), Color("070d0dd9"), true)

func ash(offset, alpha, count0 = 26):
	for i in range(0, count0):
		var born = fposmod(float(i) * 19.361 + time * 0.029, 1.0)
		var t0 = i * 0.935
		var light = 0.37 + 0.6 * absf(sin(i * 0.62 + time * 0.24))
		var x = 1250.0 + sin(t0 * 4.0) * 820.0 + cos(t0 * 0.31 + born * 3.0) * 54.0 - born * 124.0 + offset
		var radius = 1.2 + 0.48 * sin(i * 2.53)
		var point = Vector2(x, 1078.0 - born * 942.0)
		var a = sin(born * PI) * alpha * (0.46 + 0.54 * sin(i * 0.32 + time * 1.3)) * light
		if a > 0.02:
			draw_circle(point, radius, shade(YELLOW, a), true, -1.0, true)
			draw_circle(point, 4.65 * radius, shade(AMBER, 0.068 * a))

func splash_title(x, y):
	var opacity = clampf(since * 5.0, 0.0, 1.0)
	var base = x
	for k in "КРОМКА":
		t(x, y, k, 150, shade(HI, opacity), TITLE)
		x += tw(k, 150, TITLE) + 2.0
	x += 17
	t(x, y, "98", 150, shade(AMBER, opacity), TITLE)
	var ruled = x + tw("98", 150, TITLE) - base
	solid(base + 5, y + 200, ruled - 8.0, 1.0, shade(HI, 0.18))

func home_draw():
	background()
	var rect = viewport_box
	gradient_glow(Vector2(1214.0, 330.0), 572.0, Color("f1c28434"), 32)
	var f = clampf(since * 3.36, 0.0, 1.0)
	var intro = 1.0 - smoothstep(0.0, 1.0, f)
	var h = maxf(1123.0, 0.975 * canvas.y)
	var w = h * 1392.0 / 1760.0
	var dx = 8.0 * sin(time * 0.53) + parallax.x * 32.0
	var portrait = Rect2(1367.0 - w * 0.5 + dx + intro * 18.0, 67.0 + sin(time * 1.3) * 2.0 + parallax.y * 10.0 + intro * 10.0, w, h)
	if face:
		draw_texture_rect(face, portrait, false, Color.WHITE if exhibit else Color("d3d4d1"))
	fade(Rect2(1006, 355, rect.end.x - 1006, rect.end.y - 355), Color("11151600"), Color("11161952"), true)
	fade(Rect2(1528, 0, rect.end.x - 1528, rect.end.y), Color("0a111200"), Color("071011ad"))
	fade(Rect2(rect.position.x, 715, rect.size.x, rect.end.y - 715), Color("0b101000"), Color("0b1010fc"), true)
	ash(dx, 0.64, 45)
	var x = 100.0 - intro * 13.0
	var y = 164.0
	solid(x, y + 5, 51, 3, AMBER)
	t(x + 70, y - 6, "ОСОБЫЙ РАЙОН     /     КЛЮЧИ     •     1998", 20, Color("c0c4ba"), MONO)
	splash_title(x - 3, y + 16.0)
	var q = p.selected_task()
	var done = p.done.size()
	var completed = q.is_empty()
	var fresh = p.stats.trips == 0
	var txt = "Найдите ценности, выживите и дойдите до выхода."
	if not fresh: txt = "Подготовьте снаряжение и выберите точку входа."
	paragraph(x + 2, 407, 788, txt, 25, PAPER, UI, 32)
	button("nav/plan", Rect2(x + 1, 491, 389, 81), "В РЕЙД", 1, "arrow", not p.read_only, 34)
	button("nav/inventory", Rect2(x + 404, 491, 302, 81), "Снаряжение", 5, "bag", true, 25)
	if not p.ready_weapon():
		glyph("alert", x + 14, 609, 23, AMBER)
		t(x + 40, 595, "На складе доступен резервный комплект", 22, YELLOW)
	var card = Rect2(x + 1, 696, 702, 184)
	var hot = mark("nav/journal", card)
	fade(card, Color("191e20ee"), Color("181f21ac"))
	if hot: draw_rect(card, shade(HI, 0.045))
	solid(card.position.x, card.position.y, 3, card.size.y, AMBER if hot else LINE)
	var kx = x + 29
	t(kx, 715, "ПОРУЧЕНИЕ", 17, AMBER, MONO)
	t(x + 507, 716, "%02d / %02d" % [done, db.tasks.size()], 17, PAPER, MONO, 145, END)
	glyph("next", x + 674, 728, 19, AMBER if hot else MUTED)
	t(kx, 744, "Участок закрыт" if completed else q.title, 30, HI, SEMI, 630)
	var objective = "Все поручения выполнены. Район открыт для свободных выходов." if completed else q.area + "   /   " + db.info(q.key).title
	t(kx, 795, objective, 21, PAPER, UI, 631)
	if not completed:
		glyph("credit", kx + 12, 847, 23, COOL)
		t(kx + 35, 833, "+" + money(q.reward), 21, COOL, SEMI)
		t(kx + 210, 833, "+%d опыта" % q.xp, 21, PAPER, UI)

	if exhibit and (ROTATE_AREA.has_point(ptr) or rotating):
		var note = "ЛКМ  Поворот     Колесо  Масштаб     ПКМ  Сброс"
		var area = Rect2(1128, 769, 490, 42)
		draw_rect(area, shade(INK,.78))
		label(area, note, 17, PAPER, MONO)
	t(101, 639, "0.3.1     /     ПЕРЕПРАВА", 16, MUTED, MONO)
	var bx = 1412
	var by = 838
	fade(Rect2(bx - 32, by - 20, 427, 116), Color("0d131400"), Color("0e1415da"))
	t(bx, by, "ПОЗЫВНОЙ", 16, Color("adb3ae"), MONO, 323, END, true)
	t(bx, by + 20, p.HUD_TAG, 35, HI, SEMI, 323, END, true)
	stroke(Rect2(bx + 344, by + 4, 62, 63), shade(PAPER, 0.64))
	glyph("rank", bx + 375, by + 23, 24, AMBER)
	t(bx + 344, by + 33, "%02d" % p.rank_level(), 19, HI, MONO, 62, MID)
	var foot = 963
	solid(99, foot - 22, 1721, 1, shade(PAPER, 0.24))
	var metrics = [["Рейды", p.stats.trips], ["Эвакуации", "%d%%" % roundi(p.stats.exits * 100.0 / p.stats.trips) if p.stats.trips != 0 else "—"], ["Устранено", p.stats.kills], ["Лучшая добыча", money(p.stats.best)]]
	var mx = 101
	for i in 4:
		t(mx, foot + 1, metrics[i][0], 18, MUTED, UI)
		t(mx, foot + 26, metrics[i][1], 26, HI, SEMI)
		mx += [162, 195, 188, 236][i]
	if not p.last_result.is_empty():
		button("nav/result", Rect2(1077, 968, 289, 52), "Последний отчёт", 5, "task")
	button("tutorial", Rect2(1537, 968, 279, 52), "Памятка бойца", 5, "info")

func loading():
	background()
	var media = tex("atlas.webp")
	var rect = Rect2(814, 158, 1090, 763)
	if media:
		draw_texture_rect(media, rect, false, Color("c8d0c8c2"))
	fade(Rect2(808, 150, 410, 780), Color("141717ee"), Color("161d1c00"))
	fade(Rect2(784, 760, 1140, 192), Color("11161600"), Color("111616ee"), true)
	var point = rect.get_center() + r.start_data.pos * (rect.size.x / 1280.0)
	draw_arc(point, 31.0 + fposmod(time, 1.0) * 36.0, 0, TAU, 48, shade(AMBER, 1.0 - fposmod(time, 1.0)), 1.7, true)
	draw_circle(point, 8.0, AMBER, true, -1, true)
	t(93, 119, "КРОМКА 98    /    ВЫХОД %03d" % (p.raid_seq + 1), 21, AMBER, MONO)
	t(90, 190, "КЛЮЧИ", 102, HI, TITLE)
	t(95, 350, r.start_data.name, 35, HI, SEMI)
	t(95, 408, FORECAST[sky_index] + "    /    " + HOUR[sky_index] + "    /    25 минут", 22, PAPER, UI)
	solid(95, 482, 601, 1, LINE)
	var q = p.selected_task()
	if r.start_index == RAID.LAKE_START:
		t(95, 510, "ПЕРЕПРАВА     /     КАНАЛ 03", 18, AMBER, MONO)
		t(95, 546, "Сигнал с острова", 28, HI, SEMI)
		paragraph(95, 596, 601, "Плывите к маяку. Подойдите к рации и нажмите " + cfg.label("interact") + ". Через 95 секунд катер будет у причала на южном берегу. Патруль тоже слышит передачу. За выход на вызванном катере вы получите ещё 3 200 ₽ и 180 опыта.", 22, PAPER, UI, 32)
	elif not q.is_empty():
		t(95, 510, "ПОРУЧЕНИЕ     /     " + q.area.to_upper(), 18, AMBER, MONO)
		t(95, 546, q.title, 28, HI, SEMI)
		paragraph(95, 596, 601, q.hint, 22, PAPER, UI, 32)
	var frame = maxi(0, r.phase + 1)
	var progress = float(frame) / (r.LAST_PHASE + 1)
	var y = 927
	t(94, y - 58, r.load_title(mini(frame, r.LAST_PHASE)), 23, HI, SEMI)
	t(1520, y - 58, "%d %%" % roundi(progress * 100.0), 23, HI, MONO, 302, END)
	meter(95, y, 1727, 5, progress, AMBER)
	t(95, y + 33, "Защитный сейф сохранит содержимое даже при гибели. Оружие и броня в него не помещаются.", 20, PAPER, UI)

func paused():
	shade_game(0.33)
	var at = 104
	t(at, 176, "КЛЮЧИ   /   РЕЙД %03d" % p.raid_seq, 21, AMBER, MONO)
	t(at - 4, 219, "ПАУЗА", 87, HI, TITLE)
	t(at, 365, "Осталось   " + clock(RAID.LIMIT - r.elapsed), 24, PAPER, SEMI)
	button("resume", Rect2(at, 454, 415, 72), "ПРОДОЛЖИТЬ", 1, "arrow")
	button("nav/settings", Rect2(at, 542, 415, 65), "Настройки", 5, "gear")
	button("tutorial", Rect2(at, 620, 415, 65), "Памятка бойца", 5, "info")
	button("retreat", Rect2(at, 729, 415, 65), "Покинуть рейд", 2, "exit")
	paragraph(at, 823, 431, "Отступление засчитывается как поражение. Останется только содержимое сейфа и склада.", 20, MUTED)

func ask(kind):
	modal = kind
	held_mouse = false
	pressed = ""
	zones.clear()
	queue_redraw()

func dialog():
	if modal == "tutorial":
		var rect = Rect2(326, 161, 1268, 757)
		popup_back(rect)
		t(380, 201, "ПАМЯТКА БОЙЦА", 45, HI, TITLE)
		t(382, 289, "Для успеха достаточно выйти из района живым. Поручения можно совмещать.", 23, PAPER)
		var rows = [
			["01", "Соберитесь", "В первом рейде всё уже при вас. После потери оружия на складе доступны автоподбор и бесплатный резерв."],
			["02", "Найдите добычу", "Подойдите к ящику или сумке и нажмите " + cfg.label("interact") + ". Shift + щелчок переносит предмет. Сейф сохраняет добычу при гибели."],
			["03", "Выйдите из района", "Карта открывается клавишей " + cfg.label("map") + ". Выберите выход, доберитесь до него и оставайтесь в зоне 8 секунд. На рейд есть 25 минут."]]
		for i in rows.size():
			var y = 365 + i * 142
			t(382, y, rows[i][0], 24, AMBER, MONO)
			t(441, y - 3, rows[i][1], 23, HI, SEMI)
			paragraph(441, y + 34, 550, rows[i][2], 19, PAPER, UI, 26)
		solid(1035, 369, 1, 387, LINE)
		var keys = [[cfg.label("sprint"), "Бег / задержка дыхания"], [cfg.label("crouch"), "Приседание"], [cfg.label("lean_l") + " / " + cfg.label("lean_r"), "Наклоны"], ["ЛКМ / ПКМ", "Огонь / прицел"], [cfg.label("reload") + " / " + cfg.label("mode"), "Магазин / режим"], [cfg.label("bandage") + " / " + cfg.label("heal"), "Бинт / лечение"], [cfg.label("food"), "Еда и вода"], [cfg.label("inventory"), "Снаряжение"], [cfg.label("objectives"), "Поручения"]]
		for j in keys.size():
			keycap(1086, 361 + j * 45, keys[j][0], 31, HI)
			t(1239, 361 + j * 45, keys[j][1], 20, PAPER)
		button("modal_no", Rect2(1284, 814, 258, 60), "ПОНЯТНО", 1, "yes")
		return
	var retreat = modal == "retreat"
	var is_drop = modal == "discard"
	var text = "Выйти из игры?"
	var hint = "Профиль и настройки сохранятся на этом компьютере."
	var yes = "Выйти"
	if retreat:
		text = "Покинуть район?"
		hint = "Добыча и снаряжение будут потеряны. Склад и защищённый сейф останутся при вас."
		yes = "Отступить"
	if is_drop:
		text = "Удалить предмет?"
		hint = "Предмет исчезнет навсегда. Денег за него вы не получите."
		yes = "Удалить"
	popup_back(Rect2(624, 365, 672, 350))
	t(666, 405, text, 34, HI, SEMI)
	paragraph(667, 479, 559, hint, 23, PAPER)
	button("modal_no", Rect2(667, 609, 273, 60), "Отмена", 0)
	button("modal_yes", Rect2(968, 609, 278, 60), yes, 2)

func results():
	var d = p.last_result
	if d.is_empty(): return
	var success = bool(d.success)
	var c = COOL if success else BAD
	deck(0.81)
	fade(Rect2(0.0, 0.0, 818.0, 526.0), shade(c, 0.09), shade(c, 0.0), true)
	var left = 71.0
	t(left, 65, "КЛЮЧИ      /      ОТЧЁТ О ВЫХОДЕ   %03d" % d.serial, 21, c, MONO)
	t(left - 2, 117, "ЭВАКУАЦИЯ" if success else ("ОТСТУПЛЕНИЕ" if d.reason == "Отступление" else "РЕЙД ПРОВАЛЕН"), 69, HI, TITLE)
	glyph("exit" if success else "alert", left + 14, 251, 26, c)
	t(left + 41, 233, d.reason, 25, c, SEMI)
	solid(left, 304, 636, 1, LINE)
	var data = [
		["clock", "Время в районе", clock(d.get("time", 0))], ["map", "Пройдено", "%d м" % d.get("meters", 0)],
		["target", "Устранено", "%d" % d.get("kills", 0)], ["bullet", "Попаданий / выстрелов", "%d / %d" % [d.get("hits", 0), d.get("shots", 0)]],
		["box", "Обыскано", "%d" % d.get("opened", 0)], ["credit", "Добыча по ценам скупки", money(d.get("value", 0))]]
	for j in data.size():
		var row = data[j]
		metric(left, 337 + 54 * j, 604, row[0], row[1], row[2])
	solid(left, 671, 636, 1, LINE)
	t(left, 705, "Опыт", 23, MUTED)
	t(left, 739, "+%d" % d.xp, 38, HI, SEMI)
	t(left + 254, 705, "Зачислено" if not d.has("rescue_bonus") else "Зачислено с премией за вызов", 21, MUTED)
	t(left + 254, 739, "+" + money(d.bonus), 38, COOL if d.bonus > 0 else HI, SEMI)
	if d.completed.size() > 0:
		t(left, 833, "ВЫПОЛНЕНО   •   " + str(d.completed.size()), 18, AMBER, MONO)
		var titles = []
		for id in d.completed: titles.append(db.quests[id].title)
		paragraph(left, 866, 636, ", ".join(titles), 21, HI, SEMI, 26, 4)
	else:
		paragraph(left, 850, 608, "Продайте ценности на складе и пополните запас патронов перед следующим выходом." if success else "Вещи из сейфа остались при вас. Откройте снаряжение, чтобы подобрать новый комплект.", 22, PAPER)
	solid(753, 67, 1, 878, LINE)
	var x = 804
	var groups = ["gains", "safe", "losses"]
	var lists = ["Добыча", "Сейф", "Потери"]
	var jx = x
	for i in range(3):
		jx = ping("group/%d" % i, ["box", "lock", "exit"][i], lists[i] + "   " + str(d[groups[i]].size()), jx, 80, 226, result_group == i)
	money_display(1559, 89, 268)
	solid(x, 142, 1023, 1, LINE)
	var set0 = d[groups[result_group]]
	var cols = 3
	var rows = 5
	result_scroll = clampi(result_scroll, 0, maxi(0, ceili(set0.size() / 3.0) - rows))
	for j in range(rows * cols):
		var i = j + result_scroll * 3
		if i >= set0.size(): break
		var it = set0[i]
		var spec = db.info(it)
		var rarity = TIER[spec.tier]
		var rx = x + (j % 3) * 342
		var ry = 172 + int(j / 3) * 149
		var rect = Rect2(rx, ry, 326, 132)
		draw_rect(rect, shade(INK, 0.81))
		fade(rect, shade(rarity, 0.14), shade(rarity, 0.022))
		stroke(rect, EDGE)
		solid(rx, ry + 3, 3, 126, rarity)
		photo(icon_tex(it.key), Rect2(rx + 10, ry + 6, 104, 116))
		t(rx + 125, ry + 22, ellipsis(spec.short, 190, 22, SEMI), 22, rarity, SEMI)
		t(rx + 125, ry + 56, "× %d" % it.n, 19, MUTED, MONO)
		t(rx + 125, ry + 86, money(it.value), 21, HI, SEMI)
	if set0.is_empty():
		glyph("box", 1305, 484, 57, FAINT)
		t(899, 542, ["Нет новой добычи", "Сейф пуст", "Потерь нет"][result_group], 26, MUTED, SEMI, 812, MID)
	if set0.size() > 15:
		t(810, 927, "Прокрутите колесо для просмотра", 19, MUTED)
		t(1500, 927, "%d – %d  /  %d" % [result_scroll * 3 + 1, mini(result_scroll * 3 + 15, set0.size()), set0.size()], 20, HI, MONO, 311, END)
	bar()
	button("nav/home", Rect2(70, 1005, 226, 60), "На базу", 0, "home")
	button("nav/market", Rect2(1090, 1005, 310, 60), "Торговля", 0, "trade")
	button("nav/inventory", Rect2(1422, 1005, 410, 60), "СНАРЯЖЕНИЕ", 1, "arrow")
