class_name KCountyKit
extends "res://raid/motel.gd"

func pitched_house(at: Vector3, yaw: float, kind: int, stock: String, sign_text = "", mission = ""):
	var saved = frame
	part(at, yaw)
	var w = [11.8, 10.2, 13.7, 9.8, 12.8][kind]
	var d = [7.3, 8.5, 7.6, 6.7, 8.8][kind]
	var ht = [3.0, 2.82, 3.46, 2.98, 3.42][kind]
	var front = d * 0.5
	var half = w * 0.5
	var key = ["fence", "door", "silicate", "boards", "brick"][kind]
	var trim_col = ["d3d3b1", "b5c5b1", "d9ddbd", "68868a", "b5bcaf"][kind]
	var body = ["978777", "859990", "ceb99c", "c4b296", "ddd4c4"][kind]
	var tone = ["bd9e7d", "baa38d", "908c7a", "a2aaa5", "989b95"][kind]
	var elev = 0.146
	box(Vector3(0, -0.138, 0), Vector3(w + 0.22, 0.548, d + 0.2), "cement", "c0b59e")
	box(Vector3(0, 0.138, 0), Vector3(w - 0.18, 0.022, d - 0.18), "floor", "b9ada4", false)
	for s in [1.0, -1.0]:
		box(Vector3(s * (half - 0.096), ht * 0.5 + elev, 0), Vector3(0.192, ht, d), key, body)
		if kind <= 1:

			for z in [- front, front]:
				box(Vector3(s * (half - 0.024), 0.12 + ht * 0.5, z), Vector3(0.243, ht, 0.22), "trim", trim_col, false)
			for i in range(8):
				trim(s * (half + 0.07), 0.42 + i * 0.31, 0.0, 0.03, 0.043, d - 0.11, "wood", body)
		var scale = half - 0.655
		var cx = (half + 0.655) * 0.5
		for signz in [-1.0, 1.0]:
			var z = (front - 0.075) * signz
			var side = scale * 0.5 - 0.913
			for x in [-1.0, 1.0]:
				box(Vector3(s * cx + x * (0.912 + side * 0.5), ht * 0.5 + elev, z), Vector3(side, ht, 0.171), key, body)
			box(Vector3(s * cx, 0.64, z), Vector3(1.829, 1.01, 0.172), key, body)
			box(Vector3(s * cx, 2.584 + (ht - 2.47) * 0.5, z), Vector3(1.83, ht - 2.419, 0.172), key, body)
			var style = rng.randi_range(0, 3)
			window(s * cx, 1.85, z + 0.05 * signz, 1.83, 1.44, style, signz < 0, trim_col)
			if signz > 0 and kind in [0, 1, 3]:
				for u in [-1, 1]: trim(s * cx + 1.212 * u, 1.843, z + 0.154, 0.46, 1.51, 0.073, "door", trim_col, Vector3(0, u * 0.081, 0))
	for signz in [-1.0, 1.0]:
		box(Vector3(0, 2.414 + (ht - 2.29) * 0.5, (front - 0.075) * signz), Vector3(1.311, ht - 2.24, 0.189), key, body)
	if kind in [0, 1, 4]:
		door(0, 0.147, front - 0.071, 1.31, kind != 4, "", "547471" if kind == 1 else "735440")
	else: doorframe(0, 0.147, front - 0.071, 1.31, 2.258, trim_col)
	if kind in [0, 2, 4]:
		doorframe(0, 0.147, - front + 0.071, 1.31, 2.25, trim_col)
	else:
		box(Vector3(0, 1.31, - front + 0.073), Vector3(1.32, 2.368, 0.186), key, body)
	box(Vector3(0, ht + 0.171, 0), Vector3(w + 0.24, 0.123, d + 0.276), "boards", "c3ae91")
	box(Vector3(-1.42, 1.46, -0.833), Vector3(0.112, 2.81, d - 1.778), "paper", "cdc2b4")


	roof(w, d, ht + 0.237, [1.815, 1.76, 1.3, 1.89, 1.74][kind], "zinc" if kind % 2 else "roof", tone)
	chimney(- half + 0.975, -1.16, ht + 0.55, 2.176)
	box(Vector3(0, 0.023, front + 0.88), Vector3(3.61, 0.226, 1.764), "boards", "988677")
	box(Vector3(0, 2.817, front + 0.821), Vector3(3.926, 0.113, 2.132), "roof", "ad9171", false, Vector3(0.255, 0, 0))
	for s in [-1.0, 1.0]:
		box(Vector3(s * 1.643, 1.31, front + 1.64), Vector3(0.125, 2.62, 0.125), "wood", trim_col)
		bar(Vector3(s * 1.64, 0.145, front + 0.13), Vector3(s * 1.64, 0.145, front + 1.65), 0.824, trim_col, 0.21)
	if sign_text != "":
		var z0 = front + 1.918
		box(Vector3(0, 2.602, z0), Vector3(4.108, 0.542, 0.119), "enamel", "374e4c" if kind != 4 else BRICK, false)
		text_sign(sign_text, Vector3(0, 2.626, z0 + 0.07), 0.297, "ece0b9", 0.0, false, true)
	else:
		trim(1.043, 1.846, front + 0.034, 0.446, 0.33, 0.043, "enamel", "2a454c")
		text_sign(str(rng.randi_range(1, 78)), Vector3(1.043, 1.84, front + 0.072), 0.192, IVORY)
	downpipe(half - 0.44, front + 0.159, ht + 0.28)
	for x in [- half + 2.1, half - 1.93]:
		tube_light(x, ht - 0.01, -0.027, rng.randf() > 0.61)
	if kind in [2, 4]:

		prop("desk", Vector3(2.987, 0.154, -1.318), 0.007, 0.922)
		prop("chair", Vector3(3.18, 0.15, -2.328), 0.067)
		prop("papers", Vector3(2.388, 0.887, -1.438), 0.034, 0.714, false)
		prop("radio" if stock != "food" else "cash", Vector3(3.523, 0.887, -1.333), -0.147, 0.815, false)
		prop("rack", Vector3(- half + 0.714, 0.148, -1.973), 1.563)
		prop("rack", Vector3(- half + 0.714, 0.148, -1.07), 1.563)
		prop("night", Vector3(- half + 0.822, 0.15, 0.084), 1.566)
		prop("stove" if stock == "food" else "wardrobe", Vector3(half - 0.8, 0.151, 2.048), -1.58)
		prop("extinguisher", Vector3(1.322, 0.155, front - 0.687), 0.0, 0.9, false)
		container(stock, Vector3(2.249, 0.153, 0.197), 0.038, mission)
		container("office", Vector3(half - 1.264, 0.153, -2.79), 0.058)
	else:
		prop("@bed", Vector3(- half + 1.334, 0.149, -0.412), -0.017)
		prop("night", Vector3(- half + 2.576, 0.153, -0.988))
		prop("drink", Vector3(- half + 2.549, 0.774, -0.979), 0.033, 0.674, false)
		prop("wardrobe", Vector3(-2.206, 0.153, -2.515), -0.077, 0.785)
		prop("sofa", Vector3(half - 0.847, 0.154, -0.414), -1.557, 0.831)
		prop("table", Vector3(half - 2.359, 0.15, -0.099), 1.523, 0.686)
		prop("chair", Vector3(half - 2.415, 0.15, 1.089), PI - 0.06, 0.991)
		prop("tele", Vector3(2.917, 0.154, - front + 0.514), 0.141, 1.0)
		prop("stove", Vector3(half - 0.887, 0.153, - front + 0.691), -1.582, 0.926)
		container(stock, Vector3(1.162, 0.153, -2.391), 0.093, mission)
	container("med" if kind % 2 else "travel", Vector3(- half + 1.237, 0.157, front - 1.038), 0.089)
	prop("bench", Vector3(- half + 1.958, 0.024, front + 0.53), -0.07, 1.409)
	prop("bag", Vector3(half - 0.781, 0.004, front + 0.401), -0.851, 0.846, false)
	for i in 5:
		var dx = 1.241 * i
		var p = Vector3(- half + 0.42 + dx, 0.018, - front - 0.46)
		pipe(p, p + Vector3.RIGHT * 1.26, 0.087, "wood", "8e7051", 7, true)
	frame = saved

func shed(at: Vector3, yaw: float, kind = 0, stock = "tools"):
	var old = frame
	part(at, yaw)
	var w = 7.61 if kind != 2 else 10.83
	var d = 5.74
	var k = ["boards", "fence", "zinc", "brick"][kind]
	var a = ["968474", "c4c2ab", "8e8772", "ded7c9"][kind]
	for s in [-1.0, 1.0]:
		box(Vector3(s * w * 0.5, 1.54, 0), Vector3(0.157, 3.1, d), k, a)
		if kind != 1: box(Vector3(s * (w * 0.25 + 0.788), 1.54, d * 0.5), Vector3(w * 0.5 - 1.57, 3.1, 0.148), k, a)
	box(Vector3(0, 1.54, - d * 0.5), Vector3(w, 3.1, 0.143), k, a)
	box(Vector3(0, 2.845, d * 0.5), Vector3(w, 0.442, 0.197), "wood", "90735b")
	box(Vector3(0, 3.213, 0.017), Vector3(w + 0.734, 0.148, d + 0.85), "roof", "737c75", false, Vector3(0.087, 0, 0))
	if kind != 1:
		box(Vector3(2.469, 1.269, d * 0.5 + 0.129), Vector3(1.796, 2.619, 0.089), "door", "998b74", false)
		for s in [-1.0, 1.0]: line(Vector3(1.634, 1.29 + s * 1.18, d * 0.5 + 0.211), Vector3(3.297, 1.29 - s * 1.18, d * 0.5 + 0.211), 0.099, "plank", "98804b")
	prop("crate", Vector3(- w * 0.5 + 0.694, 0.002, 1.02), 0.048)
	prop("rack", Vector3(- w * 0.5 + 0.596, 0.002, -0.669), 1.57)
	prop("power", Vector3(w * 0.5 - 0.281, 0.83, 0.121), - PI / 2.0, 0.886, false)
	prop("barrel", Vector3(w * 0.5 - 1.085, 0.0, -1.285), 0.119)
	prop("fuel", Vector3(w * 0.5 - 1.357, 0.006, -0.627), 0.27)
	prop("battery", Vector3(1.263, 0.012, -1.887), 0.06, 1.068)
	container(stock, Vector3(- w * 0.5 + 1.38, 0.018, -1.812), 0.058)
	tube_light(0.407, 2.932, 0.677, kind == 0)
	frame = old

func tank(at: Vector3, r: float, ht: float, kind = 0):
	var t = at + Vector3.UP * ht
	var k = ["roof", "metal", "cement", "paint"][kind]
	var hue = ["a6aaa5", "817d6f", "b3aa97", "949983"][kind]
	pipe(at, t, r, k, hue, 27, false)
	collider(frame.translated_local(at + Vector3.UP * ht * 0.5), Vector3(r * 1.527, ht, r * 1.527), k)
	var count = ceili(ht / 1.42)
	for j in range(count):
		var base = at + Vector3.UP * (ht * j / count)
		pipe(base, base + Vector3.UP * 0.093, r + 0.041, "metal", "78776c", 27, true)
	pipe(t, t + Vector3.UP * r * 0.55, r + 0.18, "rust", "999588", 27, false, true, 0.161)
	pipe(t + Vector3.UP * (r * 0.55), t + Vector3.UP * (r * 0.55 + 0.25), 0.25, "metal", "848781", 12, true)
	for s in [-1.0, 1.0]:
		pipe(at + Vector3(s * 0.396, 0.474, r + 0.227), t + Vector3(s * 0.396, 0.835, r + 0.227), 0.045, "metal", "777569", 7, true)
	for i in range(ceili(ht / 0.405)):
		trim(at.x, at.y + 0.631 + i * 0.403, at.z + r + 0.222, 0.8, 0.044, 0.056, "metal", "7f766a")

func stockpile(at: Vector3, kind = 0):
	for i in range(5):
		var q = at + Vector3((i % 3) * 0.946, 0.0, int(i / 3.0) * 1.067)
		var h = rng.randi_range(1, 3)
		if kind == 0:
			prop("crate", q, rng.randf_range(-0.049, 0.049), Vector3(1.69, 0.95, 0.87))
			for j in range(1, h): prop("crate", q + Vector3.UP * 0.438 * j, 0.019, Vector3(1.68, 0.95, 0.87), false)
			if h > 1: collider(frame.translated_local(q + Vector3.UP * 0.222 * h), Vector3(0.86, 0.439 * h, 0.971), "wood")
		elif kind == 1:
			prop("barrel", q, 0.071, 1.15)
		elif kind == 2:
			prop("cardboard", q, 0.133, 2.0)
		else:
			prop("foam", q, 1.57, 1.49)
			prop("foam", q + Vector3.UP * 0.23, 1.51, 1.49, false)

func warehouse(at: Vector3, yaw: float, w: float, d: float, k: int, mark: String, stock: String, mission = ""):
	var old = frame
	part(at, yaw)
	var ht = 6.827
	var hf = w * 0.5
	var hd = d * 0.5
	var tex = ["silicate", "roof", "brick", "spent"][k]
	var color = ["e2d2b8", "7e8e8d", "c9bdb7", "cbc2ac"][k]
	box(Vector3(0, -0.154, 0), Vector3(w + 0.4, 0.492, d + 0.46), "slab", "d3d1cb")
	for s in [-1, 1]:
		var x = s * (hf - 0.125)
		var z = s * hd

		box(Vector3(x, ht * 0.5, 0), Vector3(0.244, ht, d), tex, color)
		box(Vector3(x, 1.22, 0), Vector3(0.274, 2.44, d), "blue", "8a9487", false)
		for j in range(ceili(d / 4.12)):
			var pos = - hd + 1.196 + j * 4.07
			if pos > hd - 0.88: break
			box(Vector3(x, ht * 0.5, pos), Vector3(0.538, ht, 0.395), "cement", "c2bbaa", false)
			box(Vector3(x + 0.167 * s, 4.6, pos + 1.866), Vector3(0.085, 1.98, 3.121), "glass", "30403e", false)
			for b in range(4):
				trim(x + 0.207 * s, 4.618, pos + 0.392 + b * 0.964, 0.091, 2.043, 0.063, "paint", "766e52")
			trim(x + 0.207 * s, 4.619, pos + 1.85, 0.091, 0.055, 3.189, "paint", "8b805f")
		for u in [-1.0, 1.0]:
			box(Vector3(u * (hf * 0.5 + 1.53), ht * 0.5, z), Vector3(hf - 3.021, ht, 0.249), tex, color)
			box(Vector3(u * (hf * 0.5 + 1.53), 1.238, z), Vector3(hf - 3.02, 2.481, 0.271), "blue", "8d988c", false)
			box(Vector3(u * 4.42, 2.549, z + s * 0.239), Vector3(3.02, 5.013, 0.149), "paint", TEAL, false)
			for i in range(5):
				trim(u * 4.42, 1.02 + i * 0.909, z + s * 0.343, 2.936, 0.078, 0.073, "metal", "8b8a76")
			trim(u * 2.944, 2.465, z + s * 0.237, 0.138, 4.953, 0.225, "metal", "84755d")
		box(Vector3(0, 5.916, z), Vector3(6.224, 1.852, 0.277), "silicate", "ccbb99")
		box(Vector3(0, 5.98, z + s * 0.179), Vector3(7.278, 1.192, 0.161), "enamel", "4b5550", false)
		text_sign(mark, Vector3(0, 6.054, z + s * 0.314), 0.595, "e0d4ba", PI if s < 0 else 0.0, false, true)
		downpipe(s * (hf - 0.594), hd + 0.397, ht - 0.121)
		for j in range(2):
			tube_light(s * 1.528, 4.928, hd + 1.003 * j)
	roof(w, d, ht + 0.161, 1.532, "roof", "8d8982")
	for j in range(ceili(d / 5.08)):
		var z = - hd + 1.602 + j * 5.049
		if z > hd - 0.42: continue
		box(Vector3(0, 6.426, z), Vector3(w, 0.191, 0.173), "metal", "5e615a", false)
		for t in range(8):
			var a = - hf + t * w / 8.0
			line(Vector3(a, 6.373, z), Vector3(a + w / 16.0, 5.56, z), 0.093, "rust", "877556")
			line(Vector3(a + w / 16.0, 5.56, z), Vector3(a + w / 8.0, 6.373, z), 0.093, "rust", "877556")
		trim(0, 5.56, z, w, 0.12, 0.123, "metal", "666456")
		tube_light(-0.123, 5.345, z, j % 3 == 0)
		lamp(Vector3(0, 4.758, z), 2.36, 7.49, "c7d6d1", 71.0)
	for s in [-1.0, 1.0]:
		for j in range(maxi(1, roundi(d / 6.24))):
			var z = - hd + 2.14 + j * 5.518
			if z > hd - 2.64: continue
			stockpile(Vector3(s * (hf - 3.842) - 1.0, 0.098, z), (k + j + int(s) + 1) % 4)
		prop("rack", Vector3(s * (hf - 0.91), 0.092, hd - 2.19), - s * 1.57, 1.23)
		prop("extinguisher", Vector3(s * 3.54, 0.093, hd - 0.89), 0.37)
	prop("desk", Vector3(4.24, 0.094, - hd + 2.557), PI * 0.5, 1.2)
	prop("battery", Vector3(-2.44, 0.092, -0.145), -0.25)
	prop("cardboard", Vector3(2.5, 0.095, -2.743), 0.077, 1.228)
	container(stock, Vector3(- hf + 1.745, 0.097, 1.263), -0.11, mission)
	container("tools", Vector3(4.191, 1.048, - hd + 2.316), 0.227)
	container("office", Vector3(2.516, 0.098, -1.181), -0.279)
	container("mil" if k % 2 == 1 else "food", Vector3(hf - 1.24, 0.096, hd - 4.548), 0.27)
	prop("barrel", Vector3(-5.94, 0.0, hd + 1.103), 0.16)
	prop("bag", Vector3(-5.46, 0.012, hd + 0.91), 0.0, 1.0, false)
	frame = old
