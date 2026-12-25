extends "res://ui/home.gd"

const SLOTS = {"primary": "Основное", "secondary": "Второе", "pistol": "Пистолет", "armor": "Бронежилет", "helmet": "Шлем", "rig": "Разгрузка", "pack": "Рюкзак"}
const SLOTTEX = {"primary": "k74", "secondary": "toz", "pistol": "pm", "armor": "armor", "helmet": "helm", "rig": "rig", "pack": "bag"}
const STORAGE_BOX = Rect2(1230, 169, 620, 744)
const PERSON_STEP = 53
const STORE_STEP = 62
const SHOP_CATS = ["arms", "ammo", "gear", "med", "food"]
var boxes = {}
var card_items = {}
var stash_scroll = 0
var grab_start = Vector2.ZERO
var mouse_offset = Vector2.ZERO
var hand = {}
var dragging = false
var hand_rotated = false
var scroll_push = 0.0
var pick_pos = Vector2.ZERO
var info_item = {}
var shop_key = "k74"
var shop_category = 0
var shop_count = 1
var shop_sell = false
var shop_carry = false
var shop_scroll = 0
var gear_health = false
var shop_items = []
var inspect_mode = false
var offer = 0
var sell_uid = -1
var guide_at = Vector2.ZERO
var drag_bar = false
var bar_grab = 0.0
var mark_color = HI
var context_ref = -1

func clear_grip():
	dragging = false
	hand = {}
	drag_bar = false
	scroll_push = 0.0

func cancel_info():
	info_item = {}
	inspect_mode = false
	zones.clear()
	queue_redraw()

func reset_locker():
	clear_grip()
	cancel_info()
	gear_health = false
	stash_scroll = 0
	sell_uid = -1
	shop_scroll = 0
	shop_sell = false
	shop_count = 1

func locker_animate(dt):
	if p.in_raid and page in ["inventory", "journal"]: queue_redraw()
	if dragging:
		if ptr.x >= STORAGE_BOX.position.x and ptr.x < STORAGE_BOX.end.x + 33 and page in ["inventory", "market"]:
			if absf(ptr.y - STORAGE_BOX.get_center().y) >= 342.0:
				scroll_push += dt
				if scroll_push > 0.28:
					scroll_push = 0.18
					scroll_stash(1 if ptr.y > STORAGE_BOX.get_center().y else -1)
			else: scroll_push = 0.0
	if not info_item.is_empty() and not p.contains_item(info_item): cancel_info()

func w_caption(it):
	var g = db.weight(it)
	return "%d г" % g if g < 1000 else "%.2f кг" % (g * 0.001)

func kind_text(d):
	var txt = ""
	if d.cat == "arms":
		var items = []
		for key in db.options(d): items.append(db.info(key).short)
		txt = "%d патр.   /   %d в минуту   /   " % [d.capacity, d.rpm] + ",  ".join(items)
	elif "family" in d: txt = d.caliber + "   /   пробитие %d%%" % roundi(100.0 * d.pen)
	elif "protection" in d: txt = "Поглощение %d%%  •  ресурс %d ед." % [roundi(100.0 * d.protection), d.durability]
	elif "rows" in d: txt = "Вместимость   %d ячеек" % (6 * d.rows)
	elif d.cat in ["food", "med"]:
		var features = []
		if d.heal > 0: features.append("+%d ОЗ" % d.heal)
		if d.stim > 0: features.append("стимулятор %d с" % d.stim)
		if d.hemostat: features.append("от кровотечения")
		if d.energy > 0: features.append("+%d еды" % d.energy)
		if d.water > 0: features.append("+%d воды" % d.water)
		features.append("%.1f с" % d.seconds)
		txt = "  •  ".join(features)
	elif d.cat == "task": txt = "Сдаётся при успешной эвакуации"
	elif d.cat == "access": txt = "Можно хранить в защищённом сейфе"
	return txt

func card_blit(texture, rect, clip, rot, color = Color.WHITE):
	if not texture: return
	var v = rect.get_center()
	var offset = Transform2D(PI * 0.5 if rot else 0.0, v)
	var full = Rect2(- rect.size * 0.5, rect.size)
	var cut = Rect2(clip.position - v, clip.size)
	if rot:
		var z = offset.affine_inverse()
		full = z * rect
		cut = z * clip
	var dst = natural(texture, full)
	var part = dst.intersection(cut)
	if part.size.x <= 0.0 or part.size.y <= 0.0: return
	var zoom = texture.get_size() / dst.size
	draw_set_transform_matrix(offset)
	var portion = Rect2((part.position - dst.position) * zoom, part.size * zoom)
	draw_texture_rect_region(texture, part, portion, color, false, true)
	draw_set_transform(Vector2.ZERO)

func tile(it, b, clip, gear = false, ghost = false):
	var key = it.key
	var d = db.info(it)
	var tint = TIER[d.tier]
	var rect = b.intersection(clip)
	if rect.size.x < 3 or rect.size.y < 3: return
	var enabled = not ghost and not dragging and info_item.is_empty()
	var id = "item/" + str(it.uid)
	var single = d.w == 1 and d.h == 1 and not gear
	var hot = mark(id, rect) and enabled if not ghost else false
	if not ghost: card_items[it.uid] = b
	var same = it.get("uid", -1) == hand.get("uid", -2) and dragging and not ghost
	var current = info_item.get("uid", -1) == it.get("uid", -2) or (page == "market" and shop_sell and sell_uid == it.uid)
	var alpha = 0.33 if same else 1.0
	var base = Color("191d1e") if not gear else Color("1a2021e9")
	if ghost: base = Color("1f2425db")
	if d.tier == 0: tint = Color("969f9f")
	draw_rect(rect, base)
	var shine = 0.14 if d.tier > 0 else 0.055
	fade(rect, shade(tint, shine * alpha * 0.27), shade(tint, (shine + 0.045) * alpha), true)
	var pos = b.position
	var wide = b.size.x >= 109
	var keyline = (b.size.x >= 90 and b.size.y >= 77) or gear
	var turn = it.rot if not ghost else hand_rotated
	var strength = 1.0 if hot or current else 0.858
	var border = shade(tint, 0.45 if d.tier > 0 else 0.23)
	var bottom_edge = b.end.y <= clip.end.y + 1.0
	var top_edge = pos.y >= clip.position.y - 1.0
	if hot: draw_rect(rect, shade(tint, 0.12))
	var spare = 1.0 if single else 3.0
	var inner = b.grow(- spare)
	if gear or (wide and b.size.y >= 97):
		inner = inner.grow_side(SIDE_TOP, -15).grow_side(SIDE_BOTTOM, -5)
	card_blit(icon_tex(key), inner, clip, turn, Color(strength, strength, strength, alpha))
	if hot or current or ghost: border = HI if hot or current else tint
	stroke(rect, border, 1.8 if current or hot else 1.0)
	if bottom_edge:
		solid(pos.x + 1, b.end.y - 3, b.size.x - 2, 2.0, shade(tint, alpha * (0.96 if d.tier > 0 else 0.57)))
	if it.get("found", 0) > 0 and top_edge:
		poly([0, 0, 11, 0, 0, 11], COOL, Vector2(pos.x + 1, pos.y + 1))
	if top_edge:
		var title = d.short
		var offset = 6.0
		if it.get("issue", false): title = "• " + title
		if keyline:
			t(pos.x + offset, pos.y + 2, ellipsis(title, b.size.x - 11, 16, SEMI), 16, shade(HI, alpha), SEMI, b.size.x - 8, LEFT, true)
		elif d.cat == "ammo" and b.size.x > 55: t(pos.x + 2, pos.y, ellipsis(d.short, b.size.x - 5, 13, SEMI), 13, shade(HI, alpha), SEMI, b.size.x - 5, LEFT, true)
	if not bottom_edge: return
	var stat = ""
	if it.has("rounds"): stat = str(it.rounds) + "/" + str(d.capacity)
	elif it.has("hp"): stat = str(it.hp) + "/" + str(d.durability)
	elif it.n > 1: stat = str(it.n)
	if stat != "":
		var sz = 16 if b.size.x < 80 else 17
		var sw = minf(b.size.x, tw(stat, sz, MONO) + 11)
		var bx = b.end.x - sw - 1
		var by = b.end.y - sz - 8
		solid(bx, by, sw, sz + 5, shade(INK, 0.75 * alpha))
		var fg = BAD if it.get("hp", 1) == 0 or it.get("rounds", 1) == 0 else HI
		label(Rect2(bx, by - 1, sw, sz + 5), stat, sz, shade(fg, alpha), MONO)

func gear_slot(slot, x, y, w, h, key = "", show_label = true):
	var rect = Rect2(x, y, w, h)
	var it = p.worn(slot)
	var ok = dragging and p.valid_slot(hand, slot)
	var text = SLOTS[slot]
	var label_color = COOL if ok else MUTED
	if show_label: t(x, y - 28, text, 19, label_color, UI, w)
	boxes[slot] = {"rect": rect, "step": 0, "scroll": 0, "dims": Vector2i.ONE}
	draw_rect(rect, shade(INK, 0.84))
	stroke(rect, shade(COOL, 0.64) if ok else LINE)
	if not it.is_empty(): tile(it, rect, rect, true)
	else:
		photo(icon_tex(SLOTTEX[slot]), rect, Color(0.79, 0.82, 0.79, 0.122), false, 7.0)
		if not show_label: t(x + 7, y + 6, text, 17, FAINT, UI, w - 10)
	if ok: stroke(rect, shade(COOL, 0.81), 2.0)
	if key != "":
		var lr = Rect2(rect.end.x - 26, rect.position.y + 1, 25, 25)
		draw_rect(lr, Color("101313ce"))
		label(lr, cfg.label(key), 15, HI, MONO)

func inventory_grid(loc, x, y, step, scroll = 0, lines = 0):
	var dims = p.dimensions(loc)
	var rows = dims.y if lines == 0 else lines
	var w = step * dims.x
	var h = rows * step
	var rect = Rect2(x, y, w, h)
	if rows == 0:
		var empty = Rect2(x, y, w, 115)
		draw_rect(empty, shade(BASE_COLOR, 0.84))
		stroke(empty, EDGE)
		label(empty, "Нет разгрузки" if loc == "vest" else "Нет рюкзака", 19, FAINT, UI)
		return
	draw_rect(rect, Color("101415ec"))
	stroke(rect, LINE, 1.0)
	for j in range(1, dims.x): solid(x + step * j - 1.0, y, 1, h, EDGE)
	for i in range(1, rows): solid(x, y + step * i - 1, w, 1, EDGE)
	boxes[loc] = {"rect": rect, "step": step, "scroll": scroll, "dims": dims}
	var list = p.at(loc)
	for item in list:
		var ext = db.size(item)
		if item.y + ext.y <= scroll or item.y >= scroll + rows: continue
		var full = Rect2(Vector2(x + step * item.x, y + step * (item.y - scroll)), Vector2(ext) * step)
		tile(item, full.grow(-0.7), rect)

func storage_loc(): return "loot" if p.in_raid else "stash"

func scroll_max(): return maxi(0, p.dimensions(storage_loc()).y - 12)

func scroll_stash(value):
	stash_scroll = clampi(stash_scroll + value, 0, scroll_max())
	queue_redraw()

func storage():
	var loc = storage_loc()
	var x = STORAGE_BOX.position.x
	var y = STORAGE_BOX.position.y
	var is_loot = loc == "loot"
	var title = "Склад"
	if is_loot: title = p.active.get("name", "Содержимое")
	t(x, 110, ellipsis(title, 314, 27, SEMI), 27, HI, SEMI, 314)
	var used = p.count_cells(loc)
	var dim = p.dimensions(loc)
	t(x + 303, 119, "%d / %d" % [used, dim.x * dim.y], 17, MUTED, MONO, 125, END)
	button("sort", Rect2(x + 441, 106, 179, 46), "Уплотнить", 5, "sort", true, 19)
	if stash_scroll > scroll_max(): stash_scroll = scroll_max()
	inventory_grid(loc, x, y, STORE_STEP, stash_scroll, 12)
	var bar_x = STORAGE_BOX.end.x + 10
	var thumb0 = STORAGE_BOX.size.y * 12.0 / dim.y
	var size0 = STORAGE_BOX.size.y - thumb0
	var yy = y + size0 * stash_scroll / maxf(1.0, scroll_max())
	var hot = mark("scroller", Rect2(bar_x - 8, y, 20, STORAGE_BOX.size.y))
	solid(bar_x, y, 4, STORAGE_BOX.size.y, EDGE)
	solid(bar_x - 1, yy, 6, thumb0, HI if hot or drag_bar else FAINT)
	if is_loot:
		if used == 0:
			label(Rect2(x, y + 87, 620, 68), "Здесь пусто", 25, MUTED)
		button("take_all", Rect2(x, 925, 304, 50), "Забрать всё", 3, "bag", used > 0)
		button("resume", Rect2(x + 316, 925, 304, 50), "Закрыть", 0, "close")
	elif page == "inventory":
		glyph("credit", x + 11, 951, 22, MUTED)
		t(x + 36, 935, money(p.value(false)), 22, PAPER, SEMI, 273)
		button("nav/market", Rect2(x + 361, 925, 259, 50), "К торговцу", 5, "trade")
	else:
		t(x, 938, "Для продажи выберите предмет на складе", 20, MUTED)

func paperdoll():
	var x = 52
	ping("armor_tab/gear", "shield", "Экипировка", x, 102, 255, not gear_health)
	ping("armor_tab/health", "health", "Состояние", x + 258, 102, 244, gear_health)
	if not gear_health:
		gradient_glow(Vector2(x + 287, 429), 318.0, Color("c4cfbf38"))
		fade(Rect2(x, 161, 559, 473), Color("9da3910a"), Color("07090805"), true)
		var body = tex("operator.png")
		photo(body, Rect2(x + 107, 156, 354, 627), Color("dddedd"))
		gear_slot("helmet", x, 210, 138, 134)
		gear_slot("armor", x + 416, 210, 141, 151)
		gear_slot("primary", x, 525, 317, 112, "primary")
		gear_slot("secondary", x, 670, 317, 112, "secondary")
		gear_slot("pistol", x + 348, 670, 209, 112, "pistol")
		if not p.worn("primary").is_empty():
			var gun = p.worn("primary")
			var d = db.info(gun)
			var rounds = p.amount(gun.loaded)
			t(x, 387, "Патроны", 17, MUTED)
			t(x, 411, db.info(gun.loaded).short, 18, HI, SEMI)
			t(x, 438, "%02d + %d" % [gun.rounds, rounds], 17, COOL if rounds > 0 else YELLOW, MONO)
	else: health_overview(x)
	solid(x, 805, 557, 1, LINE)
	t(x, 820, "Стоимость снаряжения", 20, MUTED)
	t(x, 818, money(p.value()), 22, HI, SEMI, 554, END)
	var stats = [r.vitals.health, r.vitals.energy, r.vitals.water] if p.in_raid else [100.0, 100.0, 100.0]
	var a = 0
	for i in 3:
		var tint = [COOL, AMBER, Color("84b9e2")][i] if stats[i] > 23.0 else BAD
		glyph(["health", "energy", "water"][i], x + a + 13, 883, 23, tint)
		t(x + a + 35, 870, str(ceili(stats[i])) + "/100", 18, PAPER, MONO)
		a += 135
	glyph("mass", x + 429, 883, 24, MUTED)
	t(x + 459, 868, "%.1f кг" % [p.mass()], 20, BAD if p.mass() > 38.0 else PAPER, SEMI, 106)
	if not p.in_raid:
		button("auto_fit", Rect2(x, 922, 278, 53), "Автоподбор", 0, "bag")
		if p.ready_weapon(): button("service", Rect2(x + 289, 922, 268, 53), "Снарядить", 0, "bullet")
		else: button("aid", Rect2(x + 289, 922, 268, 53), "Резерв", 3, "cross")
	else:
		var y = 938
		var edge = key_legend(x, y, cfg.label("bandage"), "Бинт")
		edge = key_legend(edge, y, cfg.label("heal"), "Лечение")
		key_legend(edge, y, cfg.label("food"), "Еда / вода")

func health_overview(x):
	var hit = r.vitals.damage if p.in_raid else [0, 0, 0, 0, 0, 0]
	var pos = Vector2(x + 140, 229)
	doll(pos, 436, hit, PAPER)
	var names = ["Голова", "Корпус", "Левая рука", "Правая рука", "Левая нога", "Правая нога"]
	for i in 6:
		var y = 215 + i * 79
		var a = x + 274
		var dmg = hit[i]
		t(a, y, names[i], 21, HI, SEMI)
		t(a + 161, y + 1, "В норме" if dmg < 0.5 else "−%d ОЗ" % roundi(dmg), 18, COOL if dmg < 0.5 else BAD, UI, 115, END)
		meter(a, y + 36, 272, 4.0, clampf(1.0 - dmg / 45.0, 0.0, 1.0), COOL if dmg < 0.5 else BAD)
	var info = "На базе состояние восстанавливается автоматически."
	if p.in_raid:
		info = "Двойной щелчок по аптечке начнёт лечение."
		if r.vitals.bleeding > 0.0: info = "Кровотечение. Нажмите " + cfg.label("bandage") + " в рейде для перевязки."
	paragraph(x, 715, 546, info, 20, PAPER)

func belongings():
	var x = 686
	var right = 1155
	var g = right - PERSON_STEP * 6
	t(x, 113, "Карманы", 23, HI, SEMI)
	inventory_grid("pocket", x, 156, PERSON_STEP)
	var safe_x = right - 106
	glyph("lock", safe_x + 12, 127, 20, COOL)
	t(safe_x + 31, 113, "Сейф", 22, COOL, SEMI)
	inventory_grid("safe", safe_x, 156, PERSON_STEP)
	t(x, 228, "В сейфе вещи переживут рейд", 18, MUTED, UI, 350)
	var y = 275.0
	for pair in [["rig", "vest"], ["pack", "bag"]]:
		var dim = p.dimensions(pair[1])
		var slots = dim.x * dim.y
		var used = p.count_cells(pair[1])
		var title = SLOTS[pair[0]]
		t(x, y, title, 22, HI, SEMI)
		t(x + 290, y + 4, "%d / %d" % [used, slots], 17, MUTED, MONO, right - x - 290, END)
		y += 37
		gear_slot(pair[0], x, y, 131, 125 if pair[0] == "rig" else 147, "", false)
		inventory_grid(pair[1], g, y, PERSON_STEP)
		y += maxf(126, dim.y * PERSON_STEP) + 18
	if y < 914:
		solid(x, y, right - x, 1, EDGE)
		var keys = ["wrap", "kit", "water"]
		var names = ["bandage", "heal", "food"]
		for i in 3:
			var it = p.find(keys[i])
			if p.in_raid: it = r.vitals.quick(i + 4)
			var ax = x + i * 160
			keycap(ax, y + 22, cfg.label(names[i]), 31, MUTED)
			if not it.is_empty():
				photo(icon_tex(it.key), Rect2(ax + 43, y + 14, 63, 49))
				t(ax + 106, y + 26, "×%d" % int(p.amount(it.key)), 17, MUTED, MONO)
			else: t(ax + 53, y + 23, "—", 21, FAINT)

func storage_summary():
	var x = 1231
	topic(x, 111, 611, "В районе", "РЕЙД %03d" % p.raid_seq)
	var q = p.selected_task()
	if not q.is_empty():
		t(x, 191, "ПОРУЧЕНИЕ   /   " + q.area.to_upper(), 17, AMBER, MONO)
		t(x, 230, q.title, 29, HI, SEMI)
		paragraph(x, 290, 594, q.hint, 21, PAPER)
		button("nav/journal", Rect2(x, 446, 240, 52), "Все поручения", 5, "task")
	topic(x, 556, 611, "Эвакуация", clock(RAID.LIMIT - r.elapsed))
	var y = 635.0
	for id in r.exits():
		var ex = RAID.EXITS[id]
		glyph("exit", x + 14, y + 16, 25, COOL if ex.open <= r.elapsed else MUTED)
		t(x + 46, y, ex.name, 23, HI, SEMI)
		t(x + 459, y, "%d м" % r.exit_distance(id), 21, PAPER, MONO, 145, END)
		t(x + 46, y + 36, "Открыто" if ex.open <= r.elapsed else "Доступно через " + clock(ex.open - r.elapsed), 19, COOL if ex.open <= r.elapsed else YELLOW)
		y += 99.0
	button("nav/plan", Rect2(x, 902, 293, 57), "Открыть карту", 0, "map")

func locker():
	deck(0.91)
	boxes.clear()
	card_items.clear()
	solid(646, 114, 1, 851, LINE)
	solid(1192, 114, 1, 851, LINE)
	paperdoll()
	belongings()
	if p.in_raid and p.active.is_empty(): storage_summary()
	else: storage()
	bottom("", true)
	var x = 254
	x = key_legend(x, 1020, "Shift + ЛКМ", "Перенести")
	x = key_legend(x, 1020, "R", "Повернуть")
	x = key_legend(x, 1020, "ПКМ", "Действия")
	if p.in_raid:
		if not p.active.is_empty(): key_legend(x, 1020, cfg.label("interact"), "Забрать всё")
	else: key_legend(x, 1020, "Ctrl + ЛКМ", "Разделить")

func mouse_down_item(item):
	hand = item
	dragging = false
	hand_rotated = item.rot
	grab_start = ptr
	var rect = card_items.get(item.uid, Rect2(ptr - Vector2(24, 24), Vector2(48, 48)))
	mouse_offset = (ptr - rect.position) / rect.size

func spin():
	if not hand.is_empty():
		dragging = true
		hand_rotated = not hand_rotated
		mouse_offset = Vector2(1.0 - mouse_offset.y, mouse_offset.x) if hand_rotated else Vector2(mouse_offset.y, 1.0 - mouse_offset.x)
		tap("tap", 0.54)
		queue_redraw()
	elif not info_item.is_empty():
		confirm(p.rotate(info_item))
		cancel_info()
	elif hovered.begins_with("item/"):
		var it = p.by_id(int(hovered.get_slice("/", 1)))
		if not it.is_empty(): confirm(p.rotate(it))

func pointer_target():
	if hand.is_empty() or not dragging: return {}
	var dims = db.size(hand, hand_rotated)
	for loc in boxes:
		var area = boxes[loc]
		if not area.rect.has_point(ptr): continue
		if area.step == 0:
			var ok = p.valid_slot(hand, loc) and p.can_remove(loc, hand) and p.can_remove(hand.loc, p.worn(loc))
			return {"loc": loc, "cell": Vector2i.ZERO, "ok": ok, "rect": area.rect}
		var relative = (ptr - area.rect.position) / area.step
		var grid_point = Vector2i((relative - Vector2(dims) * mouse_offset).round())
		grid_point.x = clampi(grid_point.x, 0, maxi(0, area.dims.x - dims.x))
		grid_point.y = clampi(grid_point.y + area.scroll, 0, maxi(0, area.dims.y - dims.y))
		var other = p.occupant(loc, grid_point)
		var ok = p.fits(hand, loc, grid_point, hand_rotated, other.get("uid", -1))
		if not other.is_empty() and other.uid != hand.uid:
			if p.compatible(hand, other): ok = true
			elif ok: ok = p.fits(other, hand.loc, Vector2i(hand.x, hand.y), hand.rot, hand.uid)
		var b = Rect2(area.rect.position + Vector2(grid_point - Vector2i(0, area.scroll)) * area.step, Vector2(dims) * area.step)
		var partial = b.intersection(area.rect)
		return {"loc": loc, "cell": grid_point, "ok": ok, "rect": partial}
	return {}

func move_held():
	if drag_bar:
		var max_scroll = scroll_max()
		var h = STORAGE_BOX.size.y
		stash_scroll = clampi(roundi((ptr.y - STORAGE_BOX.position.y - bar_grab) * max_scroll / (h - h * 12.0 / maxf(12.001, p.dimensions(storage_loc()).y))), 0, max_scroll)
	if hand.is_empty(): return
	if grab_start.distance_to(ptr) > 5.0 and not dragging:
		dragging = true
		tap("zip", 0.53)

func begin_bar():
	var dim = p.dimensions(storage_loc())
	var thumb = STORAGE_BOX.size.y * 12.0 / dim.y
	var ay = STORAGE_BOX.position.y + (STORAGE_BOX.size.y - thumb) * stash_scroll / maxf(1.0, scroll_max())
	drag_bar = true
	bar_grab = ptr.y - ay if ptr.y > ay and ptr.y < ay + thumb else thumb * 0.5
	move_held()

func release_item():
	if hand.is_empty(): return
	if dragging:
		var hit = pointer_target()
		if not hit.is_empty():
			confirm(p.try_move(hand, hit.loc, hit.cell, hand_rotated, true))
	elif page == "market": choose_sale(hand)
	else: open_info(hand)
	clear_grip()

func grab_preview():
	if not dragging or hand.is_empty() or not p.contains_item(hand): return
	var t0 = pointer_target()
	if not t0.is_empty():
		var c = COOL if t0.ok else BAD
		draw_rect(t0.rect, shade(c, 0.27))
		stroke(t0.rect, c, 2.0)
		notch(t0.rect, c, 10, 3.0)
	var s = Vector2(db.size(hand, hand_rotated)) * 57.0
	var origin = ptr - s * mouse_offset
	var rect = Rect2(origin, s)
	tile(hand, rect, rect, false, true)

func open_info(it):
	if not p.contains_item(it): return
	clear_grip()
	pick_pos = ptr
	info_item = it
	context_ref = it.uid
	zones.clear()
	pressed = ""
	held_mouse = false
	queue_redraw()

func details(it, actions = false):
	var d = db.info(it)
	var tint = TIER[d.tier]
	var color = HI if d.tier == 0 else tint
	var options = []
	var part = p.held(it)
	var is_loan = it.get("issue", false)
	var market = page == "market"
	if actions:
		if p.in_raid and part and d.cat in ["med", "food"]: options.append(["use", "Применить"])
		if d.has("slot") and it.loc not in p.GEAR: options.append(["equip", "Экипировать"])
		if it.loc in ["stash", "loot"]: options.append(["quick", "Забрать"])
		elif not p.in_raid: options.append(["quick", "На склад"])
		elif not p.active.is_empty(): options.append(["quick", "Оставить"])
		else: options.append(["quick", "Переложить"])
		if it.loc not in p.GEAR and d.w != d.h: options.append(["rotate", "Повернуть"])
		if it.n > 1: options.append(["split", "Разделить"])
		if d.cat == "arms":
			if not p.in_raid or (part and r.arms.last_uid == it.uid):
				if it.rounds < d.capacity:
					if it.rounds == 0:
						for k in db.options(it):
							if p.amount(k, p.in_raid) > 0: options.append(["load/" + k, "Зарядить " + db.info(k).short])
					else: options.append(["load", "Зарядить"])
				if not p.in_raid and it.rounds > 0 and not is_loan: options.append(["unload", "Разрядить"])
		if not p.in_raid and it.has("hp") and it.hp < d.durability: options.append(["repair", "Ремонт " + money(p.repair_cost(it))])
		if it.loc == "stash" and not p.in_raid and not is_loan: options.append(["sell", "Продать " + money(db.value(it))])
		if not p.in_raid: options.append(["discard", "Удалить"])
	var n = ceili(options.size() * 0.5)
	var height = 323 + (59 * n + 16 if actions else 0)
	var width = 530 if actions else 500
	var anchor = pick_pos if actions else ptr
	var origin = anchor + Vector2(19.0, 20.0)
	if origin.x + width > 1873: origin.x = anchor.x - width - 19.0
	origin.y = clampf(origin.y, 90.0, 1033.0 - height)
	var rect = Rect2(origin, Vector2(width, height))
	var x = rect.position.x + 23
	var y = rect.position.y + 18
	if actions:
		zones.clear()
		draw_rect(viewport_box, Color(0, 0, 0, 0.24))
		mark("ctx", rect)
	draw_rect(rect.grow(6), Color(0, 0, 0, 0.31))
	draw_rect(rect, Color("171d1efc"))
	fade(Rect2(rect.position, Vector2(width, 118)), shade(tint, 0.17), shade(tint, 0.0))
	stroke(rect, shade(tint, 0.72), 1.5)
	solid(x - 23, y - 18, width, 3, tint)
	var qty = "  ×%d" % it.n if it.n > 1 else ""
	t(x, y, ellipsis(d.title + qty, width - 69, 24, SEMI), 24, HI, SEMI)
	if actions: icon_button("option/close", "close", Rect2(x + width - 74, y - 9, 44, 47))
	t(x, y + 42, db.category[d.cat] + "   /   " + db.grades[d.tier], 18, color, SEMI, width - 180)
	photo(icon_tex(it.key), Rect2(x + width - 157, y + 33, 107, 92))
	t(x, y + 82, w_caption(it) + "    •    %d × %d" % [d.w, d.h], 19, MUTED, MONO)
	solid(x, y + 129, width - 46.0, 1, LINE)
	paragraph(x, y + 143, width - 48, d.desc, 18, PAPER, UI, 23, 3)
	var extra = kind_text(d)
	t(x, y + 217, ellipsis(extra, width - 46, 18, SEMI), 18, YELLOW, SEMI)
	var caption = "Выданный предмет" if is_loan else "Цена скупки   " + money(db.value(it))
	t(x, y + 259, caption, 19, COOL if not is_loan else MUTED, SEMI)
	if it.has("rounds"):
		t(x, y + 259, "%s   %d / %d" % [db.info(it.loaded).short, it.rounds, d.capacity], 18, PAPER, UI, width - 46, END)
	elif it.has("hp"): t(x, y + 259, "Ресурс  %d / %d" % [it.hp, d.durability], 18, PAPER, UI, width - 46, END)
	for j in options.size():
		var q = options[j]
		var style = 2 if q[0] == "discard" else (3 if q[0] in ["sell", "use", "equip"] else 0)
		button("option/" + q[0], Rect2(x + (j % 2) * 246, y + 296 + int(j / 2) * 59, 237, 49), q[1], style, "", true, 19)

func overlay_inventory():
	if dragging: grab_preview()
	elif not info_item.is_empty():
		ui_interactive = true
		details(info_item, true)
	elif hovered.begins_with("item/") and htime > 0.37 and hand.is_empty():
		var obj = p.by_id(int(hovered.get_slice("/", 1)))
		if not obj.is_empty(): details(obj)

func quick_click(it, event):
	if it.is_empty(): return
	if event.shift_pressed: confirm(p.quick(it))
	elif event.ctrl_pressed: confirm(p.split_stack(it))
	elif event.double_click:
		if p.in_raid and p.held(it) and db.info(it).cat in ["med", "food"]: use_item(it)
		elif db.info(it).has("slot") and it.loc not in p.GEAR: confirm(p.equip(it))
		else: confirm(p.quick(it))
		clear_grip()
		cancel_info()
	elif page == "market": choose_sale(it)
	else: mouse_down_item(it)

func use_item(it):
	if p.in_raid and r.use(it): nav("game")

func load_gun(it, preferred = ""):
	if not p.in_raid:
		confirm(p.top_up(it, preferred), "Магазин пополнен", "magin")
	elif r.arms.last_uid == it.uid:
		if r.arms.reload(preferred): nav("game")
		elif r.arms.busy: notice("Закончите текущее действие")

func load_everything():
	var n = 0
	for loc in ["primary", "secondary", "pistol"]:
		var weapon = p.worn(loc)
		if not weapon.is_empty() and weapon.rounds < db.info(weapon).capacity and p.top_up(weapon): n += 1
	if n == 0: notice("Магазины полны или нет подходящих патронов")
	else:
		notice("Пополнено магазинов · %d" % n)
		tap("magin", 0.77)

func sell_one(it):
	var value = db.value(it)
	var title = db.info(it).short
	if confirm(p.sell(it), title + "    +" + money(value), "cash"): sell_uid = -1

func dispatch_option(key, arg = ""):
	var it = info_item
	cancel_info()
	if not p.contains_item(it): return
	match key:
		"use": use_item(it)
		"quick": confirm(p.quick(it))
		"unload": confirm(p.unload(it), "Патроны на складе", "magout")
		"load": load_gun(it, arg)
		"equip": confirm(p.equip(it))
		"rotate": confirm(p.rotate(it))
		"split": confirm(p.split_stack(it))
		"repair": confirm(p.repair(it), "Ресурс восстановлен", "cash")
		"sell": sell_one(it)
		"discard": ask("discard")

func take_everything():
	var n = p.take_all()
	if n > 0:
		tap("zip")
		if p.at("loot").is_empty():
			nav("game")
			app.say("Получено предметов · %d" % n)
		else: notice("Взято · %d. Остальные вещи не поместились" % n)
	else: notice("Нет свободного места" if p.at("loot").size() > 0 else "Пусто", true)

func gear_command(kind, key, cmd):
	match kind:
		"armor_tab": gear_health = key == "health"
		"take_all": take_everything()
		"auto_fit": confirm(p.recover_loadout(), "Снаряжение подобрано", "equip")
		"aid": confirm(p.aid(), "Выдан резервный комплект", "equip")
		"service": load_everything()
		"sort":
			confirm(p.sort_bag(storage_loc()), "Предметы уплотнены")
			stash_scroll = 0
		"option": dispatch_option(key, cmd.get_slice("/", 2))
		"category":
			shop_category = int(key)
			shop_scroll = 0
			shop_sell = false
			shop_count = 1
			stock_update()
			shop_key = shop_items[0]
		"stock":
			shop_key = key
			shop_count = 1
			shop_sell = false
			sell_uid = -1
		"shop_dec": shop_count = maxi(1, shop_count - 1)
		"shop_inc": shop_count = mini(12, shop_count + 1)
		"shop_carry": shop_carry = not shop_carry
		"buy":
			if confirm(p.buy(shop_key, shop_count, shop_carry), "Покупка добавлена " + ("в снаряжение" if shop_carry else "на склад"), "cash"):
				shop_count = 1
		"sell":
			var it = p.by_id(sell_uid)
			if not it.is_empty(): sell_one(it)
			shop_sell = false
		"back_buy":
			sell_uid = -1
			shop_sell = false

func choose_sale(it):
	if it.loc != "stash": return
	if it.issue:
		notice("Выданные вещи нельзя продать", true)
		return
	sell_uid = it.uid
	shop_sell = true
	tap("tap", 0.51)

func stock_update():
	shop_items = []
	for key in db.shop:
		if db.info(key).cat == SHOP_CATS[shop_category]: shop_items.append(key)

func vendor():
	deck(0.92)
	boxes.clear()
	card_items.clear()
	stock_update()
	solid(1192, 115, 1, 846, LINE)
	var x = 52
	t(x, 106, "Снабжение", 27, HI, SEMI)
	t(x + 179, 115, "Склад № 4   /   Ключи", 18, MUTED, MONO)
	var tx = x
	for j in 5:
		var text = db.category[SHOP_CATS[j]]
		tx = ping("category/%d" % j, ["target", "bullet", "shield", "cross", "energy"][j], text, tx, 159, [172, 177, 231, 208, 212][j], not shop_sell and shop_category == j)
	solid(x, 210, 1087, 1, LINE)
	var list_height = 5
	shop_scroll = clampi(shop_scroll, 0, maxi(0, ceili(float(shop_items.size()) / 2.0) - list_height))
	for j in range(10):
		var i = j + 2 * shop_scroll
		if i >= shop_items.size(): break
		var key = shop_items[i]
		var d = db.info(key)
		var col = TIER[d.tier]
		var rect = Rect2(x + 289 * (j % 2), 235 + 146 * int(j / 2), 277, 134)
		var hot = mark("stock/" + key, rect)
		var active = key == shop_key and not shop_sell
		draw_rect(rect, Color("151a1bdd"))
		fade(rect, shade(col, 0.16 if active else 0.07), shade(col, 0.025))
		stroke(rect, AMBER if active else (HI if hot else EDGE), 2.0)
		solid(rect.position.x + 2, rect.end.y - 4, rect.size.x - 4, 2, col)
		var tx0 = rect.position.x + 10
		var ty = rect.position.y + 6
		t(tx0 + 2, ty, d.short, 19, HI, SEMI)
		if d.get("portion", 1) > 1: t(tx0, ty + 1, "×%d" % d.portion, 17, MUTED, MONO, 252, END)
		var ext = Rect2(tx0, ty + 19, 247, 80)
		photo(icon_tex(key), ext)
		t(tx0, ty + 93, money(p.shop_cost(key)), 18, col if d.tier > 0 else PAPER, SEMI, 251, END)
	if shop_items.size() > 10 and shop_scroll < 1:
		t(x, 962, "Ещё товары   •   колесо мыши", 16, MUTED)
	var it = p.by_id(sell_uid)
	if shop_sell and it.is_empty(): shop_sell = false
	if not shop_sell: it = p.shop_item(shop_key)
	var d = db.info(it)
	var color = TIER[d.tier]
	var rx = 651
	fade(Rect2(rx, 235, 499, 305), shade(color, 0.108), shade(INK, 0.09), true)
	photo(icon_tex(it.key), Rect2(rx + 25, 260, 442, 211))
	t(rx + 7, 499, db.grades[d.tier] + "   /   " + db.category[d.cat], 19, color, SEMI)
	t(rx + 307, 500, "%d×%d  •  %s" % [d.w, d.h, w_caption(it)], 17, MUTED, MONO, 181, END)
	t(rx + 7, 536, ellipsis(d.title, 478, 28, SEMI), 28, HI, SEMI)
	paragraph(rx + 7, 594, 480, d.desc, 19, PAPER, UI, 26, 4)
	paragraph(rx + 7, 707, 480, kind_text(d), 19, YELLOW, SEMI, 25, 2)
	if not shop_sell and d.cat == "arms": t(rx + 7, 761, "Оружие продаётся без патронов", 18, MUTED)
	if not shop_sell:
		var x0 = rx + 6
		var cost = p.shop_cost(shop_key) * shop_count
		button("shop_carry", Rect2(x0, 817, 248, 49), "В снаряжение" if shop_carry else "На склад", 5, "bag" if shop_carry else "box", true, 19)
		button("shop_dec", Rect2(x0 + 280, 817, 53, 49), "−", 0, "", shop_count > 1, 23)
		label(Rect2(x0 + 337, 817, 84, 49), str(shop_count), 23, HI, MONO)
		button("shop_inc", Rect2(x0 + 424, 817, 53, 49), "+", 0, "", shop_count < 12, 23)
		button("buy", Rect2(x0, 895, 477, 70), "КУПИТЬ    " + money(cost), 1, "arrow", p.cash >= cost)
		if p.cash < cost: t(rx + 6, 776, "Недостаточно денег", 18, BAD)
	else:
		button("back_buy", Rect2(rx + 7, 817, 477, 49), "Вернуться к покупке", 0, "prev")
		button("sell", Rect2(rx + 7, 895, 477, 70), "ПРОДАТЬ    " + money(db.value(it)), 1, "arrow")
	storage()
	bottom("Торговец выкупает только вещи со склада. Выданное снаряжение продаже не подлежит.")
