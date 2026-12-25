class_name KVitals
extends RefCounted


const ZONES = ["Голова", "Корпус", "Левая рука", "Правая рука", "Левая нога", "Правая нога"]
var health = 100.0
var water = 96.0
var energy = 94.0
var stim = 0.0
var bleeding = 0.0
var damage = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var last_zone = 1
var pain = 0.0
var blood_clock = 0.0
var low_water = false
var low_energy = false
var cause = ""
var angle = 0.0
var direction_time = 0.0
var raid
var rng = RandomNumberGenerator.new()

func setup(game, seed_value):
	raid = game
	rng.seed = seed_value + 7149

func hurt(raw: float, label0: String, point = null, from = null, penetration = 0.0):
	if health <= 0 or raw <= 0: return
	var player = raid.player
	var amount = raw
	var zone = 4 if rng.randf() < 0.5 else 5
	if point != null:
		var offset = player.to_local(point)
		var y = offset.y / player.body_height
		zone = 1
		if y > 0.83:
			zone = 0
			amount *= 1.63
		elif y < 0.424:
			zone = 4 if offset.x < 0 else 5
			amount *= 0.77
		elif absf(offset.x) > 0.235:
			zone = 2 if offset.x < 0 else 3
			amount *= 0.78
		var item = raid.profile.worn("helmet" if zone == 0 else "armor")
		if zone in [0, 1] and item.get("hp", 0) > 0:
			var armor = raid.profile.db.info(item)
			var effectiveness = lerpf(0.45, 1.0, clampf(float(item.hp) / (armor.durability * 0.43), 0.0, 1.0))
			var blocked = minf(item.hp, amount * armor.protection * effectiveness * (1.0 - penetration * 0.67))
			amount -= blocked
			item.hp = maxi(0, item.hp - ceili(blocked * 0.78))
			raid.profile.changed()
			if item.hp == 0: raid.message("Защита разрушена · " + armor.short)
		if amount > 9.0 and rng.randf() < (0.15 if zone < 2 else 0.26):
			if bleeding <= 0.0: raid.message("Кровотечение · 4  Перевязка", true)
			bleeding = minf(1.0, bleeding + 0.42)
		if from != null:
			var v = player.global_basis.inverse() * (from - player.global_position)
			angle = atan2(v.x, - v.z)
			direction_time = 1.22
	last_zone = zone
	amount = minf(amount, health)
	damage[zone] += amount
	health = maxf(0.0, health - amount)
	pain = 1.0
	cause = label0
	player.screen_kick = Vector3(0.018, rng.randf_range(-0.02, 0.02), rng.randf_range(-0.028, 0.033))
	raid.sound("hurt", 0.76)

func valid(it):
	if it.is_empty() or not raid.profile.held(it) or not raid.profile.contains_item(it): return false
	var d = raid.profile.db.info(it)
	return d.cat in ["med", "food"]

func helpful(it):
	if not valid(it): return false
	var d = raid.profile.db.info(it)
	return d.heal > 0 and health < 99.98 or d.hemostat and bleeding > 0.0 or d.stim > 0 and stim < d.stim or d.water > 0 and water < 99.9 or d.energy > 0 and energy < 99.9

func apply(it):
	if not valid(it): return false
	var d = raid.profile.db.info(it)
	if not raid.profile.consume(it): return false
	var heal = minf(100.0 - health, d.heal)
	health += heal
	if d.hemostat: bleeding = 0.0
	if heal > 0:
		var prior = 100.0 - health + heal
		for i in 6: damage[i] = maxf(0.0, damage[i] * (1.0 - heal / maxf(0.01, prior)))
	energy = clampf(energy + d.energy, 0.0, 100.0)
	water = clampf(water + d.water, 0.0, 100.0)
	stim = maxf(stim, d.stim)
	raid.message("%s   +%d ОЗ" % [d.short, roundi(heal)] if heal > 0 else d.title)
	raid.sound("zip", 0.52)
	return true

func quick(n):
	var keys = []
	match n:
		4: keys = ["clot", "wrap", "fieldkit", "trauma", "kit"]
		5: keys = ["kit", "fieldkit", "plasma", "trauma", "needle", "antibiotic", "tablets", "spirit", "wrap"]
		6:
			if water < energy: keys = ["water", "tea", "cola", "flask", "coffee", "ration", "beef", "fish", "bar", "cracker", "milk"]
			else: keys = ["beef", "bar", "fish", "cracker", "ration", "milk", "tea", "cola", "water", "flask", "coffee"]
	if bleeding > 0.0 and n == 5: keys = ["fieldkit", "trauma", "clot", "wrap"] + keys
	for key in keys:
		var it = raid.profile.find(key)
		if helpful(it): return it
	return {}

func tick(dt):
	var player = raid.player
	stim = maxf(0.0, stim - dt)
	pain = maxf(0.0, pain - dt * 1.69)
	direction_time = maxf(0.0, direction_time - dt)
	var rate = 1.31 if player.running else 1.0
	water = maxf(0.0, water - dt * 0.072 * rate)
	energy = maxf(0.0, energy - dt * 0.062 * rate)
	if water <= 15.0 and not low_water: raid.message("Запас воды на исходе", true)
	if energy <= 15.0 and not low_energy: raid.message("Вы проголодались", true)
	low_water = water <= 15.0
	low_energy = energy <= 15.0
	if water <= 0.0 or energy <= 0.0:
		cause = "Обезвоживание" if water <= 0.0 else "Истощение"
		health -= dt * 0.29
	if bleeding > 0.0:
		health -= bleeding * dt
		blood_clock -= dt
		if blood_clock <= 0.0:
			blood_clock = 3.76
			pain = maxf(pain, 0.21)
		if health <= 0.0: cause = "Кровопотеря"
	var crippled = health < 33.0 or damage[4] + damage[5] > 32.0
	player.speed_factor = (0.69 if crippled else 1.0) if stim <= 0.0 else 1.066
	player.fatigue = clampf((1.0 - health * 0.01) * 0.71 + (0.36 if low_energy or low_water else 0.0), 0.0, 1.0)
	if stim > 0.0: player.fatigue = 0.0
