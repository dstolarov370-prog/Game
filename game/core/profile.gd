class_name KProfile
extends "res://core/inventory.gd"


const FORMAT = 3
const PROF = "user://profile.json"
const HUD_TAG = "Штиль"
const DIFFICULTIES = ["Дежурство", "Смена", "Блокада"]
var path = PROF
var tracked = "ledger"
var done = []
var stats = {}
var last_result = {}
var load_note = ""
var io_error = ""
var autosave_time = 0.0
var raid_seq = 0
var protected_before = []
var last_area = "motel"
var read_only = false

func defaults():
	next_id = 1
	active = {}
	items = []
	tracked = "ledger"
	done = []
	last_result = {}
	stats = {"trips": 0, "exits": 0, "kills": 0, "profit": 0, "xp": 0, "best": 0, "meters": 0, "shots": 0, "hits": 0, "heads": 0}
	in_raid = false
	raid_seq = 0
	cash = 44700

	for pair in [["k74", "primary"], ["pm", "pistol"], ["armor", "armor"], ["cap", "helmet"], ["rig", "rig"], ["bag", "pack"]]:
		grant(pair[0], 1, [pair[1]])
	for pair in [["wrap", 2], ["kit", 1], ["tablets", 1], ["p", 20]]:
		grant(pair[0], pair[1], ["pocket"])
	for pair in [["ps", 60], ["ps", 30], ["fieldkit", 1], ["water", 1], ["beef", 1]]:
		grant(pair[0], pair[1], ["vest"])
	for pair in [["kedr", 1], ["toz", 1], ["vest", 1], ["pack", 1], ["cap", 1], ["rig", 1], ["p", 60], ["pst", 36], ["buck", 20], ["buck", 8], ["slug", 6], ["pp", 30], ["ps", 60], ["kit", 1], ["fieldkit", 1], ["wrap", 3], ["tablets", 2], ["clot", 1], ["water", 1], ["cola", 1], ["ration", 1], ["beef", 2], ["coffee", 1], ["fish", 1], ["wire", 1], ["phone", 1], ["pliers", 1], ["tape", 1], ["battery", 1], ["radio", 1], ["cash", 1], ["pin", 1], ["gearwheel", 1]]:
		grant(pair[0], pair[1], ["stash"])
	changed()

func rank_level() -> int: return 1 + floori(sqrt(float(stats.xp) / 350.0))

func next_rank() -> int: return int(pow(rank_level(), 2.0) * 350.0)

func selected_task():
	return db.quests.get(tracked, {})

func select_task(id):
	if not id in db.quests or id in done: return fail("Поручение уже закрыто")
	tracked = id
	changed()
	return true

func ready_weapon() -> bool:
	for slot in ["primary", "secondary", "pistol"]:
		var w = worn(slot)
		if w.is_empty(): continue
		if w.rounds > 0: return true
		for key in db.options(w):
			if amount(key) > 0: return true
	return false

func shop_item(key):
	var d = db.items[key]
	var it = db.empty(key, d.get("portion", 1))
	if "rounds" in it: it.rounds = 0
	return it

func shop_cost(key): return db.price(shop_item(key))

func buy(key, count = 1, carry = false):
	if in_raid or not db.items.has(key) or not db.items[key].get("buy", false): return fail("Нет в продаже")
	if count < 1 or count > 12: return fail("Недопустимое количество")
	var cost = shop_cost(key) * count
	if cost > cash: return fail("Недостаточно денег")
	var received = []
	for j in range(count):
		var it = assign(shop_item(key))
		if not put_free(it, targets(it) if carry else ["stash"]):
			for a in received: items.erase(a)
			return fail("Освободите место")
		received.append(it)
		items.append(it)
	cash -= cost
	changed()
	return true

func sell(it):
	if in_raid or not contains_item(it) or it.loc != "stash": return fail("Сначала перенесите вещь на склад")
	if it.issue: return fail("Выданные вещи нельзя продать")
	var value0 = db.value(it)
	items.erase(it)
	cash += value0
	stats.profit += value0
	changed()
	return true

func repair_cost(it):
	if not it.has("hp"): return 0
	var d = db.items[it.key]
	return ceili(0.61 * d.price * (1.0 - it.hp / float(d.durability)))

func repair(it):
	if in_raid or not contains_item(it) or not it.has("hp"): return fail("Ремонт недоступен")
	var cost = repair_cost(it)
	if cost <= 0: return fail("Уже в порядке")
	if cost > cash: return fail("Недостаточно денег")
	cash -= cost
	it.hp = db.items[it.key].durability
	changed()
	return true

func top_up(gun, preferred = ""):
	if not contains_item(gun) or not gun.has("rounds"): return fail("Нужно оружие")
	var d = db.info(gun)
	if gun.rounds == d.capacity: return fail("Магазин полон")
	var key = gun.loaded
	if gun.rounds == 0 and preferred in db.options(gun): key = preferred
	if gun.rounds == 0 and preferred == "" and amount(key, in_raid) == 0:
		for k in db.options(gun):
			if amount(k, in_raid) > 0:
				key = k
				break
	var before = gun.rounds
	for slot in (["pocket", "vest", "bag", "safe"] if in_raid else ["stash", "pocket", "vest", "bag", "safe"]):
		for it in at(slot):
			if it.key != key: continue
			var n = mini(it.n, d.capacity - gun.rounds)
			if n > 0 and consume(it, n):
				gun.loaded = key
				gun.rounds += n
				if it.issue: gun.loan_rounds = gun.get("loan_rounds", 0) + n
			if gun.rounds == d.capacity: break
	if before == gun.rounds: return fail("Нет подходящих патронов")
	changed()
	return true

func unload(gun):
	if not contains_item(gun) or not gun.has("rounds") or gun.rounds < 1: return fail("Магазин пуст")
	if gun.issue or gun.get("loan_rounds", 0) > 0: return fail("Нельзя извлечь выданные патроны")
	var it = grant(gun.loaded, gun.rounds, ["pocket", "vest", "bag"] if in_raid else ["stash"])
	if it.is_empty(): return fail("Нет места для патронов")
	gun.rounds = 0
	changed()
	return true

func recover_loadout():
	if in_raid: return fail("Уже в рейде")
	var before = version
	for category0 in ["pack", "rig", "helmet", "armor", "long", "pistol"]:
		if not worn("primary" if category0 == "long" else category0).is_empty(): continue
		for item in at("stash"):
			if db.items[item.key].get("slot", "") != category0: continue
			if equip(item): break
	for slot in ["primary", "secondary", "pistol"]:
		var gun = worn(slot)
		if gun.is_empty(): continue
		top_up(gun)
		var min_count = db.info(gun).capacity
		if amount(gun.loaded) >= min_count: continue
		for item in at("stash"):
			if item.key == gun.loaded:
				quick(item)
				break
	for k in ["wrap", "kit", "water", "beef"]:
		if amount(k) > 0: continue
		for item in at("stash"):
			if item.key == k:
				quick(item)
				break
	if version > before:
		changed()
		return true
	return fail("На складе нет подходящих вещей")

func aid():
	if in_raid: return fail("Уже в рейде")
	if ready_weapon(): return fail("У вас уже есть исправное оружие с патронами")
	for thing in items:
		if thing.issue and thing.key == "pm" and thing.loc == "stash": return fail("Комплект уже на складе")
	if not worn("pistol").is_empty():
		if worn("pistol").issue:
			worn("pistol").rounds = 8
		elif not transfer(worn("pistol"), ["stash"]): return false
	if worn("pistol").is_empty(): grant("pm", 1, ["pistol"], true)
	if worn("pack").is_empty(): grant("pack", 1, ["pack"], true)
	if amount("p") <= 0: grant("p", 24, ["pocket", "vest", "bag", "stash"], true)
	if amount("wrap") == 0: grant("wrap", 2, ["pocket", "vest", "bag", "stash"], true)
	if amount("kit") == 0: grant("kit", 1, ["pocket", "vest", "bag", "stash"], true)
	changed()
	return true

func discard(it):
	if in_raid or not contains_item(it): return fail("Оставьте предмет в открытом контейнере")
	if not can_remove(it.loc): return fail("Освободите снаряжение")
	items.erase(it)
	changed()
	return true

func embark():
	if in_raid or read_only: return fail("Выход недоступен")
	in_raid = true
	raid_seq += 1
	last_result = {}
	for it in items: it.found = 0
	protected_before = at("safe").duplicate(true)
	changed()
	if not save():
		in_raid = false
		raid_seq -= 1
		return fail(io_error)
	return true

func summary_item(it, qty):
	return {"key": it.key, "n": qty, "value": db.value(it, qty), "rot": false}

func finish(success: bool, report: Dictionary) -> Dictionary:
	if not in_raid: return last_result
	loot_end()
	var lost = []
	var gains = []
	var safe = []
	var retained = []
	var worth = 0
	for it in items:
		var keep = success or it.loc in ["stash", "safe"]
		if it.loc == "safe": safe.append(summary_item(it, it.n))
		if keep:
			if it.found > 0:
				var part = summary_item(it, it.found)
				gains.append(part)
				worth += part.value
			it.found = 0
			retained.append(it)
		else: lost.append(summary_item(it, it.n))
	items = retained
	var bonus = 0
	var xp = report.get("kills", 0) * 76 + report.get("opened", 0) * 21 + floori(report.get("meters", 0) * 0.062)
	var completed = []
	if success:
		stats.exits += 1
		stats.best = maxi(stats.best, worth)
		xp += 320 + mini(580, roundi(worth / 195.0))
		bonus = 1800
		if report.get("called",false) and report.get("point","") == "boat":
			bonus += 3200
			xp += 180
			report["rescue_bonus"] = 3200
		for task in db.tasks:
			if task.id in done: continue
			var paper = find(task.key)
			if paper.is_empty(): continue
			consume(paper)
			completed.append(task.id)
			done.append(task.id)
			bonus += task.reward
			xp += task.xp
			if tracked == task.id: tracked = ""
		if tracked == "":
			for q in db.tasks:
				if not q.id in done:
					tracked = q.id
					break
	else: xp = floori(xp * 0.41)
	stats.trips += 1
	for key in ["kills", "meters", "shots", "hits", "heads"]: stats[key] += int(report.get(key, 0))
	cash += bonus
	stats.profit += bonus
	stats.xp += xp
	in_raid = false
	last_result = report.duplicate(true)
	last_result.merge({"success": success, "losses": lost, "gains": gains, "safe": safe, "value": worth, "xp": xp, "bonus": bonus, "completed": completed, "serial": raid_seq}, true)
	changed()
	save()
	return last_result

func snapshot() -> Dictionary:
	var mine = []
	for it in items:
		if it.loc != "loot": mine.append(it)
	return {"format": FORMAT, "cash": cash, "seq": raid_seq, "next_id": next_id, "items": mine,
		"pending": in_raid, "track": tracked, "done": done, "stats": stats, "last": last_result}

func save() -> bool:
	if path == "":
		dirty = false
		return true
	if read_only: return false
	var pending = path + ".new"
	var old = path + ".bak"
	var tmp = FileAccess.open(pending, FileAccess.WRITE)
	if not tmp:
		io_error = "Запись профиля недоступна"
		return false
	var data = JSON.stringify(snapshot())
	tmp.store_string(data)
	tmp.flush()
	var error = tmp.get_error()
	tmp.close()
	if error != OK or FileAccess.get_file_as_string(pending) != data:
		io_error = "Неполная запись профиля"
		return false
	var main = ProjectSettings.globalize_path(path)
	old = ProjectSettings.globalize_path(old)
	if FileAccess.file_exists(main):
		if DirAccess.rename_absolute(main, old) != OK:
			io_error = "Не удалось сохранить резервную копию"
			return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(pending), main) != OK:
		if FileAccess.file_exists(old): DirAccess.rename_absolute(old, main)
		io_error = "Не удалось заменить профиль"
		return false
	dirty = false
	io_error = ""
	autosave_time = 0.0
	return true

func tick_save(dt):
	if not dirty or read_only: return
	autosave_time += dt
	if autosave_time > (3.0 if in_raid else 0.52):
		autosave_time = 0.0
		save()

func restore(raw) -> bool:
	if not raw is Dictionary or int(raw.get("format", -1)) != FORMAT: return false
	if not raw.get("stats") is Dictionary or not raw.get("items") is Array or not raw.get("done") is Array: return false
	if not raw.has_all(["cash", "seq", "next_id", "track", "pending"]): return false
	items = []
	var ids = {}
	var maxid = 0
	for it in raw.items:
		if not it is Dictionary or not it.has_all(["uid", "key", "x", "y", "rot", "n", "loc", "issue"]): return false
		if not it.key in db.items: return false
		for f in ["uid", "n", "x", "y", "found", "rounds", "loan_rounds", "hp"]:
			if it.has(f):
				if not (it[f] is int or it[f] is float): return false
				it[f] = int(it[f])
		if ids.has(it.uid) or it.uid <= 0: return false
		ids[it.uid] = true
		maxid = maxi(maxid, it.uid)
		var d = db.info(it)
		if it.n < 1 or it.n > d.stack or it.loc == "loot" or not (it.loc in CARRY or it.loc in GEAR or it.loc == "stash"): return false
		if not it.rot is bool or not it.issue is bool: return false
		it.found = clampi(it.get("found", 0), 0, it.n)
		if d.cat == "arms":
			if not it.has_all(["rounds", "loaded", "fire"]) or not it.loaded in db.options(it): return false
			if it.rounds < 0 or it.rounds > d.capacity: return false
		if d.has("durability") and (not "hp" in it or it.hp < 0 or it.hp > d.durability): return false
		items.append(it)
	in_raid = false
	for it in items:
		if not fits(it, it.loc, Vector2i(it.x, it.y), it.rot): return false
	next_id = maxi(maxid + 1, int(raw.next_id))
	raid_seq = int(raw.seq)
	cash = maxi(0, int(raw.cash))
	done = raw.done
	tracked = raw.track
	for field in stats: stats[field] = maxi(0, int(raw.stats.get(field, 0)))
	last_result = raw.get("last", {})
	if not last_result is Dictionary: last_result = {}
	in_raid = raw.pending
	version += 1
	dirty = false
	return true

func open(file_path = PROF):
	path = file_path
	read_only = false
	io_error = ""
	load_note = ""
	defaults()
	if path == "": return true
	var loaded = false
	var exists = false
	for file_name in [path, path + ".new", path + ".bak"]:
		if not FileAccess.file_exists(file_name): continue
		exists = true
		var j = JSON.new()
		if j.parse(FileAccess.get_file_as_string(file_name)) != OK: continue
		if restore(j.data):
			loaded = true
			if file_name != path:
				load_note = "Восстановлен резервный профиль"

				if FileAccess.file_exists(path):
					var source = ProjectSettings.globalize_path(path)
					DirAccess.rename_absolute(source, source + ".corrupt")
				dirty = true
			break
	if not loaded:
		defaults()
		if exists:
			io_error = "Формат профиля не распознан. Запись заблокирована"
			read_only = true
			return false
		return save()
	if in_raid:
		finish(false, {"reason": "Связь прервана", "time": 0, "kills": 0, "opened": 0})
		load_note = "Незавершённый выход учтён как отступление"
	elif dirty: save()
	return true
