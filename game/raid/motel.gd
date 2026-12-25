class_name KMotel
extends "res://raid/buildings.gd"

const STORY = 3.18
const ROOM = 4.8

func motel():
	start("motel", Vector3(0.0, land.pads.motel.h, 0.0))
	box(Vector3(0, -0.18, 0.83), Vector3(38.87, 0.52, 12.69), "slab", "adaba2")
	box(Vector3(0, 3.138, 0.83), Vector3(38.9, 0.24, 12.72), "slab", "cac9bc")
	box(Vector3(0, 6.414, 0.2), Vector3(39.04, 0.21, 11.86), "cement", "aca794")
	for side in [-1, 1]:
		box(Vector3(19.25 * side, 3.23, -0.37), Vector3(0.305, 6.45, 10.25), "silicate")
		box(Vector3(19.25 * side, 0.43, -0.36), Vector3(0.334, 0.81, 10.27), "bluebrick", "9aaca5")
		for x in [18.86 * side]:
			downpipe(x, 4.92, 6.35)
		box(Vector3(18.85 * side, 6.61, -0.2), Vector3(0.45, 0.48, 10.49), "silicate", "c0bfb1", false)
	for layer in 2:
		var y = 0.08 + layer * STORY
		for n in 8:
			var x = -16.8 + n * ROOM
			var num = (layer + 1) * 100 + n + 1
			var lobby = layer == 0 and (n == 3 or n == 4)
			var back_open = not n in [0, 2, 7] and num != 107
			if n > 0 and not (n == 4 and lobby):
				box(Vector3(x - 2.4, y + 1.5, 0.68), Vector3(0.16, 3.08, 7.72), "walls", "e5d9c1")
			if n in [0, 7]:
				box(Vector3(x, y + 1.49, -5.39), Vector3(ROOM, 3.12, 0.185), "silicate")
			elif n in [1, 5]:
				box(Vector3(x - 1.55, y + 1.49, -5.39), Vector3(1.705, 3.12, 0.205), "silicate")
				box(Vector3(x + 1.55, y + 1.49, -5.39), Vector3(1.706, 3.12, 0.205), "silicate")
				box(Vector3(x, y + 2.677, -5.39), Vector3(1.407, 0.801, 0.205), "silicate")
				doorframe(x, y, -5.39, 1.4, 2.26, "aaa68c")
				if layer == 1: bar(Vector3(x - 0.77, y, -5.57), Vector3(x + 0.77, y, -5.57), 0.98)
			else:
				box(Vector3(x - 1.75, y + 1.49, -5.39), Vector3(1.305, 3.12, 0.2), "silicate")
				box(Vector3(x + 1.75, y + 1.49, -5.39), Vector3(1.305, 3.12, 0.2), "silicate")
				box(Vector3(x, y + 0.619, -5.39), Vector3(2.21, 1.24, 0.2), "bluebrick", "d0cfc5")
				box(Vector3(x, y + 2.732, -5.39), Vector3(2.21, 0.71, 0.2), "silicate")
				window(x, y + 1.805, -5.39, 2.2, 1.143, (n + layer) % 3, true)
			if back_open:
				box(Vector3(x - 0.64, y + 1.49, -3.16), Vector3(3.52, 3.07, 0.16), "paper", "e2ddd1")
				box(Vector3(x + 1.76, y + 2.65, -3.16), Vector3(1.28, 0.82, 0.16), "walls")
				doorframe(x + 1.76, y, -3.16, 1.28, 2.24, "785f46")
			else:
				box(Vector3(x, y + 1.49, -3.16), Vector3(4.8, 3.07, 0.17), "paper", "efdabc")
			if lobby:
				box(Vector3(x - 2.16, y + 1.5, 4.66), Vector3(0.48, 3.08, 0.245), "silicate", "e7e4d7")
				box(Vector3(x, y + 2.808, 4.66), Vector3(4.8, 0.54, 0.245), "bluebrick", "93b6aa")
				box(Vector3(x + 0.315, y + 0.012, 4.58), Vector3(3.926, 0.024, 0.92), "rubber", "765a47", false)
				if n == 3:
					box(Vector3(-1.107, 1.342, 4.66), Vector3(2.17, 2.534, 0.133), "glass", "3f514d")
					for px in [-2.18, -1.323, -0.09]:
						trim(px, 1.3, 4.756, 0.077, 2.55, 0.103, "paint", "bbb7a2")
					trim(-1.16, 1.106, 4.753, 2.2, 0.075, 0.104, "paint", IVORY)
				continue
			var front = "yellow" if n % 3 != 0 else "walls"
			var color = "eadbcc" if layer == 0 else "efdfc1"

			for seg in [[-2.4, -1.986], [-0.696, 0.023], [1.967, 2.4]]:
				var mid = x + (seg[0] + seg[1]) * 0.5
				var w = seg[1] - seg[0]
				box(Vector3(mid, y + 1.558, 4.66), Vector3(w, 3.132, 0.247), front, color)
				box(Vector3(mid, y + 0.407, 4.793), Vector3(w, 0.814, 0.025), "blue", "8dafaa", false)
			box(Vector3(x - 1.341, y + 2.701, 4.66), Vector3(1.29, 0.822, 0.247), front, color)
			box(Vector3(x + 0.995, y + 0.471, 4.66), Vector3(1.944, 0.946, 0.247), front, color)
			box(Vector3(x + 0.995, y + 2.727, 4.66), Vector3(1.944, 0.78, 0.247), front, color)
			box(Vector3(x + 0.995, y + 0.407, 4.793), Vector3(1.945, 0.814, 0.024), "blue", "8fada5", false)
			var curtain = [1, 3, 2, 0, 1, 0, 4, 1][(n + layer) % 8]
			window(x + 0.995, y + 1.642, 4.714, 1.944, 1.392, curtain, false, "b8b6a1")
			var opened = num in [101, 103, 106, 202, 204, 208]
			var locked = "key107" if num == 107 else ""
			door(x - 1.341, y, 4.66, 1.29, opened, locked, ["3c5f5c", "775642", "6a7665", "617b76"][n % 4])
			trim(x - 0.409, y + 1.676, 4.815, 0.381, 0.245, 0.041, "enamel", "233e41")
			text_sign(str(num), Vector3(x - 0.409, y + 1.678, 4.846), 0.132, "e5dbbc")
			room(x, y, num)
		for i in range(4):
			tube_light(i * 9.6 - 14.4, y + 2.808, -4.213, layer == 1 and i % 2 == 0)
	reception()
	roof(38.8, 11.15, 6.648, 1.421, "zinc", "a98068")
	chimney(-15.0, -2.0, 6.801, 2.23)
	chimney(13.0, -1.72, 6.981, 2.29)
	pipe(Vector3(7.75, 6.75, 1.25), Vector3(7.75, 10.58, 1.25), 0.046, "metal", SMOKE, 7, false)
	for k in range(6):
		trim(7.75, 10.411 - k * 0.168, 1.25, 0.95 - k * 0.102, 0.022, 0.023, "metal", "84857a")
	balcony()
	motel_sign()
	parking()
	seal()

func balcony():
	var elev = 0.08 + STORY
	for j in range(9):
		var x = -19.2 + j * ROOM
		box(Vector3(x, 1.503, 6.967), Vector3(0.28, 3.025, 0.28), "cement", "b5ad97")
		box(Vector3(x, 3.044, 6.9), Vector3(0.445, 0.327, 0.458), "slab", "a49b85", false)
		box(Vector3(x, 0.47, 6.967), Vector3(0.318, 0.846, 0.318), "blue", "718f89", false)
		box(Vector3(x, 4.775, 6.967), Vector3(0.155, 3.08, 0.155), "paint", TEAL)
		if j not in [0, 8]:
			if j > 1: bar(Vector3(x - ROOM, elev, 6.99), Vector3(x, elev, 6.99), 1.036)
			trim(x, 4.423, 6.967, 0.189, 0.19, 0.189, "rust", "af9a7c")
		if j < 8:
			tube_light(x + ROOM * 0.5, 2.947, 5.88, j % 3 != 0)
			tube_light(x + ROOM * 0.5, 5.974, 5.993, j in [2, 6, 7])
	for side in [-1.0, 1.0]:
		var xx = 17.76 * side
		stairs(xx, 7.16, 0.08, STORY, 5.71, 2.26)
		bar(Vector3(14.4 * side, elev, 6.99), Vector3((17.76 - 1.06) * side, elev, 6.99))
		bar(Vector3(19.19 * side, elev, 4.875), Vector3(19.19 * side, elev, 6.98))
		pipe(Vector3(side * 19.229, 5.969, 7.386), Vector3(side * 19.229, 0.361, 7.386), 0.073, "metal", "a3ad9f")
	for y in [3.141, 6.297]:
		box(Vector3(0, y, 7.143), Vector3(38.95, 0.268, 0.203), "blue", "7da19d", false)
		trim(0, y - 0.141, 7.178, 38.94, 0.061, 0.203, "rust", "9a7760")
	box(Vector3(0, 6.316, 6.12), Vector3(39.13, 0.133, 2.92), "roof", "abb8af", false, Vector3(0.137, 0.0, 0.0))
	for x in [-16.79, -8.7, 14.42]:
		prop("chair", Vector3(x, 3.27, 5.471), rng.randf_range(-0.45, 0.4))
	for k in 4:
		var x = 4.65 + k * 0.774
		trim(x, 3.87, 7.096, 0.716, 1.079, 0.067, "fabric", ["b4b09d", "979585", "705c55", "869293"][k], Vector3(-0.078, 0.063, 0.051 * k - 0.08))
	trim(10.22, 3.722, 7.078, 2.19, 0.77, 0.051, "rust", "b07c5a", Vector3(0.03, 0.0, -0.04))

func room(x, y, num):
	var old = frame
	part(Vector3(x, y, 0.0))
	box(Vector3(0, 0.009, 0.78), Vector3(4.605, 0.018, 7.387), "floor", "c9b596", false)
	trim(-2.295, 0.111, 0.73, 0.06, 0.174, 7.54, "plank", "73604d")
	trim(2.292, 0.111, 0.73, 0.06, 0.173, 7.54, "plank", "73604d")
	trim(-0.566, 0.112, -3.04, 3.298, 0.198, 0.078, "plank", "756956")
	if num != 203:
		if ResourceLoader.exists(ART + "models/bed.glb"):
			prop("@bed", Vector3(1.43, 0.02, -0.794), 0.0, 1.0)
		prop("night", Vector3(0.325, 0.02, -2.347), 0.04, 0.978)
		if num % 2 == 1: prop("drink", Vector3(0.305, 0.652, -2.263), -0.6, 0.7, false)
	if num in [101, 106, 203, 206, 208]:
		prop("desk", Vector3(-1.79, 0.02, 0.411), PI / 2, 0.898)
		prop("chair", Vector3(-0.99, 0.02, 0.06), -1.12)
		prop("tele", Vector3(-1.896, 0.732, 0.765), 1.65, 0.98, false)
		prop("papers", Vector3(-1.695, 0.733, -0.037), 1.87, 0.62, false)
	elif num in [102, 107, 201, 204]:
		prop("sofa", Vector3(-1.85, 0.02, 0.05), PI / 2, 0.89)
		prop("table", Vector3(0.117, 0.02, 1.049), 0.12, 0.563)
	else:
		prop("crate", Vector3(-1.71, 0.02, -1.264), 0.135, 0.89)
		prop("rack", Vector3(-1.819, 0.02, 0.05), PI / 2)
		prop("cardboard", Vector3(-1.79, 0.02, 0.892), 0.41, 0.77)
	prop("wardrobe", Vector3(1.862, 0.021, 2.617), - PI / 2)
	if num % 3 == 0: prop("plant", Vector3(0.913, 0.021, 3.931), 0.0, 1.0, false)
	if num == 107:
		container("safe", Vector3(-0.05, 0.564, 1.05), 0.0, "ledger")
		container("bag", Vector3(-1.51, 0.027, -1.978), 1.1)
	elif num in [101, 106, 202, 208]:
		container("travel", Vector3(0.45, 0.025, 3.534), rng.randf_range(-1.1, 1.1))
	elif num in [201, 103, 207]:
		container("med", Vector3(0.261, 0.636, -2.327), 0.22)
	elif num in [102, 204, 203]:
		container("office", Vector3(0.48, 0.023, -1.349), -0.384)
	else:
		container("tools", Vector3(-1.598, 0.02, 1.944), 0.71)
	if num in [108, 201, 207, 103]:
		prop("bag", Vector3(-1.456, 0.02, 1.233), 0.21, 0.82, false)
	tube_light(0, 2.785, 1.13, num in [101, 203, 208, 108, 107, 206])

	if num in [101, 203, 208, 108, 107, 206]:
		lamp(Vector3(0.23, 2.42, 1.15), 0.45, 3.4, "afbdc4", 35.0)
	frame = old

func reception():
	box(Vector3(-0.7, 0.092, 0.58), Vector3(8.08, 0.024, 6.59), "tile", "b6ab9e", false)
	box(Vector3(0.39, 0.616, 0.146), Vector3(4.12, 1.051, 0.588), "plank", "b49e80")
	box(Vector3(0.39, 1.174, 0.148), Vector3(4.242, 0.112, 0.752), "trim", "785740")
	for i in 16: trim(-1.45 + i * 0.246, 0.617, 0.457, 0.142, 0.85, 0.051, "boards", "bcab8a")
	prop("cash", Vector3(1.247, 1.233, 0.057), PI - 0.41, 0.88, false)
	prop("papers", Vector3(0.088, 1.242, 0.146), 0.13, 0.63, false)
	prop("radio2", Vector3(-1.04, 1.24, 0.118), 0.26, 0.779, false)
	box(Vector3(-0.638, 1.64, -2.974), Vector3(3.277, 1.15, 0.142), "plank", "8d7056")
	for i in 8:
		for j in 3:
			trim(-1.974 + 0.394 * i, 1.269 + 0.381 * j, -2.855, 0.282, 0.242, 0.121, "wood", "d5c2a8")
			if (i * j + i) % 3 != 0:
				trim(-1.974 + 0.394 * i, 1.258 + 0.381 * j, -2.776, 0.032, 0.135, 0.032, "metal", LEMON)
	prop("clock", Vector3(2.611, 1.956, -3.0), 0.0, 1.52, false)
	prop("chair", Vector3(0.654, 0.106, -1.045), -0.216)
	prop("extinguisher", Vector3(-4.257, 0.116, 4.158), 0.68, 1.0, false)
	prop("sofa", Vector3(-3.931, 0.113, 0.691), 1.453, 1.0)
	prop("plant", Vector3(4.15, 0.113, 3.023), 0.0, 1.06, false)
	prop("rack", Vector3(4.06, 0.112, -1.834), - PI / 2, 1.0)
	prop("power", Vector3(4.52, 1.156, 1.32), - PI / 2, 1.2, false)
	container("office", Vector3(3.484, 0.111, 0.612), 0.055, "frontdesk")
	container("med", Vector3(-1.052, 0.11, -1.98), -0.143)
	tube_light(-1.222, 2.947, 1.981)
	tube_light(2.648, 2.966, -1.256)
	text_sign("РЕГИСТРАЦИЯ", Vector3(-0.57, 2.523, -2.901), 0.222, "d3c3ae")

func motel_sign():

	for x in [-11.5, -8.05, -4.65, -1.2, 1.46]:
		trim(x, 7.721, 5.252, 0.089, 2.771, 0.098, "metal", SMOKE)
		line(Vector3(x, 8.371, 4.93), Vector3(x, 7.14, 3.16), 0.091, "rust", "867366")
	for y in [7.425, 8.061, 8.691]:
		box(Vector3(-5.05, y, 5.343), Vector3(14.1, 0.075, 0.122), "metal", "534a42", false)
	text_sign("М О Т Е Л Ь", Vector3(-3.785, 8.13, 5.614), 1.718, "b04b29", 0.0, false, true)
	for i in 2:
		var signum = -1.0 if i == 0 else 1.0
		var tail = Vector3(-11.11, 7.721, 5.695)
		line(tail, tail + Vector3(signum * 1.149, 0.647, 0.0), 0.22, "enamel", LEMON, false)
		line(tail + Vector3(signum * 1.12, 0.651, 0), tail + Vector3(signum * 2.04, 1.58, 0.0), 0.17, "enamel", LEMON, false)
		line(tail, tail + Vector3(signum * 0.211, -0.434, 0.0), 0.122, "enamel", LEMON, false)

	box(Vector3(0, 2.684, 8.139), Vector3(7.67, 0.297, 3.12), "zinc", "8c5643", false)
	box(Vector3(0, 2.646, 9.722), Vector3(7.84, 0.598, 0.196), "enamel", TEAL, false)
	text_sign("Л А С Т О Ч К А", Vector3(0, 2.677, 9.842), 0.364, "f4d9a5", 0.0, true, true)
	for x in [-3.64, 3.64]:
		pipe(Vector3(x, 0, 9.441), Vector3(x, 2.63, 9.441), 0.1, "metal", "ad957b", 11, false)
		collider(frame.translated_local(Vector3(x, 1.3, 9.44)), Vector3(0.2, 2.63, 0.2), "metal")
	tube_light(0, 2.48, 8.46)
	prop("bench", Vector3(-7.161, 0.087, 6.142), 0.0, 1.48)
	prop("can", Vector3(-5.495, 0.081, 5.92), -0.25, 0.86)
	prop("bag", Vector3(-5.277, 0.083, 6.358), 0.482, 0.722, false)
	prop("extinguisher", Vector3(9.651, 0.111, 5.531), 0.221, 0.96, false)
	prop("plant", Vector3(3.222, 0.101, 5.331), 0.1, 1.068, false)

func parking():
	for i in range(-5, 6):
		if abs(i) <= 1: continue
		panel(Vector3(i * 2.819, 0.017, 15.522), Vector2(0.106, 5.144), "trim", "968e6e", Vector3(- PI / 2, 0, 0))
		trim(i * 2.824 + 0.447, 0.071, 12.8, 1.738, 0.137, 0.187, "slab", "b7b2a3")
	for side in [-1.0, 1.0]:
		var x = side * 18.94
		street_lamp(x, 22.5, 0.0, - side * 1.41)
		for i in 3:
			prop("roadblock", Vector3(x + i * side * 1.739, 0.0, 22.34), rng.randf_range(-0.05, 0.05), 0.879)
		prop("tire", Vector3(x - 0.31, 0.0, 23.28), 1.61, 1.0, false)
	prop("bagged", Vector3(9.936, 0.0, 15.864), 0.065, 1.0)
	prop("bagged", Vector3(-25.06, 0.0, 3.18), 0.96, 0.963)
	prop("barrel", Vector3(-12.358, 0.0, 7.68), 0.19)
	prop("fuel", Vector3(-11.849, 0.012, 7.844), -0.461)
	prop("crate", Vector3(5.882, 0.0, 7.899), PI * 0.47)
	prop("crate", Vector3(6.466, 0.0, 8.743), 0.12)
	container("tools", Vector3(6.441, 0.481, 8.702), -0.11)
	prop("cardboard", Vector3(6.19, 0.01, 9.729), -0.23, 0.911, false)
	prop("bag", Vector3(-21.016, 0.01, 5.28), 1.0, 0.877, false)
	prop("stump", Vector3(-19.249, 0.0, 27.475), 2.5, 0.893)
	prop("pile", Vector3(-17.565, 0.01, 26.722), -0.752, 0.834, false)
	prop("can", Vector3(-8.096, 0.0, 22.703), 0.21, 0.82)
	prop("bag", Vector3(-8.583, 0.01, 22.195), 0.68, 1.0, false)
	if ResourceLoader.exists(ART + "models/sedan.glb"):
		prop("@sedan", Vector3(-9.56, 0.0, 15.604), -0.187)
		prop("@van", Vector3(16.443, 0.012, 27.965), 2.111)
		prop("@truck", Vector3(-26.15, 0.02, -3.711), 1.663)
	yard_fence(Vector3(-41, 0, -18), Vector3(-3, 0, -18), 1.88, true)
	yard_fence(Vector3(2, 0, -18), Vector3(41, 0, -18), 1.88, true)
	yard_fence(Vector3(-41, 0, -17.97), Vector3(-41, 0, 17.32), 1.88, true)
	yard_fence(Vector3(41, 0, -17.97), Vector3(41, 0, 21.412), 1.88, true)
	bar(Vector3(-14.618, 0, 25.2), Vector3(-2.271, 0, 25.2), 0.518, "6a6850", 0.398)
	pole(-25.0, 29.2)
	pole(11.8, 35.61)
	pole(42.2, 32.32)
	wires(Vector3(-25.0, 8.44, 29.2), Vector3(11.8, 8.44, 35.61))
	wires(Vector3(11.8, 8.44, 35.61), Vector3(42.2, 8.44, 32.32))

	for xx in [-4.21, -2.91]:
		pipe(Vector3(xx, 0, 31.12), Vector3(xx, 6.12, 31.12), 0.115, "metal", "62584c", 10, false)
		collider(frame.translated_local(Vector3(xx, 3.0, 31.12)), Vector3(0.22, 6.0, 0.22), "metal")
	box(Vector3(-3.56, 5.456, 31.12), Vector3(3.636, 2.15, 0.22), "enamel", "265053", false)
	text_sign("МОТЕЛЬ", Vector3(-3.556, 5.921, 31.261), 0.574, "eece90", 0.0, true, true)
	text_sign("24 ч    •    50 м", Vector3(-3.556, 5.066, 31.268), 0.359, "e9e0be", 0.0, false, true)
	trim(-3.557, 5.464, 31.27, 2.963, 0.023, 0.051, "trim", IVORY)
