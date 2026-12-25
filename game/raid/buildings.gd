class_name KBuildings
extends "res://raid/structures.gd"

const TEAL = "40665f"
const IVORY = "d9d0b7"
const RAIL = "5a6965"
const LEMON = "e6b559"
const BRICK = "944937"
const SMOKE = "373d3e"
const SLATE = "60727a"
const WHITE = "ffffff"
const DARK = "242b2b"
const RAD = PI / 180.0

func roof(width, depth, y, rise = 1.25, key = "roof", color = WHITE):
	var span = depth * 0.5 + 0.62
	var a = atan2(rise, span)
	var length = sqrt(span * span + rise * rise)
	for side in [-1, 1]:
		box(Vector3(0, y + rise * 0.5, side * span * 0.5), Vector3(width + 1.16, 0.127, length + 0.04), key, color, true, Vector3(side * a, 0, 0))
		box(Vector3(0, y - 0.055, side * span), Vector3(width + 1.2, 0.23, 0.13), "wood", "b0a48a", false)
		box(Vector3(0, y + 0.13, side * (span - 0.39)), Vector3(width + 0.7, 0.18, 0.43), "plank", "a4937c", false)
		for xdir in [-1.0, 1.0]:
			box(Vector3(xdir * (width * 0.5 + 0.53), y + rise * 0.5, side * span * 0.5), Vector3(0.12, 0.252, length + 0.21), "wood", "c6bab1", false, Vector3(a * side, 0, 0))
		var count = int((width + 1.2) / 1.08) + 1
		for i in count:
			trim(- width * 0.5 - 0.5 + i * 1.08, y + rise * 0.5 + 0.071, side * span * 0.5, 0.031, 0.026, length + 0.016, "metal", "a8a398", Vector3(a * side, 0, 0))
	box(Vector3(0, y + rise + 0.076, 0), Vector3(width + 1.35, 0.16, 0.31), "metal", "abc0b8", false)
	for s in [-1, 1]:
		var w = depth / 24.0
		for j in range(-12, 12):
			var h = rise * (1.0 - absf((float(j) + 0.5) / 12.0)) + 0.09
			box(Vector3((width * 0.5 - 0.085) * s, y + h * 0.5 - 0.06, (j + 0.5) * w), Vector3(0.17, h, w + 0.004), "boards", "ac9984", false)

func chimney(x, z, base, h = 2.5):
	box(Vector3(x, base + h * 0.5, z), Vector3(0.65, h, 0.64), "brick", WHITE, false)
	trim(x, base + h - 0.12, z, 0.82, 0.19, 0.79, "cement", "bdb49c")
	pipe(Vector3(x, base + h - 0.05, z), Vector3(x, base + h + 0.32, z), 0.187, "metal", "666665", 12)
	pipe(Vector3(x, base + h + 0.41, z), Vector3(x, base + h + 0.54, z), 0.291, "rust", "aea99f", 12, true, true, 0.066)

func downpipe(x, z, top):
	pipe(Vector3(x, 0.31, z), Vector3(x, top - 0.36, z), 0.082, "rust", "b3b5ac", 9, false)
	pipe(Vector3(x, top - 0.36, z), Vector3(x, top, z + 0.47), 0.093, "metal", "a3a79c", 9)
	pipe(Vector3(x, 0.33, z), Vector3(x, 0.17, z + 0.26), 0.094, "rust", "a3a396", 9)
	for i in range(1, ceili(top), 2):
		pipe(Vector3(x, i - 0.026, z), Vector3(x, i + 0.025, z), 0.109, "metal", "514536", 9)

func window(x, y, z, w = 1.85, h = 1.47, style = 0, reverse = false, shade = IVORY):


	var flip = -1 if reverse else 1
	trim(x, y - h * 0.5 - 0.055, z + 0.063 * flip, w + 0.28, 0.095, 0.36, "cement", "d3cbb3")
	for signum in [-1.0, 1.0]:
		trim(x + signum * (w * 0.5 - 0.044), y, z, 0.092, h, 0.154, "trim", shade)
		trim(x, y + signum * (h * 0.5 - 0.042), z, w, 0.092, 0.154, "trim", shade)
	trim(x + w * 0.139, y, z, 0.067, h, 0.105, "trim", shade)
	trim(x, y + 0.238 * h, z, w, 0.069, 0.095, "trim", shade)
	if style == 1 or style == 3:

		for s in [1, -1]:
			for j in 4:
				var xpos = x + s * (w * 0.473 - j * 0.097)
				trim(xpos, y - 0.055, z - flip * (0.2 + 0.039 * (j % 2)), 0.117, h + 0.13, 0.075, "fabric", "a79d87" if j % 2 == 0 else "d2bf98", Vector3(0, 0, s * 0.027))
	if style == 2:
		for i in 4:
			box(Vector3(x, y - h * 0.33 + i * 0.215, z + flip * (0.13 + i * 0.025)), Vector3(w + 0.34, 0.194, 0.048), "boards", "baa88d", true, Vector3(0, 0, rng.randf_range(-0.2, 0.25)), true)
	if style == 4:
		box(Vector3(x, y, z - 0.07 * flip), Vector3(w, h, 0.052), "glass", "313f41", true)
	if style == 3:
		trim(x + 0.1, y - 0.17, z + 0.06 * flip, w * 0.55, 0.045, 0.093, "trim", shade, Vector3(0, 0, 0.38))

func doorframe(x, y, z, w = 1.25, h = 2.29, col = TEAL):
	for s in [-1.0, 1.0]:
		trim(x + s * (w * 0.5 - 0.036), y + h * 0.5, z, 0.078, h, 0.273, "paint", col)
		trim(x + s * (w * 0.5 + 0.04), y + h * 0.5, z + 0.109, 0.086, h, 0.105, "trim", col)
	trim(x, y + h - 0.03, z, w + 0.15, 0.1, 0.309, "paint", col)
	trim(x, y + 0.022, z, w, 0.045, 0.29, "wood", "a89b80")

func door(x, y, z, width = 1.25, initial = false, lock = "", col = TEAL, inward = true):
	var h = 2.25
	doorframe(x, y, z, width, h + 0.05, "655d50")
	var w = width - 0.129
	var hinge = Node3D.new()
	hinge.transform = frame.translated_local(Vector3(x - w * 0.5, y, z))
	anchor.add_child(hinge)
	var slab = AnimatableBody3D.new()
	slab.sync_to_physics = false
	slab.set_meta("surface", "wood")
	hinge.add_child(slab)
	var cs = CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(w, h - 0.026, 0.076)
	cs.position = Vector3(w * 0.5, h * 0.5, 0)
	slab.add_child(cs)
	if not logical_only:
		var g = Group.new()
		var color = tint_color(col)
		for s in [-1, 1]:
			face(g, Vector3(w * 0.5, h * 0.5, s * 0.036), Vector3.RIGHT * w * s, Vector3.DOWN * h, color, Vector2.ZERO, 0.55)
			face(g, Vector3(w * 0.5 + s * w * 0.5, h * 0.5, 0), Vector3.FORWARD * 0.072 * s, Vector3.DOWN * h, color, Vector2.ZERO)
			for i in 3:
				face(g, Vector3(w * 0.5, 0.41 + i * 0.688, s * 0.047), Vector3.RIGHT * (w - 0.21) * s, Vector3.DOWN * 0.548, color * 0.83, Vector2(0.11, 0.1 + i * 0.688), 0.15)
			face(g, Vector3(w - 0.112, 1.069, s * 0.055), Vector3.RIGHT * 0.096 * s, Vector3.DOWN * 0.23, tint_color("413d32"), Vector2.ZERO)
		var leaf = MeshInstance3D.new()
		var m = ArrayMesh.new()
		g.emit(m, finish_material("paint"))
		leaf.mesh = m
		slab.add_child(leaf)
		var knob = MeshInstance3D.new()
		var cylinder = CylinderMesh.new()
		cylinder.top_radius = 0.048
		cylinder.bottom_radius = 0.048
		cylinder.height = 0.246
		cylinder.radial_segments = 9
		cylinder.rings = 1
		cylinder.material = finish_material("metal")
		knob.mesh = cylinder
		knob.position = Vector3(w - 0.112, 1.105, 0)
		knob.rotation.x = PI * 0.5
		slab.add_child(knob)
	var target = 1.53 if inward else -1.53
	if initial: slab.rotation.y = target
	var rec = {"type": "door", "name": "Дверь", "body": slab, "local": Vector3(w * 0.67, 1.17, 0), "open": initial, "angle": target, "lock": lock, "busy": false, "lot": location}
	doors.append(rec)
	return rec

func bar(a: Vector3, b: Vector3, height = 1.0, color = RAIL, spacing = 0.21):
	var delta = b - a
	var length = delta.length()
	var center = (a + b) * 0.5
	var n = maxi(1, roundi(length / spacing))
	line(a + Vector3.UP * height, b + Vector3.UP * height, 0.063, "paint", color, false)
	line(a + Vector3.UP * 0.155, b + Vector3.UP * 0.155, 0.045, "rust", "878274")
	for i in n + 1:
		var p = a.lerp(b, float(i) / n)
		var major = i % 7 == 0
		var w = 0.061 if major else 0.02
		trim(p.x, p.y + height * 0.48, p.z, w, height * 0.98, w, "enamel", color if major else "74847e")
	var rot = Basis.looking_at(delta.normalized(), Vector3.UP)

	collider(frame * Transform3D(rot, center + Vector3.UP * (0.5 * height)), Vector3(0.102, height, length), "metal", false)

func stairs(x, z, y0, rise = 3.12, run = 6.04, width = 2.13):
	var count = ceili(rise / 0.17)
	var angle = atan2(rise, run)
	var sy = rise / count
	var sz = run / count
	for i in count:
		box(Vector3(x, y0 + rise - sy * i - 0.066, z + sz * (i + 0.5)), Vector3(width, 0.135, sz + 0.032), "slab", "ded1bd", false)
		trim(x, y0 + rise - sy * i - 0.028, z + sz * (i + 1), width, 0.041, 0.041, "metal", "777568")
	var d = sqrt(rise * rise + run * run)
	var ramp = Transform3D(Basis(Vector3.RIGHT, angle), Vector3(x, y0 + rise * 0.5 + 0.023, z + run * 0.5))
	collider(frame * ramp, Vector3(width, 0.155, d + 0.15), "cement", false)
	for s in [-1.0, 1.0]:
		var xx = x + s * (width * 0.5 - 0.05)
		box(Vector3(xx, y0 + rise * 0.5 - 0.144, z + run * 0.5), Vector3(0.11, 0.31, d + 0.08), "metal", "756855", false, Vector3(angle, 0, 0))
		bar(Vector3(xx, y0 + rise, z), Vector3(xx, y0, z + run), 1.0, RAIL, 0.29)

func yard_fence(a: Vector3, b: Vector3, h = 1.61, broken = false):
	var delta = b - a
	var count = maxi(1, roundi(delta.length() / 2.4))
	var length = delta.length() / count
	var rot = Basis.looking_at(delta.normalized(), Vector3.UP)
	for n in count + 1:
		var o = a.lerp(b, float(n) / count)
		box(o + Vector3.UP * h * 0.5, Vector3(0.135, h + 0.14, 0.135), "boards", "988372", true)
		if n == count or (broken and n % 8 == 2): continue
		var partcenter = o + delta * 0.5 / count
		for dy in [0.3, 1.19]:
			box(partcenter + Vector3.UP * dy, Vector3(0.073, 0.091, length), "plank", "b1a596", false, rot.get_euler())
		collider(frame * Transform3D(rot, partcenter + Vector3.UP * 0.49 * h), Vector3(0.123, h * 0.98, length), "wood")
		for i in 13:
			if broken and rng.randf() < 0.08: continue
			var bh = h * rng.randf_range(0.91, 1.06)
			var p = o + delta * ((i + 0.5) / (13.0 * count)) + rot.x * 0.06
			box(p + Vector3.UP * bh * 0.5, Vector3(0.044, bh, length / 14.2), "wood", Color.from_hsv(0.1, 0.23, rng.randf_range(0.61, 0.88)), false, (rot * Basis(Vector3.RIGHT, rng.randf_range(-0.04, 0.04))).get_euler())

func pole(x, z, y = 0.0, h = 8.6):
	var p = Vector3(x, y, z)
	pipe(p - Vector3.UP * 0.3, p + Vector3.UP * h, 0.168, "wood", "887763", 10, false, true, 0.112)
	collider(frame.translated_local(p + Vector3.UP * h * 0.5), Vector3(0.27, h, 0.27), "wood")
	for yy in [h - 1.21, h - 0.36]:
		trim(x, y + yy, z, 0.13, 0.132, 2.21, "wood", "796962")
		for side in [1, -1]:
			pipe(Vector3(x, y + yy, z + side * 0.95), Vector3(x, y + yy + 0.21, z + side * 0.95), 0.076, "enamel", IVORY, 7)

func wires(a: Vector3, b: Vector3, sag = 1.45, delta = Vector3.BACK):
	for side in [-0.94, 0.94, 0.26]:
		var start = a + delta * side
		var end = b + delta * side
		var u = start
		for i in range(1, 10):
			var t = i / 9.0
			var v = start.lerp(end, t) - Vector3.UP * (4.0 * t * (1.0 - t) * (sag + side * 0.18))
			line(u, v, 0.029, "rubber", "302f2e", false)
			u = v

func sandbags(x, z, len_bags = 3):
	for row in 3:
		for i in len_bags:
			var p = Vector3(x + (i - (len_bags - 1) * 0.5 + (row % 2) * 0.36) * 0.69, 0.166 * row, z)
			prop("foam", p, PI * 0.5 + rng.randf_range(-0.12, 0.12), 1.0, false)
	collider(frame.translated_local(Vector3(x, 0.245, z)), Vector3(len_bags * 0.69, 0.51, 0.47), "fabric")

func street_lamp(x, z, y = 0.0, a = 0.0):
	var v = Vector3(sin(a), 0, cos(a))
	var p = Vector3(x, y, z)
	pipe(p - Vector3.UP * 0.16, p + Vector3.UP * 6.24, 0.09, "metal", "626366", 10, false, true, 0.054)
	pipe(p, p + Vector3.UP * 1.69, 0.155, "cement", "c8c6b9", 10, false, true, 0.11)
	collider(frame.translated_local(p + Vector3.UP * 3.0), Vector3(0.2, 6.0, 0.2), "metal")
	p.y += 6.05
	pipe(p, p + v * 1.25 + Vector3.UP * 0.55, 0.047, "metal", "6e7674", 9, false)
	var tip = p + v * 1.41 + Vector3.UP * 0.57
	box(tip, Vector3(0.396, 0.142, 0.85), "enamel", TEAL, false, Vector3(0.05, a, 0))
	box(tip - Vector3.UP * 0.095, Vector3(0.33, 0.08, 0.71), "bulb", "dbaf75", false, Vector3(0.05, a, 0))
	lamp(tip - Vector3.UP * 0.25, 3.2, 9.6, "ffe2ad", 103.0)

func tube_light(x, y, z, bad = false):
	trim(x, y, z, 1.18, 0.091, 0.218, "enamel", "bdbdaf")
	if not bad:
		for s in [-0.055, 0.055]:
			pipe(Vector3(x - 0.52, y - 0.069, z + s), Vector3(x + 0.52, y - 0.069, z + s), 0.034, "bulb", "fff3ca", 8)
		lamp(Vector3(x, y - 0.26, z), 2.1, 4.35, "ffdda4", 48.0)

func shutter(x, y, z, w = 1.88, h = 1.45):
	trim(x, y, z, w, h, 0.075, "zinc", "af9e82", Vector3(0, 0, PI * 0.5))
	for signum in [1, -1]: trim(x + signum * w * 0.43, y, z + 0.055, 0.099, h, 0.116, "rust", "967e6a")
