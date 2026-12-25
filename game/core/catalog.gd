class_name KCatalog
extends RefCounted

const PATH = "res://data/catalog.json"
const ORDERS = {
	"army": ["arms", "ammo", "ammo", "gear", "army", "army", "med"],
	"ammo": ["ammo", "ammo", "ammo", "ammo", "ammo", "army", "arms"],
	"med": ["med", "med", "med", "med", "food"],
	"home": ["home", "home", "art", "office", "jewel", "tech", "food", "tool"],
	"office": ["office", "office", "office", "tech", "art", "home", "jewel"],
	"food": ["food", "food", "food", "food", "home", "med"],
	"rare": ["jewel", "art", "tech", "arms", "jewel", "office", "army", "gear"],
	"tech": ["tech", "tech", "tool", "tool", "industry", "industry", "home", "army"]
}
const STANDARD = {"545": "ps", "762": "lps", "12": "buck", "918": "p"}
const EARLY = ["p", "ps", "buck", "lps", "pst", "pp", "slug", "sn"]
const EQUIPMENT = ["primary", "secondary", "pistol", "helmet", "armor", "rig", "pack"]
const CARRY = ["pocket", "vest", "bag", "safe"]
const MODES = ["Одиночный", "Автоматический"]
var items = {}
var category = {}
var tasks = []
var grades = []
var tiers = {}
var quests = {}
var shop = []
var checksum = 0

func _init():
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	items = data.items
	category = data.categories
	tasks = data.tasks
	grades = data.rarities
	for cat in category: tiers[cat] = [[], [], [], [], []]
	for key in items:
		var d = items[key]
		for field in ["grams", "price", "tier", "w", "h", "stack", "capacity", "durability", "rows", "portion"]:
			if field in d: d[field] = int(d[field])
		d.key = key
		tiers[d.cat][d.tier].append(key)
		if d.get("buy", false): shop.append(key)
		checksum += d.price
	for q in tasks:
		q.reward = int(q.reward)
		q.xp = int(q.xp)
		quests[q.id] = q

func info(item) -> Dictionary:
	return items[item.key] if item is Dictionary else items[item]

func size(item, rotate = null) -> Vector2i:
	var d = info(item)
	var turn = item.get("rot", false) if item is Dictionary else false
	if rotate != null: turn = rotate
	return Vector2i(d.h, d.w) if turn else Vector2i(d.w, d.h)

func options(gun) -> Array:
	var id = info(gun).get("ammo", "")
	var valid = []
	for key in EARLY:
		if items[key].family == id: valid.append(key)
	return valid

func empty(key, n = 1) -> Dictionary:
	var d = items[key]
	var rec = {"uid": 0, "key": key, "n": clampi(n, 1, d.stack), "loc": "", "x": 0, "y": 0, "rot": false, "found": 0, "issue": false}
	if d.cat == "arms":
		rec.loaded = STANDARD[d.ammo]
		rec.rounds = d.capacity
		rec.fire = d.auto
	if "durability" in d:
		rec.hp = d.durability
	return rec

func weight(rec) -> int:
	var mass = items[rec.key].grams * rec.n
	if "rounds" in rec: mass += rec.rounds * items[rec.loaded].grams
	return int(mass)

func value(rec, count = -1) -> int:
	var d = info(rec)
	var n = rec.n if count < 0 else count
	if rec.get("issue", false): return 0
	var v = d.price * n
	if "hp" in rec: v = roundi(v * (0.16 + 0.84 * float(rec.hp) / d.durability))
	if "rounds" in rec: v += rec.rounds * items[rec.loaded].price
	var rate = 0.57 if d.cat in ["ammo", "arms", "gear", "med", "food"] else 0.79
	return roundi(v * rate)

func price(rec) -> int:
	var d = info(rec)
	return int(d.price * rec.n + rec.get("rounds", 0) * items.get(rec.get("loaded", ""), {}).get("price", 0))

func special(kind):
	if kind == "frontdesk": return "key107"
	return quests.get(kind, {}).get("key", "")

func roll(pool, rng: RandomNumberGenerator) -> String:
	var cats = ORDERS[pool]
	var which = cats[rng.randi_range(0, cats.size() - 1)]
	return pick(which, rng, pool == "rare")

func pick(which, rng: RandomNumberGenerator, rich = false) -> String:


	var t = tiers[which]
	var odds = [51.7, 29.0, 14.3, 4.35, 0.65] if not rich else [8.5, 24.0, 44.0, 20.3, 3.2]
	var total = 0.0
	for n in 5:
		if t[n].size() > 0: total += odds[n]
	var result = rng.randf() * total
	for n in 5:
		if t[n].is_empty(): continue
		result -= odds[n]
		if result <= 0.0: return t[n][rng.randi_range(0, t[n].size() - 1)]
	return t[4].back() if not t[4].is_empty() else "wrap"

func generate(pool: String, anchor: String, rng: RandomNumberGenerator) -> Array:
	var keys = []
	var sure = special(anchor)
	if sure != "": keys.append(sure)
	if pool == "ammo":
		keys.append(["ps", "lps", "p", "buck"][rng.randi_range(0, 3)])
	if pool == "med": keys.append(["wrap", "kit", "clot"][rng.randi_range(0, 2)])
	if pool == "food" and rng.randf() < 0.62: keys.append("water")
	var n = rng.randi_range(2, 4)
	if pool in ["army", "rare"]: n += 1
	if pool == "rare" and rng.randf() > 0.42: n -= 1
	for j in range(n - keys.size()):
		var key = roll(pool, rng)
		for retry in 4:
			if key not in keys: break
			key = roll(pool, rng)
		keys.append(key)
	var contents = []
	for key in keys:
		var d = items[key]
		var count = 1
		if d.cat == "ammo": count = rng.randi_range(maxi(4, d.stack / 5), d.stack)
		elif d.stack > 1 and rng.randf() > 0.79: count = 2
		var rec = empty(key, count)
		rec.found = rec.n
		if "hp" in rec: rec.hp = rng.randi_range(roundi(d.durability * 0.54), d.durability)
		if "rounds" in rec: rec.rounds = rng.randi_range(1, d.capacity)
		contents.append(rec)
	return contents

func task_for(key) -> Dictionary:
	return quests.get(items[key].get("mission", ""), {})
