class_name KDistrict
extends "res://raid/county_kit.gd"


const PHASES = ["Мотель «Ласточка»", "Шоссе", "Северная окраина", "Промзона", "Товарная", "Левый берег", "Совхоз", "Поля и элеватор", "Станции", "Пути снабжения"]

func build_step(i):
	match i:
		0:
			motel()
			annex()
		1:
			station()
			stop()
			southern_gate()
		2:
			village()
			sawmill()
			vet()
		3:
			plant()
			radio()
		4:
			cargo()
			rail()
		5:
			reservoir()
			watch_post()
		6:
			farm()
			depot()
		7:
			granary()
			hay()
		8:
			pump()
			outskirts()
		9:
			gates()
			main_road()
			seal()

func build_all():
	for i in PHASES.size(): build_step(i)

func annex():
	start("motel_east", Vector3(0.0, land.pads.motel.h, 0.0))
	pitched_house(Vector3(31.81, 0.0, 3.01), -0.15, 4, "food", "СТОЛОВАЯ")
	shed(Vector3(-33.8, 0.0, -1.473), 0.48, 2, "tools")

	box(Vector3(1.84, 1.891, -12.434), Vector3(7.6, 3.849, 5.32), "spent", "b1b2a9")
	box(Vector3(1.84, 3.89, -12.41), Vector3(7.891, 0.211, 5.619), "slab", "8c8578")
	chimney(1.11, -13.48, 3.914, 1.893)
	pipe(Vector3(-0.19, 3.981, -13.63), Vector3(-0.19, 9.26, -13.63), 0.24, "rust", "987559", 12, false)
	pipe(Vector3(3.414, 1.11, -9.6), Vector3(3.414, 1.11, -5.36), 0.178, "rust", "8b5e45", 10, false)
	prop("power", Vector3(-0.39, 1.02, -9.57), 0.0, 1.44, false)
	prop("battery", Vector3(-1.41, 0.0, -8.49), 0.0)
	container("tools", Vector3(-0.404, 0.0, -8.457), 0.26)
	prop("can", Vector3(24.46, 0.0, -5.421), 0.345, 1.05)
	prop("can", Vector3(25.44, 0.0, -5.421), -0.935, 0.974)
	prop("crate", Vector3(34.385, 0.0, 11.49), 1.472, 1.08)
	prop("barrel", Vector3(35.516, 0.0, 11.53), 0.027)
	prop("table", Vector3(27.95, 0.0, 12.465), -0.157, 1.04)
	for k in range(3):
		prop("chair", Vector3(26.975 + k * 1.032, 0.0, 13.396 + 0.13 * k), PI + rng.randf_range(-0.71, 0.4), 1.04)
	container("food", Vector3(27.614, 1.023, 12.32), 0.249)
	prop("dead", Vector3(-34.114, 0.009, 14.02), -0.75, 1.26)
	prop("roadblock", Vector3(27.93, 0.0, 22.681), -0.64, 1.02)
	prop("roadblock", Vector3(29.485, 0.0, 23.633), -0.461, 1.02)

	box(Vector3(26.24, 1.69, -11.147), Vector3(4.015, 3.463, 3.706), "brick", "c1bcb1")
	box(Vector3(26.24, 3.486, -11.147), Vector3(4.304, 0.18, 3.887), "cement", "c5c6b9")
	for s in [-1.0, 1.0]:
		box(Vector3(26.24 + s * 0.782, 1.4, -9.236), Vector3(1.53, 2.65, 0.133), "enamel", "596963", false)
		for j in range(9):
			trim(26.24 + s * 0.782, 0.387 + j * 0.063, -9.162, 1.21, 0.03, 0.068, "metal", "5b5853")
	text_sign("ТП  254", Vector3(26.24, 3.011, -9.243), 0.293, IVORY)
	container("cache", Vector3(21.826, 0.005, -9.635), 0.23)
	prop("stump", Vector3(22.991, 0.0, -7.067), 0.051)
	prop("pile", Vector3(23.23, 0.012, -5.72), 0.14, 1.636, false)
	for s in [1.0, -1.0]:
		var x = 22.64 * s
		for j in 4:
			trim(x, rng.randf_range(0.012, 0.041), 12.0 + j * 1.35, 0.167, 0.106, 1.327, "slab", "afa393", Vector3(0, 0.014 * j, 0.031))
	seal()

func station():
	site("fuel")
	pitched_house(Vector3(14.53, 0.0, -10.5), 0.0, 2, "food", "ПРОДУКТЫ")

	box(Vector3(-6.11, 5.359, 3.02), Vector3(24.184, 0.572, 14.666), "paint", "9a4430")
	for s in [1.0, -1.0]:
		box(Vector3(-6.11, 5.588, 3.02 + s * 7.356), Vector3(24.43, 0.153, 0.14), "enamel", "eac177", false)
		text_sign("Г С М     06", Vector3(-6.115, 5.314, 3.02 + s * 7.44), 0.377, IVORY, 0.0 if s > 0 else PI, true, true)
		var x = -6.11 + s * 5.41
		box(Vector3(x, 0.128, 3.022), Vector3(2.163, 0.266, 10.118), "slab", "b0a899")
		for u in [1.0, -1.0]:
			var z = 3.022 + u * 4.122
			box(Vector3(x, 2.665, z), Vector3(0.4, 5.162, 0.569), "enamel", "aa4732")
			box(Vector3(x, 0.719, z), Vector3(0.644, 1.09, 0.722), "cement", "beb6a7", false)
			prop("@pump", Vector3(x, 0.266, 3.022 + u * 2.293), s * PI * 0.5)
			tube_light(x + s * 1.14, 4.871, z)
		prop("extinguisher", Vector3(x, 0.266, 1.83), 0.146)
	prop("@van", Vector3(-3.46, 0.0, 0.12), -0.082)
	prop("@truck", Vector3(-22.797, 0.0, -7.328), -0.449)
	prop("@sedan", Vector3(13.807, 0.0, 7.124), 1.269)
	shed(Vector3(-10.991, 0.0, -16.918), 0.0, 3, "tools")
	for j in range(4):
		prop("fuel", Vector3(1.046 + j * 0.411, 0.0, -9.1), rng.randf_range(0.01, 0.486))
		prop("barrel", Vector3(2.852 + j * 0.785, 0.0, -10.21), 0.17)
	yard_fence(Vector3(-28.0, 0.0, -21.0), Vector3(28.0, 0.0, -21.0), 1.69, true)
	container("cache", Vector3(-18.367, 0.021, -9.937), -0.45)
	container("bag", Vector3(-4.04, 0.017, 2.925), 0.082)
	station_sign(Vector3(-24.06, 0.0, 16.65))
	street_lamp(25.64, 18.56, 0.0, -1.5)
	seal()

func station_sign(p: Vector3):
	box(p + Vector3.UP * 3.54, Vector3(0.294, 7.141, 0.312), "metal", "62675f")
	for s in [-1.0, 1.0]:
		box(p + Vector3.UP * 5.866, Vector3(0.334, 4.891, 2.377), "enamel", "802f29", false)
		for i in 5:
			var w = ["АЗС", "76    2,10", "92    3,50", "95    4,20", "ДТ    1,90"][i]
			text_sign(w, p + Vector3(s * 0.211, 7.647 - i * 0.844, 0.0), 0.45 if i == 0 else 0.245, IVORY, s * 1.571, false, i == 0)

func shelter(x, z, ang):
	var saved = frame
	part(Vector3(x, 0.0, z), ang)
	box(Vector3(0.0, -0.088, 0.0), Vector3(5.61, 0.393, 2.619), "slab")
	box(Vector3(0.0, 1.52, -1.187), Vector3(5.62, 2.92, 0.17), "bluebrick")
	for s in [-1.0, 1.0]:
		box(Vector3(s * 2.72, 1.51, 0.0), Vector3(0.15, 2.92, 2.51), "blue")
		trim(s * 2.72, 1.14, 1.291, 0.166, 2.16, 0.122, "enamel", "707e71")
	box(Vector3(0, 3.044, 0.0), Vector3(6.004, 0.23, 2.939), "slab", "b8b9a8")
	text_sign("К Л Ю Ч И", Vector3(0, 2.231, -1.073), 0.291, IVORY)
	prop("bench", Vector3(0.0, 0.119, -0.61), 0.0, 1.61)
	container("travel", Vector3(-1.793, 0.126, -0.558), 0.179)
	prop("can", Vector3(3.645, 0.01, 0.316), 0.28, 0.732)
	frame = saved

func stop():
	site("stop")
	shelter(0.0, -6.66, 0.0)
	prop("roadblock", Vector3(-5.754, 0.01, 5.946), 0.12)
	pole(5.32, -6.81)
	seal()

func gate(at: Vector3, cross = false):
	var old = frame
	part(at, PI * 0.5 if cross else 0.0)
	for s in [-1.0, 1.0]:
		yard_fence(Vector3(s * 5.51, 0.0, 0.0), Vector3(s * 17.4, 0.0, 0.0), 2.18)
		box(Vector3(s * 5.103, 1.336, 0.0), Vector3(0.451, 2.804, 0.454), "cement")
		sandbags(s * 7.597, 2.44, 4)
		prop("roadblock", Vector3(s * 3.518, 0.0, 4.527 * s), -0.261)
		street_lamp(s * 5.556, -1.44, 0.0, - s * 1.571)
	box(Vector3(9.667, 1.486, -4.177), Vector3(5.61, 2.961, 4.421), "silicate", "dcdad4")
	box(Vector3(9.667, 3.006, -4.177), Vector3(5.904, 0.216, 4.677), "roof", "999d95")
	box(Vector3(9.68, 1.793, -1.941), Vector3(2.04, 1.179, 0.106), "glass", "353937", false)
	window(9.684, 1.81, -1.921, 2.04, 1.2, 1)
	box(Vector3(7.631, 1.195, -1.913), Vector3(1.11, 2.268, 0.133), "door", "787773", false)

	pipe(Vector3(-4.687, 0.0, 0.21), Vector3(-4.687, 1.42, 0.21), 0.18, "paint", "9f4a32", 8, false)
	for i in 12:
		var p = Vector3(-4.687 + 0.361 * i, 1.26 + 0.392 * i, 0.211)
		line(p, p + Vector3(0.368, 0.399, 0.0), 0.107, "enamel", BRICK if i % 2 else IVORY, false)
	container("mil", Vector3(9.776, 0.009, -0.529), 0.05)
	container("cache", Vector3(-8.643, 0.012, 2.935), 0.17)
	frame = old

func tower(p: Vector3, h: float, red = false):
	var old = frame
	part(p)
	var r = 2.36 if not red else 1.718
	var seg = ceili(h / 3.1)
	var key = "paint" if red else "rust"
	for s in [-1, 1]:
		for t in [-1, 1]:
			box(Vector3(r * s, 0.291, r * t), Vector3(0.911, 0.592, 0.93), "cement")
			var a = Vector3(r * s, 0.579, r * t)
			var top = Vector3(r * 0.427 * s, h, r * 0.427 * t)
			var end = Vector3(- top.x, h, top.z)
			for j in seg:
				var u = float(j) / seg
				var v = float(j + 1) / seg
				var col = BRICK if j % 2 == 0 and red else ("b5b5ac" if red else "818072")
				var b = a.lerp(top, u)
				var c = a.lerp(top, v)
				var next = Vector3(- b.x, b.y, b.z) if t == s else Vector3(b.x, b.y, - b.z)
				var nc = Vector3(- c.x, c.y, c.z) if t == s else Vector3(c.x, c.y, - c.z)
				line(b, c, 0.169, key, col, false)
				line(b, next, 0.101, key, col, false)
				line(b, nc, 0.073, key, col, false)
				line(next, c, 0.071, key, col, false)
			collider(frame.translated_local(a + Vector3.UP * 1.736), Vector3(0.42, 3.411, 0.42), "metal")
	if not red:
		box(Vector3(0.0, h, 0.0), Vector3(4.47, 0.311, 4.52), "wood", "ae967d", false)
		box(Vector3(0.0, h + 0.924, 0.0), Vector3(3.59, 1.52, 3.62), "fence", "b39473", false)
		box(Vector3(0.0, h + 2.119, 0.0), Vector3(3.433, 0.83, 3.43), "glass", "2e4245", false)
		for a in [1, -1]:
			for b in [1, -1]:
				box(Vector3(a * 1.691, h + 2.224, b * 1.691), Vector3(0.154, 1.25, 0.154), "wood", "8d7651", false)
		box(Vector3(0.0, h + 2.714, 0.0), Vector3(4.99, 0.316, 5.0), "roof", "807560", false)
	else:
		pipe(Vector3(0.0, h - 0.49, 0.0), Vector3(0.0, h + 7.41, 0.0), 0.109, "metal", "686c61", 8, false, true, 0.065)
		for i in 4:
			var a = i * 1.571
			var v = Vector3(sin(a), 0.0, cos(a))
			pipe(v * 0.94 + Vector3.UP * (h - 2.65 * i), v * 2.0 + Vector3.UP * (h - 2.65 * i), 0.45, "enamel", "a4a28f", 12, false, true, 1.04)
		box(Vector3(0.0, h + 7.481, 0.0), Vector3(0.321, 0.381, 0.321), "bulb", "ea321b", false)
	frame = old

func southern_gate():
	site("checkpoint")
	gate(Vector3.ZERO, false)
	shed(Vector3(-21.252, 0.0, -10.428), 0.334, 1, "tools")
	tower(Vector3(20.12, 0.0, 7.068), 10.53)
	prop("@truck", Vector3(13.617, 0.014, 12.551), 1.216)
	stockpile(Vector3(-18.0, 0.0, 7.495), 3)
	stockpile(Vector3(-17.0, 0.0, 10.1), 1)
	container("bag", Vector3(18.661, 0.02, 10.65), 0.1)
	seal()

func village():
	site("linden")
	for i in range(3):
		for s in [-1.0, 1.0]:
			var x = -39.0 + i * 37.76
			var z = - s * (23.0 + rng.randf_range(-4.0, 4.0))
			var a = rng.randf_range(-0.16, 0.16) + (PI if s < 0.0 else 0.0)
			pitched_house(Vector3(x, 0, z), a, (i + (1 if s < 0 else 0)) % 4, ["food", "travel", "tools"][i], "ПОЧТА" if i == 2 and s > 0 else "", "post" if i == 2 and s > 0 else "")
			shed(Vector3(x + 6.54, 0.0, z - s * 13.171), a - 0.145, (i + 1) % 4, "tools")
			yard_fence(Vector3(x + 14.521, 0.0, z + 14.118), Vector3(x + 14.521, 0.0, z - 14.12), 1.395, true)
			yard_fence(Vector3(x - 13.923, 0, z + s * 9.276), Vector3(x - 2.367, 0.0, z + s * 9.276), 1.34, true)
			pole(x + 9.86, z + s * 11.853, 0.0, 7.4)
			if i == 0 and s > 0:
				prop("@sedan", Vector3(x + 8.413, 0.012, z + 5.371), 0.78)
		street_lamp(-41.0 + i * 38.0, 9.0, 0.0, PI)
		if i < 2: wires(Vector3(-41.0 + i * 38.0, 5.968, 9.0), Vector3(-41.0 + (i + 1) * 38.0, 5.968, 9.0), 1.034)
	prop("@van", Vector3(24.405, 0.029, 0.709), -1.498)
	for n in 4: prop("stump", Vector3(12.56 + n * 1.19, 0.0, 18.776 + 0.233 * n), 0.178 * n, 0.841)
	seal()

func woodpile(x, z, n = 4, turn = 0.0):
	var old = frame
	part(Vector3(x, 0.0, z), turn)
	for i in range(n):
		for j in range(n - i):
			var p = Vector3(0.0, 0.213 + i * 0.383, - (n - i - 1) * 0.211 + j * 0.422)
			var dist = rng.randf_range(2.9, 3.414)
			pipe(p - Vector3.RIGHT * dist, p + Vector3.RIGHT * dist, 0.211, "boards", "87745d", 9, false)
			for s in [-1.0, 1.0]:
				pipe(p + Vector3.RIGHT * s * dist, p + Vector3.RIGHT * s * (dist + 0.018), 0.191, "trim", "bda271", 10, false)
	collider(frame.translated_local(Vector3(0.0, n * 0.178, 0.0)), Vector3(6.24, n * 0.374, n * 0.381), "wood")
	frame = old

func sawmill():
	site("mill")
	warehouse(Vector3(18.0, 0.0, -4.0), 0.0, 24.0, 39.0, 1, "П И Л О Р А М А", "tools")
	shed(Vector3(-23.0, 0.0, -21.12), 0.276, 0, "office")
	shed(Vector3(-38.0, 0.0, -17.423), 0.127, 2, "mil")
	for i in 5:
		woodpile(-33.0 + i * 8.24, 23.131, 4 + i % 3, -0.088 + i * 0.051)
		woodpile(-23.621, 0.5 + i * 4.594, 4 + i % 2, 0.055)
	tower(Vector3(-7.16, 0.0, -19.74), 14.13)
	prop("@truck", Vector3(-41.188, 0.013, 12.134), 0.271)
	prop("dead", Vector3(44.441, 0.0, -15.733), 0.12, 1.587)
	yard_fence(Vector3(-51.0, 0.0, -32.41), Vector3(35.131, 0.0, -32.41), 2.3, true)
	stockpile(Vector3(35.0, 0.0, 15.182), 0)
	container("bag", Vector3(-34.95, 0.01, 20.13), 0.19)
	street_lamp(4.42, 13.22)
	seal()

func vet():
	site("vet")
	pitched_house(Vector3(-4.14, 0.0, -5.7), 0.24, 2, "med", "ВЕТПУНКТ", "serum")
	shed(Vector3(8.49, 0.0, 5.615), -1.23, 0, "med")
	prop("@van", Vector3(-9.714, 0.0, 6.007), 0.32)
	seal()

func plant():
	site("works")
	warehouse(Vector3(-23.413, 0.0, -6.0), 0.0, 28.0, 44.0, 2, "Ц Е Х   02", "mil", "factory")
	warehouse(Vector3(22.211, 0.0, 8.52), 0.0, 24.0, 37.0, 3, "С К Л А Д", "tools")
	pitched_house(Vector3(-43.663, 0.0, 32.145), -0.18, 2, "office", "ПРОХОДНАЯ")
	for j in 4:
		tank(Vector3(11.552 + j * 10.196, 0.0, -32.0), 4.781, 14.818, 0)

	var foot = Vector3(-44.135, 0.0, -27.76)
	for j in 10:
		var a = foot + Vector3.UP * (j * 4.215)
		var b = a + Vector3.UP * 4.211
		pipe(a, b, 2.86 - j * 0.162, "brick" if j % 2 == 0 else "silicate", "d6cdbe", 24, false, true, 2.86 - (j + 1) * 0.162)
	collider(frame.translated_local(foot + Vector3.UP * 16.85), Vector3(4.62, 33.7, 4.62), "brick")
	for i in range(6):
		var x = -44.0 + i * 17.596
		box(Vector3(x, 3.64, -15.74), Vector3(0.418, 7.21, 0.479), "cement", "817d6a")
		box(Vector3(x, 7.401, -15.74), Vector3(0.409, 0.454, 3.455), "rust", "827d74", false)
	for i in range(3):
		var p = Vector3(-44.0, 7.987, -16.94 + i * 1.054)
		pipe(p, p + Vector3.RIGHT * 91.0, 0.375, "rust", "90806b", 14, false)
		pipe(p, p - Vector3.UP * 6.36, 0.378, "rust", "a3907c", 14, false)
	yard_fence(Vector3(-61.0, 0.0, -46.2), Vector3(-61.0, 0.0, 42.34), 2.534, true)
	yard_fence(Vector3(60.0, 0.0, -42.2), Vector3(60.0, 0.0, 42.234), 2.534, true)
	for n in range(5):
		stockpile(Vector3(42.85, 0.0, -5.153 + n * 6.143), n % 4)
		street_lamp(-4.42, -39.0 + n * 19.0)
	sandbags(-6.87, 32.145, 6)
	sandbags(2.471, 34.72, 5)
	prop("@truck", Vector3(8.116, 0.016, 35.74), 1.223)
	prop("@van", Vector3(-13.825, 0.015, 36.391), -0.155)
	container("cache", Vector3(-6.368, 0.022, 30.94), 0.81)
	container("bag", Vector3(42.73, 0.022, 24.56), 0.13)
	seal()

func radio():
	site("radio")
	tower(Vector3(-6.0, 0.0, -10.0), 35.7, true)
	pitched_house(Vector3(11.0, 0.0, 8.241), 0.084, 4, "office", "УЗЕЛ СВЯЗИ", "signal")
	shed(Vector3(-14.46, 0.0, 6.0), -0.17, 3, "tools")
	for i in range(4):
		box(Vector3(-4.0 + i * 2.319, 0.37, 0.236), Vector3(1.872, 0.83, 2.371), "cement")
		prop("power", Vector3(-4.0 + i * 2.319, 0.84, 0.236), 0.0, 2.03)
		for j in range(4):
			pipe(Vector3(-4.43 + i * 2.319 + j * 0.272, 1.812, 0.314), Vector3(-4.43 + i * 2.319 + j * 0.272, 2.321, 0.314), 0.085, "enamel", "435451", 8)
	for s in [-1.0, 1.0]:
		yard_fence(Vector3(29.0 * s, 0.0, -24.0), Vector3(29.0 * s, 0.0, 24.0), 2.214, true)
		yard_fence(Vector3(28.99 * s, 0.0, 20.0), Vector3(5.56 * s, 0.0, 20.0), 2.214, true)
		sandbags(7.083 * s, 21.555, 5)
	prop("@sedan", Vector3(15.746, 0.01, -7.334), 1.418)
	container("mil", Vector3(11.336, 0.009, -7.41), 0.052)
	street_lamp(21.13, -14.65)
	seal()
	site("relay")
	shed(Vector3(-0.764, 0.0, -3.432), 0.0, 3, "cache")
	pipe(Vector3(6.147, 0.0, -1.726), Vector3(6.147, 11.62, -1.726), 0.113, "metal", "928f78", 8, false)
	pipe(Vector3(6.147, 10.136, -1.726), Vector3(6.147, 11.236, -0.388), 0.27, "enamel", IVORY, 24, false, true, 1.313)
	prop("battery", Vector3(2.63, 0.015, 4.991), -1.671)
	container("tools", Vector3(4.44, 0.04, 4.56), 0.03)
	seal()

func freight_box(p: Vector3, a: float, color: String, number: int):
	var old = frame
	part(p, a)
	box(Vector3(0.0, 1.353, 0.0), Vector3(2.454, 2.718, 6.127), "roof", color)
	for x in [-1.209, 1.209]:
		for z in [-3.03, 3.03]:
			box(Vector3(x, 1.339, z), Vector3(0.132, 2.799, 0.178), "rust", color, false)
		for y in [0.14, 2.644]:
			box(Vector3(x, y, 0.0), Vector3(0.129, 0.19, 6.25), "paint", color, false)
	for s in [-1.0, 1.0]:
		for i in 2:
			var x = -0.581 + i * 1.162
			box(Vector3(x, 1.364, s * 3.096), Vector3(1.147, 2.516, 0.073), "paint", color, false)
			for t in [-0.27, 0.27]:
				pipe(Vector3(x + t, 0.1, s * 3.181), Vector3(x + t, 2.62, s * 3.181), 0.028, "metal", "908978", 7)
				trim(x + t - 0.091, 0.914, s * 3.194, 0.226, 0.055, 0.061, "metal", "887764")
		text_sign("КЛМУ  42  %02d" % number, Vector3(0.02, 1.87, 3.162 * s), 0.156, IVORY, PI if s < 0 else 0.0)
	frame = old

func cargo():
	site("cargo")
	warehouse(Vector3(21.0, 0.0, -3.58), 0.0, 23.0, 39.0, 1, "Т О В А Р Н А Я", "mil")
	for n in range(5):
		var x = -26.436 + (n % 2) * 6.359
		var z = -21.0 + n * 9.5
		freight_box(Vector3(x, 0.0, z), 0.024 * n, ["6d3833", "50716d", "94967d", "445a68", "573a29"][n], n + 33)
		if n in [0, 3]: freight_box(Vector3(x, 2.784, z), 0.024 * n, "737962", n + 81)
	for i in 4:
		stockpile(Vector3(-9.41, 0.0, -19.3 + i * 9.66), i)
		sandbags(-6.76 + i * 3.12, 20.413, 3)
	prop("@truck", Vector3(3.764, 0.0, 2.628), -0.084)
	street_lamp(-35.61, 14.53)
	street_lamp(4.015, -21.628)
	street_lamp(43.604, 15.339)
	container("office", Vector3(-14.462, 0.017, 4.51), -0.112, "cargo")
	container("bag", Vector3(4.171, 0.016, -2.16), -0.148)
	container("cache", Vector3(-9.19, 0.009, 21.457), 0.441)
	seal()

func rail():
	var path = land.district.tracks[0]
	for i in range(0, path.size() - 2, 12):
		var p = path[i]
		var base = land.point(p[0], p[1])
		start("rail_" + str(i), base)
		for j in range(i, mini(i + 12, path.size() - 1)):
			var a = land.point(path[j][0], path[j][1], 0.031) - base
			var b = land.point(path[j + 1][0], path[j + 1][1], 0.031) - base
			var delta = b - a
			var r = delta.cross(Vector3.UP).normalized()
			var theta = atan2(delta.x, delta.z)
			for s in [-1.0, 1.0]:
				var shift = r * 0.759 * s + Vector3.UP * 0.077
				line(a + shift, b + shift, 0.084, "metal", "6d6255", false)
			for t in 4:
				var c = a.lerp(b, 0.25 * t)
				box(c, Vector3(2.698, 0.084, 0.227), "plank", "8e8372", false, Vector3(0.0, theta, 0.0), true)
		seal()
	start("freight", Vector3(437.93, 9.0, -1.49))
	for i in 3:
		var z = -16.21 + i * 14.711
		var x = (z + 10.0) * 0.048
		box(Vector3(x, 1.021, z), Vector3(3.114, 0.284, 14.264), "rust", "787369", true, Vector3(0.0, 0.05, 0.0))
		for s in [1.0, -1.0]:
			for j in [-1.0, 1.0]:
				var p = Vector3(x, 0.577, z + 4.802 * s + 0.863 * j)
				pipe(p - Vector3.RIGHT * 1.38, p + Vector3.RIGHT * 1.38, 0.542, "metal", "393632", 14, false)
		if i != 1:
			freight_box(Vector3(x, 1.166, z - 3.411), 0.05, "7d4231", i + 49)
			freight_box(Vector3(x, 1.166, z + 3.411), 0.05, "4e6454", i + 52)
		else:
			for j in range(4):
				pipe(Vector3(x - 0.945 + j * 0.644, 1.52, z - 5.983), Vector3(x - 0.413 + j * 0.644, 1.526, z + 6.13), 0.316, "rust", "73675a", 12, false)
	seal()

func reservoir():
	site("pier")
	pitched_house(Vector3(-3.0, 0.0, 1.21), -0.07, 1, "food", "ЛОДОЧНАЯ")
	shed(Vector3(10.113, 0.0, 0.31), -0.039, 1, "mil")
	prop("dead", Vector3(-12.712, 0.0, 5.69), 0.7, 1.06)
	street_lamp(5.544, -4.71)
	container("tools", Vector3(-8.927, 0.019, -3.141), -0.11)
	pier(-10.0, -5.55, 34)
	seal()
	site("boat")
	pier(1.0, -2.016, 38)
	woodpile(-4.56, 0.877, 3, PI * 0.5)
	street_lamp(4.89, -0.62)
	prop("barrel", Vector3(4.74, 0.0, 0.797), -0.514)
	prop("fuel", Vector3(3.646, 0.012, 0.868), -0.139)
	container("tools", Vector3(-2.915, 0.012, -1.544), 0.32)
	seal()

	start("island", land.point(-161.0, -142.0))
	prop("stump", Vector3(-1.736, 0.0, -0.351), 0.322, 1.419)
	container("bag", land.point(-160.673, -142.642, 0.01) - zone.origin, 0.228, "island")
	prop("pile", Vector3(-1.437, 0.056, -1.185), 0.214, 1.46, false)
	seal()

func pier(x, z, n):
	var end = z - n * 0.554
	var len0 = z - end
	box(Vector3(x, 0.024, z - len0 * 0.5), Vector3(2.416, 0.212, len0), "boards", "968576")
	for i in range(n):
		var p = Vector3(x, 0.101, z - 0.277 - i * 0.554)
		box(p, Vector3(2.54, 0.081, 0.538), "wood", "b7aa93", false, Vector3(0.018, rng.randf_range(-0.018, 0.018), rng.randf_range(-0.013, 0.013)))
		if i % 5 == 0:
			for s in [-1.0, 1.0]:
				pipe(p + Vector3(s * 1.16, -6.42, 0.0), p + Vector3(s * 1.16, 0.583, 0.0), 0.139, "wood", "806c56", 9, false)
	box(Vector3(x, 0.01, end - 1.49), Vector3(6.765, 0.233, 3.11), "boards", "b5ac97")
	prop("tire", Vector3(x - 3.426, -0.266, end - 1.486), PI * 0.49, 0.957, false)
	prop("tire", Vector3(x + 3.427, -0.266, end - 1.483), PI * 0.51, 0.915, false)
	container("travel", Vector3(x + 2.334, 0.145, end - 1.842), -0.327)
	prop("barrel", Vector3(x - 2.184, 0.136, end - 0.855), -0.217)

func watch_post():
	site("tower")
	tower(Vector3(4.0, 0.0, -4.0), 16.41)
	shed(Vector3(-4.0, 0.0, 3.0), -0.206, 0, "mil")
	seal()
	site("hunting")
	pitched_house(Vector3(-3.66, 0.0, -2.625), 0.637, 3, "mil", "ЕГЕРЬ")
	woodpile(3.8, -9.121, 4, 0.366)
	prop("dead", Vector3(-3.027, 0.009, 8.37), -0.523)
	container("cache", Vector3(1.827, 0.011, -7.52), 0.14)
	seal()

func farm():
	site("farm")
	warehouse(Vector3(-35.7, 0.0, -4.86), 1.57, 21.2, 36.4, 0, "С О В Х О З   «К Л Ю Ч И»", "food")
	pitched_house(Vector3(34.8, 0.0, -22.1), 0.123, 0, "office", "ПРАВЛЕНИЕ")
	shed(Vector3(53.8, 0.0, -21.2), -0.17, 1, "med")
	tank(Vector3(-9.2, 0.0, -23.1), 3.09, 9.64, 2)
	tank(Vector3(-1.4, 0.0, -23.1), 3.12, 9.76, 2)
	for i in range(4):
		var a = Vector3(-54.5 + i * 25.67, 0.0, 13.324)
		yard_fence(a, a + Vector3.RIGHT * 18.76, 1.21, true)
		yard_fence(a, a + Vector3.BACK * 18.72, 1.29, true)
		for j in range(3):
			bale(a + Vector3(2.33 + j * 1.675, 0.0, 3.52 + 0.2 * j), 1.57 + j * 0.022)
	for i in range(3):
		stockpile(Vector3(51.81, 0.0, -8.38 + i * 5.24), 3 - i)
	wind_pump(Vector3(17.71, 0.0, -19.156))
	prop("@truck", Vector3(-23.0, 0.0, 9.47), 1.371)
	prop("@sedan", Vector3(40.3, 0.0, -10.01), -1.281)
	container("travel", Vector3(38.348, 0.029, -8.25), -0.182)
	container("tools", Vector3(-18.41, 0.0, 11.162), 0.014)
	street_lamp(-12.0, -13.4)
	woodpile(28.219, -12.7, 4, 0.161)
	seal()

func wind_pump(p):

	var old = frame
	part(p, -0.47)
	for j in range(3):
		var a = TAU * j / 3.0
		var r = Vector3(sin(a), 0.0, cos(a))
		var v = Vector3(sin(a + TAU / 3.0), 0.0, cos(a + TAU / 3.0))
		line(r * 1.57, r * 0.11 + Vector3.UP * 12.4, 0.153, "metal", "83796e", false)
		collider(frame.translated_local(r * 1.432 + Vector3.UP * 1.413), Vector3(0.3, 2.94, 0.32), "metal")
		for row in range(6):
			var p0 = r * (1.57 - row * 0.234) + Vector3.UP * 2.0 * row
			line(p0, v * (1.57 - row * 0.234) + Vector3.UP * 2.0 * row, 0.092, "metal", "827563")
			line(p0, v * (1.57 - (row + 1) * 0.234) + Vector3.UP * 2.0 * (row + 1), 0.078, "metal", "827563")
	var center = Vector3(0.0, 12.43, 1.165)
	pipe(center, center - Vector3.BACK * 4.72, 0.135, "rust", "7b5b3a", 9, false)
	box(Vector3(0.0, 12.935, -3.68), Vector3(0.142, 1.53, 1.75), "paint", "9c8d78", false)
	pipe(center - Vector3.BACK * 0.17, center + Vector3.BACK * 0.171, 0.572, "paint", BRICK, 16, false)
	for n in range(16):
		var a = TAU * n / 16.0
		var dir = Vector3(cos(a), sin(a), 0.0)
		line(center, center + dir * 3.067, 0.047, "metal", "786851", false)
		if n not in [4, 10, 12]:
			box(center + dir * 2.355, Vector3(1.864, 0.611, 0.058), "zinc", "baa485", false, Vector3(0.45, 0.0, a))
		line(center + dir * 2.88, center + Vector3(cos(a + PI / 8.0), sin(a + PI / 8.0), 0.0) * 2.88, 0.085, "metal", BRICK, false)
	frame = old

func depot():
	site("depot")
	warehouse(Vector3(11.8, 0.0, -8.8), PI, 23.0, 28.5, 3, "А В Т О Б А З А", "tools")
	shed(Vector3(-22.78, 0.0, 16.81), 0.0, 2, "mil")
	for j in 4:
		var x = -25.74 + j * 11.392
		prop("@truck" if j in [0, 3] else "@van", Vector3(x, 0.0, -14.824 if j < 2 else 14.427), -0.085 + j * 0.035)
		prop("tyres", Vector3(x + 2.36, 0.0, -10.381 if j < 2 else 18.472), 0.141 + j * 0.127)
	for n in range(4): prop("barrel", Vector3(-24.51, 0.0, 3.64 + n * 0.877), n * PI * 0.12)
	freight_box(Vector3(-29.72, 0.0, -3.806), 0.16, "9e453a", 71)
	yard_fence(Vector3(-31.0, 0.0, 25.636), Vector3(31.24, 0.0, 25.636), 2.53)
	yard_fence(Vector3(29.99, 0.0, -26.0), Vector3(29.99, 0.0, 25.61), 2.53, true)
	container("travel", Vector3(-16.3, 0.0, -9.17), -2.671)
	container("tools", Vector3(-22.814, 0.0, 4.813), -2.817)
	street_lamp(-17.0, -2.42)
	street_lamp(18.0, 10.72)
	seal()

func granary():
	site("granary")
	warehouse(Vector3(29.831, 0.0, 4.27), 0.0, 22.0, 42.2, 0, "П Р И Ё М Н А Я", "food")
	for j in range(5):
		var x = -43.21 + j * 11.247
		for i in 2:
			tank(Vector3(x, 0.0, -19.677 + i * 11.99), 5.45, 20.37, 0 if j % 2 else 2)
		box(Vector3(x, 24.195, -13.754), Vector3(0.815, 0.714, 13.914), "metal", "84806f", false)
		street_lamp(x, 3.21)
	box(Vector3(-20.753, 24.93, -14.25), Vector3(56.21, 1.371, 2.04), "roof", "a49b8b", false)
	bar(Vector3(-48.66, 25.71, -13.29), Vector3(7.22, 25.71, -13.29), 1.06, RAIL, 1.06)
	box(Vector3(-21.29, 14.34, -31.579), Vector3(11.482, 28.68, 8.84), "spent", "cec3b0")
	box(Vector3(-21.346, 28.851, -31.574), Vector3(12.013, 0.389, 9.36), "roof", "756c63", false)
	box(Vector3(-21.325, 25.226, -21.833), Vector3(3.382, 1.479, 14.425), "roof", "ada98e", false)
	text_sign("1 9 6 6", Vector3(-21.323, 26.936, -27.094), 0.843, BRICK, 0.0, false, true)
	pitched_house(Vector3(-26.442, 0.0, 25.573), 0.0, 4, "office", "ВЕСОВАЯ")
	shed(Vector3(-42.157, 0.0, 23.157), 0.324, 1, "tools")
	prop("@truck", Vector3(-5.153, 0.0, 16.081), 1.046)
	prop("reel", Vector3(-10.689, 0.0, 18.157), -0.61)
	woodpile(10.157, 12.151, 5, -0.617)
	container("mil", Vector3(-11.972, 0.021, 18.476), -0.05)
	container("bag", Vector3(-32.831, 0.012, -29.47), -0.336)
	for j in range(6):
		stockpile(Vector3(46.129, 0.0, -19.211 + j * 7.612), (j + 1) % 4)
	seal()

func bale(p: Vector3, a: float):
	var dir = Vector3(sin(a), 0.0, cos(a))
	var mid = p + Vector3.UP * 0.707
	var tint = ["c19e67", "b4935c", "ab874a", "dac181"][rng.randi_range(0, 3)]
	pipe(mid - dir * 0.709, mid + dir * 0.709, 0.765, "hay", tint, 16, false)
	for s in [-1.0, 1.0]:
		pipe(mid + dir * 0.404 * s, mid + dir * 0.43 * s, 0.771, "fabric", "a49f81", 16, true, false)
		for j in range(3):
			var off = 0.728 + j * 0.007
			pipe(mid + dir * s * (off - 0.022), mid + dir * s * off, 0.68 - j * 0.177, "hay", tint, 16, true)
	collider(frame * Transform3D(Basis(Vector3.UP, a), mid), Vector3(1.332, 1.35, 1.441), "fabric")

func hay():
	site("shed")
	shed(Vector3(-2.46, 0.0, -4.4), -0.43, 0, "tools")
	wind_pump(Vector3(9.691, 0.0, -5.203))
	woodpile(2.161, 8.34, 4, 0.731)
	container("bag", Vector3(6.041, 0.043, 6.154), -1.42)
	seal()
	for area in [Vector4(-203, 183, 66, 48), Vector4(-55, 239, 39, 38), Vector4(285, 118, 64, 57), Vector4(372, 255, 47, 50), Vector4(-417, -31, 39, 26), Vector4(-545, 168, 58, 43), Vector4(-47, 354, 42, 27)]:
		var base = land.point(area.x, area.y)
		start("harvest_" + str(int(area.x)), base)
		for j in range(16):
			var x = area.x + rng.randf_range(- area.z, area.z)
			var z = area.y + rng.randf_range(- area.w, area.w)
			var t = land.weights(x, z)
			if t.r > 0.08 or t.g > 0.14 or t.a > 0.13: continue
			var p = land.point(x, z, -0.031)
			if absf(p.y - land.height(x + 0.751, z - 0.611)) > 0.324: continue
			bale(p - base, rng.randf_range(-0.8, 0.9))
		seal()

func pump():
	site("pump")
	pitched_house(Vector3(-16.33, 0.0, -7.43), PI, 2, "tools", "НАСОСНАЯ")
	shed(Vector3(-15.0, 0.0, 12.058), 1.92, 2, "med")
	for x in [4.22, 17.866]:
		tank(Vector3(x, 0.0, -11.546), 5.941, 8.742, 1)
		tank(Vector3(x, 0.0, 3.418), 5.941, 7.101, 3)
		pipe(Vector3(x, 0.854, 8.68), Vector3(x, 0.854, 18.187), 0.377, "metal", "6b8377", 16, false)
		collider(frame.translated_local(Vector3(x, 0.862, 13.378)), Vector3(0.7, 0.715, 9.475), "metal")
		prop("valve", Vector3(x, 1.212, 12.649), 0.07, 1.88, false)
	pipe(Vector3(4.15, 0.854, 18.21), Vector3(18.08, 0.854, 18.21), 0.42, "metal", "6c7c75", 14, false)
	collider(frame.translated_local(Vector3(11.115, 0.854, 18.21)), Vector3(14.0, 0.8, 0.8), "metal")
	container("tools", Vector3(11.042, 0.0, 11.357), 0.461)
	prop("reel", Vector3(0.371, 0.0, 14.803), -0.19)
	prop("@van", Vector3(-3.582, 0.0, 5.679), 0.84)
	yard_fence(Vector3(-28.41, 0.0, -23.08), Vector3(26.85, 0.0, -23.08), 2.35, true)
	street_lamp(24.0, 15.4)
	seal()

func outskirts():


	var points = [Vector2(-345, 62), Vector2(-168, 66), Vector2(43, -185), Vector2(391, 175), Vector2(-320, -359), Vector2(183, 61), Vector2(-479, 273)]
	for j in points.size():
		var pt = points[j]
		var origin = land.point(pt.x, pt.y)
		start("rest_" + str(j), origin)
		var p = land.point(pt.x + 4.183, pt.y - 2.968) - origin
		prop("@sedan" if j % 2 else "@van", p - Vector3.UP * 0.043, j * 1.152)
		var q = land.point(pt.x + 1.08, pt.y - 1.833) - origin
		container(["bag", "tools", "food", "travel", "office", "med", "cache"][j], q, j * 0.735)
		for n in range(2):
			var t = land.point(pt.x - 3.522, pt.y + 1.741 + n * 1.68) - origin
			prop("roadblock", t, j * 0.352)
		seal()

func gates():
	for id in ["west", "east"]:
		site(id)
		gate(Vector3.ZERO, true)
		var s = 1.0 if id == "west" else -1.0
		var pos = Vector3(- s * 9.333, 0.0, 4.676)

		pipe(pos, pos + Vector3.UP * 6.217, 0.094, "metal", "737260", 10, false)
		collider(frame.translated_local(pos + Vector3.UP * 2.6), Vector3(0.17, 5.2, 0.17), "metal")
		box(pos + Vector3.UP * 4.516, Vector3(0.179, 2.325, 6.352), "enamel", "28564c", false)
		box(pos + Vector3.UP * 5.858, Vector3(0.384, 0.462, 0.432), "bulb", "61dbac", false)
		for side in [-1.0, 1.0]:
			var ang = side * PI * 0.5
			text_sign("ВЫХОД  %s" % ("01" if s > 0 else "02"), pos + Vector3(0.107 * side, 4.969, 0.0), 0.642, "e0f2d4", ang, true, true)
			text_sign("НА ТРАССУ" if s > 0 else "К СТАНЦИИ", pos + Vector3(0.108 * side, 4.053, 0.0), 0.342, "d3e8cd", ang)
		lamp(pos + Vector3.UP * 5.944, 4.17, 6.856, "69ffd0", 146.0)
		prop("@truck", Vector3(- s * 16.671, 0.0, -5.97), s * 1.391)
		seal()

func main_road():
	var i = 0
	for road in land.district.roads:
		var prev = null
		var n = 0
		for j in range(1, road.size() - 1, 10):
			var a = Vector2(road[j][0], road[j][1])
			var b = Vector2(road[j + 1][0], road[j + 1][1])
			var side = (b - a).normalized().orthogonal()
			var foot = a + side * 8.582
			if absf(foot.x) > 661.0 or absf(foot.y) > 477.0 or land.cover(foot.x, foot.y).a > 0.29:
				prev = null
				continue
			var origin = land.point(foot.x, foot.y)
			start("grid_" + str(i), origin)
			pole(0, 0)
			if prev != null: wires(prev - origin + Vector3.UP * 8.44, Vector3.UP * 8.44, 1.068, Vector3(side.x, 0.0, side.y))
			prev = origin
			if n % 4 == 1:
				var p = a - side * 6.45
				var t = land.point(p.x, p.y) - origin
				box(t + Vector3.UP * 0.436, Vector3(0.242, 1.132, 0.267), "cement", "c2baab")
				trim(t.x, t.y + 0.731, t.z, 0.246, 0.182, 0.273, "paint", "242520")
			seal()
			i += 1
			n += 1
