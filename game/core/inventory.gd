class_name KInventory
extends RefCounted


const Catalog = preload("res://core/catalog.gd")
const GEAR = Catalog.EQUIPMENT
const CARRY = Catalog.CARRY
const ON_PERSON = ["vest", "pocket", "bag"]
const STORAGE = ["stash", "bag", "vest", "pocket", "safe", "loot"]
const DEPENDENT = {"pack": "bag", "rig": "vest"}
const STANDARD = Catalog.STANDARD
const STASH_HEIGHT = 32
const LOOT_HEIGHT = 18
var db = Catalog.new()
var items = []
var next_id = 1
var active = {}
var in_raid = false
var last_error = ""
var version = 0
var cash = 0
var dirty = false

func fail(why: String) -> bool:
	last_error = why
	return false

func changed():
	last_error = ""
	version += 1
	dirty = true

func assign(it):
	it.uid = next_id
	next_id += 1
	return it

func make(key, n = 1):
	return assign(db.empty(key, n))

func by_id(id):
	for it in items:
		if it.uid == id: return it
	return {}

func at(loc):
	var result = []
	for it in items:
		if it.loc == loc: result.append(it)
	return result

func contains_item(it):
	return it is Dictionary and not it.is_empty() and is_same(by_id(it.uid), it)

func held(it) -> bool:
	return it.loc in GEAR or it.loc in CARRY

func worn(loc):
	for it in items:
		if it.loc == loc: return it
	return {}

func find(key, carried = true):
	for loc in ["pocket", "vest", "bag", "safe", "primary", "secondary", "pistol", "armor", "helmet", "rig", "pack", "stash"]:
		if loc == "stash" and carried: continue
		for it in items:
			if it.loc == loc and it.key == key: return it
	return {}

func amount(key, carried = true) -> int:
	var total = 0
	for it in items:
		if it.key == key and (held(it) or (not carried and it.loc == "stash")): total += it.n
	return total

func dimensions(loc: String) -> Vector2i:
	match loc:
		"stash": return Vector2i(10, STASH_HEIGHT)
		"pocket": return Vector2i(4, 1)
		"safe": return Vector2i(2, 2)
		"loot": return Vector2i(10, LOOT_HEIGHT)
		"vest", "bag":
			var gear = worn("rig" if loc == "vest" else "pack")
			return Vector2i(6, db.items[gear.key].rows if not gear.is_empty() else 0)
	return Vector2i.ZERO

func mass() -> float:
	var grams = 0.0
	for it in items:
		if held(it): grams += db.weight(it)
	return grams / 1000.0

func value(carried = true):
	var total = 0
	for it in items:
		if held(it) if carried else it.loc == "stash": total += db.value(it)
	return total

func count_cells(loc):
	var total = 0
	for it in at(loc):
		var d = db.items[it.key]
		total += d.w * d.h
	return total

func valid_slot(it, loc) -> bool:
	var d = db.items[it.key]
	if loc in ["primary", "secondary"]: return d.get("slot", "") == "long"
	return loc in GEAR and d.get("slot", "") == loc

func allowed(it, loc) -> bool:
	if in_raid and loc == "stash": return false
	if loc == "loot" and active.is_empty(): return false
	if loc in GEAR: return valid_slot(it, loc)
	if loc == "safe" and db.items[it.key].cat in ["arms", "gear"]: return false
	return loc in STORAGE

func rect(it):
	return Rect2i(Vector2i(it.x, it.y), db.size(it))

func occupant(loc, p):
	for a in items:
		if a.loc == loc and rect(a).has_point(p): return a
	return {}

func fits(it, loc, p: Vector2i, rot: bool, other_id = -1) -> bool:
	if not allowed(it, loc): return false
	if loc in GEAR:
		var occupant_item = worn(loc)
		return occupant_item.is_empty() or occupant_item.uid == it.uid or occupant_item.uid == other_id
	var cell = Rect2i(p, db.size(it, rot))
	if not Rect2i(Vector2i.ZERO, dimensions(loc)).encloses(cell): return false
	for a in items:
		if a.loc != loc or a.uid == it.uid or a.uid == other_id: continue
		if rect(a).intersects(cell): return false
	return true

func space(it, loc, other_id = -1):
	if not allowed(it, loc): return {}
	if loc in GEAR: return {"loc": loc, "p": Vector2i.ZERO, "rot": false} if fits(it, loc, Vector2i.ZERO, false, other_id) else {}
	var dims = dimensions(loc)
	var taken = []
	for a in items:
		if a.loc == loc and a.uid != it.uid and a.uid != other_id: taken.append(rect(a))
	var rotations = [it.rot] if db.items[it.key].w == db.items[it.key].h else [it.rot, not it.rot]
	for rot in rotations:
		var size = db.size(it, rot)
		if size.x > dims.x or size.y > dims.y: continue
		for y in range(dims.y - size.y + 1):
			var x = 0
			while x <= dims.x - size.x:
				var cell = Rect2i(x, y, size.x, size.y)
				var next_x = x
				for obstacle in taken:
					if cell.intersects(obstacle):
						next_x = obstacle.end.x
						break
				if next_x == x: return {"loc": loc, "p": Vector2i(x, y), "rot": rot}
				x = next_x
	return {}

func put(it, loc, p = Vector2i.ZERO, rot = false):
	it.loc = loc
	it.x = p.x if loc in STORAGE else 0
	it.y = p.y if loc in STORAGE else 0
	it.rot = rot and loc in STORAGE

func put_free(it, locations, other_id = -1):
	for loc in locations:
		var s = space(it, loc, other_id)
		if s.is_empty(): continue
		put(it, loc, s.p, s.rot)
		return true
	return false

func compatible(a, b):
	return a.uid != b.uid and a.key == b.key and a.issue == b.issue and db.items[a.key].stack > b.n

func merge(a, b):
	var count = mini(a.n, db.items[b.key].stack - b.n)
	var found = mini(a.found, count)
	b.n += count
	b.found += found
	a.n -= count
	a.found -= found
	if a.n < 1: items.erase(a)

func can_remove(slot, replacement = {}):
	if not slot in DEPENDENT: return true
	var rows = 0 if replacement.is_empty() else db.items[replacement.key].get("rows", 0)
	for a in at(DEPENDENT[slot]):
		if replacement.get("uid", -1) == a.uid: continue
		if rect(a).end.y > rows: return false
	return true

func from_locker(it):
	return (in_raid and it.loc == "stash") or it.loc == "loot" and active.is_empty()

func try_move(it, loc, p = Vector2i.ZERO, rot = null, auto_swap = false):
	if not contains_item(it) or from_locker(it): return fail("Предмет недоступен")
	if not allowed(it, loc):
		if loc == "safe": return fail("В сейфе нельзя хранить оружие и экипировку")
		return fail("Не подходит для этого места")
	var turn = it.rot if rot == null else rot
	var other = worn(loc) if loc in GEAR else occupant(loc, p)
	if not other.is_empty() and other.uid == it.uid: other = {}
	if not other.is_empty() and compatible(it, other):
		merge(it, other)
		changed()
		return true
	if it.loc != loc and (not can_remove(it.loc, other) or not can_remove(loc, it)):
		return fail("Сначала освободите нижние ячейки снаряжения")
	if not fits(it, loc, p, turn, other.get("uid", -1)): return fail("Не хватает места")
	var target = {}
	if not other.is_empty():
		var old = Vector2i(it.x, it.y)
		if fits(other, it.loc, old, it.rot, it.uid):
			target = {"loc": it.loc, "p": old, "rot": it.rot}
			if loc == it.loc and Rect2i(old, db.size(other, it.rot)).intersects(Rect2i(p, db.size(it, turn))): target = {}
		if target.is_empty() and auto_swap and loc in GEAR:
			for area in (["stash"] if not in_raid else ["bag", "vest", "pocket", "loot"]):
				if DEPENDENT.get(loc, "") == area: continue
				target = space(other, area, it.uid)
				if not target.is_empty(): break
		if target.is_empty(): return fail("Освободите место для замены")
		if DEPENDENT.get(loc, "") == target.loc:
			var lim = db.items[it.key].get("rows", 0)
			if target.p.y + db.size(other, target.rot).y > lim: return fail("Переложите снаряжение в другую секцию")
		if DEPENDENT.get(it.loc, "") == loc:
			var max_rows = db.items[other.key].get("rows", 0)
			if p.y + db.size(it, turn).y > max_rows: return fail("Переложите снаряжение в другую секцию")
	if not other.is_empty(): put(other, target.loc, target.p, target.rot)
	put(it, loc, p, turn)
	changed()
	return true

func transfer(it, locations):
	if not contains_item(it) or from_locker(it): return fail("Предмет недоступен")
	if not can_remove(it.loc): return fail("Сначала освободите снаряжение")
	var partial = false
	for loc in locations:
		if not allowed(it, loc): continue
		if loc in STORAGE and db.items[it.key].stack > 1:
			for other in at(loc):
				if compatible(it, other):
					merge(it, other)
					partial = true
					if it.n < 1:
						changed()
						return true
		if put_free(it, [loc]):
			changed()
			return true
	if partial:
		changed()
		return true
	return fail("Нет свободных ячеек")

func targets(it, with_equip = true):
	var d = db.items[it.key]
	var dest = []
	if with_equip and d.has("slot"):
		var slots = ["primary", "secondary"] if d.slot == "long" else [d.slot]
		for slot in slots:
			if worn(slot).is_empty(): dest.append(slot)
	if d.cat in ["med", "ammo", "food", "access"]: dest.append_array(["pocket", "vest", "bag"])
	else: dest.append_array(["bag", "vest", "pocket"])
	return dest

func quick(it):
	if it.loc == "loot" or it.loc == "stash": return transfer(it, targets(it))
	if in_raid:
		if not active.is_empty(): return transfer(it, ["loot"])
		var dest = targets(it, false)
		dest.erase(it.loc)
		return transfer(it, dest)
	return transfer(it, ["stash"])

func equip(it, selection = ""):
	var d = db.info(it)
	if not d.has("slot"): return fail("Нельзя надеть этот предмет")
	var slot = d.slot
	if slot == "long":
		slot = "secondary" if not worn("primary").is_empty() and worn("secondary").is_empty() else "primary"
		if selection in ["primary", "secondary"]: slot = selection
	return try_move(it, slot, Vector2i.ZERO, false, true)

func rotate(it):
	if not it.loc in STORAGE: return fail("Нельзя повернуть снаряжение")
	if not fits(it, it.loc, Vector2i(it.x, it.y), not it.rot): return fail("Места для поворота нет")
	it.rot = not it.rot
	changed()
	return true

func split_stack(it, count = 0):
	if not contains_item(it) or it.n < 2 or not it.loc in STORAGE: return fail("Неделимый предмет")
	var c = clampi(count if count > 0 else int(it.n / 2.0), 1, it.n - 1)
	var part = assign(it.duplicate())
	if not put_free(part, [it.loc]): return fail("Рядом нет места для второй стопки")
	part.n = c
	part.found = mini(it.found, c)
	it.n -= c
	it.found -= part.found
	items.append(part)
	changed()
	return true

func sort_bag(loc = "stash"):
	if (in_raid and loc == "stash") or not loc in STORAGE: return fail("Недоступно")
	var list = at(loc)
	list.sort_custom(func(a, b):
		var da = db.info(a)
		var dbb = db.info(b)
		var area = da.w * da.h - dbb.w * dbb.h
		if area != 0: return area > 0
		if da.cat != dbb.cat: return da.cat < dbb.cat
		if da.tier != dbb.tier: return da.tier > dbb.tier
		if a.key != b.key: return a.key < b.key
		return a.uid < b.uid)
	var prior = {}
	for a in list:
		prior[a.uid] = [Vector2i(a.x, a.y), a.rot]
		a.loc = ""
		a.rot = false
	for a in list:
		if not put_free(a, [loc]):
			for b in list: put(b, loc, prior[b.uid][0], prior[b.uid][1])
			return fail("Не удалось уплотнить вещи")
	changed()
	return true

func grant(key, n, locations, free = false):
	var it = make(key, n)
	it.issue = free
	if not put_free(it, locations): return {}
	items.append(it)
	changed()
	return it

func consume(it, n = 1):
	if not contains_item(it) or it.n < n or n < 1 or not can_remove(it.loc): return false
	it.n -= n
	it.found = mini(it.found, it.n)
	if it.n == 0: items.erase(it)
	changed()
	return true

func remove_units(key, qty, check_issue = null):
	var left = qty
	for loc in ["pocket", "vest", "bag", "safe"]:
		for i in at(loc):
			if i.key != key or (check_issue != null and i.issue != check_issue): continue
			var n = mini(left, i.n)
			if consume(i, n): left -= n
			if left <= 0: return qty
	return qty - left

func loot_begin(record):
	if not in_raid: return fail("Обыск возможен только в рейде")
	loot_end()
	active = record
	for it in record.contents:
		if it.uid == 0: assign(it)
		if it.loc != "loot" or not fits(it, "loot", Vector2i(it.x, it.y), it.rot):
			if not put_free(it, ["loot"]):
				push_error("Excess cache contents in " + record.get("id", ""))
				continue
		items.append(it)
	record.searched = true
	changed()
	return true

func loot_end():
	if active.is_empty(): return
	var remain = []
	var stored = []
	for it in items:
		if it.loc == "loot": remain.append(it)
		else: stored.append(it)
	active.contents = remain
	active = {}
	items = stored
	changed()

func take_all():
	var take = 0
	for it in at("loot"):
		if quick(it): take += 1
	return take
