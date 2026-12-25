extends Node
## The audio RNG is deliberately separate from combat, patrols and loot.
const GUNS = ["k74", "kedr", "sokol", "pm", "toz"]
const TRIPLES = ["gear", "brass", "splash"]
const UI = ["tap", "hover", "deny", "cash", "success", "defeat"]
const BUSES = {"music": "Base", "ui": "Interface", "sounds": "Field", "wind": "Weather"}
const ROOM = "Interiors"
const BANK = "res://sound/bank/"
var prefs = {}
var rng = RandomNumberGenerator.new()
var clips = {}
var last_variant = {}
var local_pool = []
var space_pool = []
var layers = {}
var targets = {"wind": 0.0, "night": 0.0, "rain": 0.0, "shore": 0.0}
var delayed = []
var motor
var weather = ""
var outside = 1.0
var indoors = false
var focused = true
var paused = false
var in_raid = false
var time_to_probe = 0.0
var bird_time = 0.0
var thunder_time = 0.0
var next_breath = 0.0
var next_pulse = 0.0
var lake_gain = 0.0
var pool_cursor = [0, 0]
var played = 0

func bus(id, send = "Master"):
	var idx = AudioServer.get_bus_index(id)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, id)
		AudioServer.set_bus_send(idx, send)
	return idx

func setup(options):
	rng.randomize()
	for id in BUSES.values(): bus(id)
	var room = bus(ROOM, BUSES.sounds)
	if not AudioServer.get_bus_effect_count(room):
		var verb = AudioEffectReverb.new()
		verb.room_size = 0.41
		verb.damping = 0.73
		verb.wet = 0.25
		verb.predelay_msec = 16.0
		AudioServer.add_bus_effect(room, verb)
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter = AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.5
		AudioServer.add_bus_effect(0, limiter)
	for i in 24:
		var p = AudioStreamPlayer.new()
		add_child(p)
		local_pool.append(p)
		var s = AudioStreamPlayer3D.new()
		s.attenuation_model = AudioStreamPlayer3D.ATTENUATION_LOGARITHMIC
		s.max_db = 0.0
		add_child(s)
		space_pool.append(s)
	for key in targets:
		var layer = AudioStreamPlayer.new()
		add_child(layer)
		layer.stream = clip(key, true)
		layer.volume_db = -80
		layer.bus = BUSES.wind
		layers[key] = layer
	# Warm the common transients before the first burst.
	for g in GUNS:
		for i in 3: clip(g + str(i))
	configure(options)
	screen("home", false)

func clip(key, loop = false):
	if not key in clips:
		var audio = AudioStreamOggVorbis.load_from_file(BANK + key + ".ogg")
		if audio: audio.loop = loop
		clips[key] = audio
	return clips[key]

func sample(key):
	var count = 1
	if key.begins_with("step_"): count = 5
	elif key.begins_with("hit_") or key in GUNS or key in TRIPLES: count = 3
	elif key == "bird": count = 4
	if count == 1: return clip(key)
	var last = last_variant.get(key, -1)
	var index = rng.randi_range(0, count - 2 if last >= 0 else count - 1)
	if last >= 0 and index >= last: index += 1
	last_variant[key] = index
	return clip(key + str(index))

func configure(options):
	prefs = options.duplicate()
	for k in BUSES:
		var gain = float(prefs.get(k, 80)) * .01
		AudioServer.set_bus_volume_db(bus(BUSES[k]), linear_to_db(maxf(.0001, gain)))
		AudioServer.set_bus_mute(bus(BUSES[k]), gain <= 0)
	var master = prefs.get("master", 82) * .01
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(.0001, master)))
	focus(focused)

func focus(on):
	focused = on
	AudioServer.set_bus_mute(0, (not on and prefs.get("mute_focus", true)) or prefs.get("master", 82) == 0)

func screen(page, raid):
	in_raid = raid
	paused = raid and page in ["pause", "settings"]
	for voice in space_pool + local_pool:
		if voice.bus != BUSES.ui: voice.stream_paused = paused
	layers.wind.bus = BUSES.wind if raid else BUSES.music
	if is_instance_valid(motor): motor.stream_paused = paused

func ambience(kind):
	weather = kind
	indoors = false
	outside = 1.0
	time_to_probe = 0.0
	lake_gain = 0.0
	next_pulse = 0.0
	next_breath = 0.0
	bird_time = rng.randf_range(1.2, 4.5)
	thunder_time = rng.randf_range(9.0, 22.0)
	delayed.clear()
	if kind == "":
		if is_instance_valid(motor): motor.stop()
		motor = null
		for voice in space_pool + local_pool:
			if voice.bus != BUSES.ui: voice.stop()

func available(spatial_sound):
	var index = int(spatial_sound)
	var pool = space_pool if spatial_sound else local_pool
	var start = pool_cursor[index]
	for i in pool.size():
		var j = (start + i) % pool.size()
		if not pool[j].playing:
			pool_cursor[index] = (j + 1) % pool.size()
			return pool[j]
	pool_cursor[index] = (start + 1) % pool.size()
	return pool[start]

func play_voice(node, key, volume, channel, pitch = 1.0):
	node.stream_paused = false
	node.stream = sample(key)
	if not node.stream: return
	node.bus = channel
	var variance = 0.038 if key in GUNS else 0.09
	node.pitch_scale = pitch * rng.randf_range(1.0 - variance, 1.0 + variance)
	node.volume_db = linear_to_db(maxf(.0001, volume))
	node.play()
	played += 1

func play_local(key, vol = 1.0):
	var channel = BUSES.sounds
	var level = 0.48
	if key in UI or not in_raid:
		channel = BUSES.ui
		level = .46
	elif key in GUNS:
		channel = ROOM if indoors else BUSES.sounds
		level = 1.06
	elif key.begins_with("step_"):
		level = .67
		if indoors: channel = ROOM
		if vol > .35: play_voice(available(false), "gear", vol * .23, channel)
	elif key in ["door", "locked", "crack", "hurt"]: level = .77
	elif key in ["bird", "thunder"]:
		channel = BUSES.wind
	play_voice(available(false), key, vol * level, channel)

func spatial(key, pos, vol, distance):
	var s = available(true)
	var gun = key in GUNS
	s.global_position = pos
	s.unit_size = 11.0 if gun else (5.0 if key == "bird" else 3.4)
	s.max_distance = distance
	s.attenuation_filter_cutoff_hz = 5100 if gun else 6400
	s.attenuation_filter_db = -17.0
	var channel = BUSES.wind if key == "bird" else (ROOM if indoors else BUSES.sounds)
	play_voice(s, key, vol * (1.06 if gun else .76), channel, .976 if gun else 1.0)

func after(delay, key, pos, gain, distance):
	if delayed.size() < 32: delayed.append([delay, key, pos, gain, distance])

func pulse(dt):
	var running = weather != ""
	var damp = .28 if paused else 1.0
	targets.wind = (.28 if not running else lerpf(.083, .31 if weather == "mist" else .21, outside)) * damp
	targets.night = .19 * outside * damp if weather == "dusk" else 0.0
	targets.rain = (.08 + .22 * outside) * damp if weather == "mist" else 0.0
	targets.shore = .41 * lake_gain * outside * damp if running else 0.0
	for key in layers:
		var p = layers[key]
		var target = targets[key]
		if not p.playing and target <= .001: continue
		var gain = lerpf(db_to_linear(p.volume_db), target, 1.0 - exp(-dt * 3.7))
		p.volume_db = linear_to_db(maxf(gain, .0001))
		if not p.playing and p.stream: p.play(rng.randf_range(0, p.stream.get_length() * .85))
		if gain < .001 and target == 0: p.stop()

func update_game(raid, dt):
	var actor = raid.player
	var eye = actor.eye.global_position
	for i in range(delayed.size() - 1, -1, -1):
		var event = delayed[i]
		event[0] -= dt
		if event[0] <= 0:
			spatial(event[1], event[2], event[3], event[4])
			delayed.remove_at(i)
	time_to_probe -= dt
	if time_to_probe <= 0.0:
		time_to_probe = .29
		indoors = not actor.ray(eye, eye + Vector3.UP * 6.0).is_empty()
		var p = actor.position
		var distance = 34.0
		if p.x < 0 and p.x > -335 and p.z < -12 and p.z > -305:
			for d in [0, 3, 8, 15, 23, 32]:
				for j in 8:
					var v = Vector2.from_angle(j * PI * .25) * d
					if raid.land.height(p.x + v.x, p.z + v.y) < raid.land.SEA:
						distance = float(d)
						break
				if distance < 34: break
		lake_gain = 1.0 - smoothstep(.0, 34.0, distance)
	outside = move_toward(outside, .19 if indoors else 1.0, dt * 1.9)
	if weather == "mist":
		thunder_time -= dt
		if thunder_time < 0.0:
			play_local("thunder", .79 * outside)
			thunder_time = rng.randf_range(24, 57)
	else:
		bird_time -= dt
		if bird_time <= 0 and raid.elapsed - raid.combat_at > 7.0:
			var dir = Vector3.FORWARD.rotated(Vector3.UP, rng.randf_range(-PI, PI))
			spatial("bird", eye + dir * rng.randf_range(8, 23) + Vector3.UP * 4, .27 * outside, 52)
			bird_time = rng.randf_range(4.6, 14.0) * (2.2 if weather == "dusk" else 1.0)
	next_breath -= dt
	next_pulse -= dt
	if actor.breath < 46 and next_breath <= 0.0:
		play_local("breath", .13 + .41 * (1.0 - actor.breath / 46.0))
		next_breath = 1.34 + actor.breath * .019
	if raid.vitals.health < 32 and next_pulse <= 0.0:
		play_local("pulse", .74 - raid.vitals.health * .015)
		next_pulse = .54 + raid.vitals.health * .007

func _exit_tree():
	for voice in local_pool + space_pool + layers.values():
		voice.stop()
		voice.stream = null
	clips.clear()
