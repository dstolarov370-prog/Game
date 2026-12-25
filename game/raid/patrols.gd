class_name KPatrols
extends RefCounted


const LINES = [
	["motel", "guard", 180, [[8.4, 10.68], [-12.2, 10.07], [-15.0, 19.61], [9.2, 19.82]]],
	["motel", "guard", 80, [[-1.136, -1.04]]],
	["motel", "guard", -20, [[-21.45, -8.4], [-15.24, -8.57], [13.37, -8.12], [22.61, -6.564]]],
	["motel", "merc", 160, [[33.5, 15.61], [24.27, 15.41], [24.05, 29.38], [38.6, 28.2]]],
	["fuel", "guard", -80, [[7.611, -6.72], [6.9, 12.11], [-14.06, 12.92], [-18.0, 2.43]]],
	["fuel", "guard", -10, [[-23.0, -15.1], [-27.4, -4.7], [-24.2, 7.3]]],
	["linden", "guard", -161, [[-16.81, -7.8], [-16.1, 7.98], [12.89, 5.8], [13.64, -6.32]]],
	["linden", "guard", 12, [[31.8, -6.8], [40.65, 3.92], [52.41, -1.1]]],
	["linden", "merc", 30, [[-48.63, 6.92], [-50.58, -6.24], [-31.06, 3.17]]],
	["mill", "guard", 110, [[-9.6, 8.65], [1.93, 14.78], [15.38, 20.66], [28.028, 22.581]]],
	["mill", "guard", 170, [[18.0, -4.0]]],
	["mill", "merc", -43, [[-39.0, -6.25], [-31.42, 5.01], [-34.0, 14.521]]],
	["pier", "guard", 112, [[3.126, -5.13], [-6.485, -5.58], [-15.8, -2.11]]],
	["radio", "merc", 177, [[0.66, 9.71], [0.01, -7.1], [8.4, -12.44], [20.23, -1.02]]],
	["radio", "merc", -80, [[-17.42, -7.89], [-7.92, -17.0], [10.11, -19.17]]],
	["radio", "guard", -157, [[11.07, 8.62]]],
	["works", "guard", 177, [[-23.17, 7.18], [-23.34, -15.2], [-21.46, -22.04]]],
	["works", "merc", 168, [[1.2, 29.7], [1.57, 5.372], [-2.6, -21.84], [-0.6, -3.8]]],
	["works", "guard", 7, [[22.46, 13.9], [21.09, -5.92], [22.93, 24.391]]],
	["works", "merc", -87, [[-42.27, 15.31], [-47.69, -7.83], [-53.38, 4.14]]],
	["works", "guard", 91, [[46.72, 23.28], [39.11, 26.25], [40.422, 5.2]]],
	["cargo", "guard", 120, [[-16.0, 2.37], [-13.41, 14.8], [-20.91, 21.46]]],
	["cargo", "merc", 150, [[20.94, 1.3], [19.625, -15.13], [21.21, 18.8]]],
	["cargo", "guard", -60, [[2.63, 22.88], [20.174, 28.738], [34.4, 22.281]]],
	["granary", "guard", -92, [[-20.141, 6.72], [-30.35, 7.84], [-38.0, -2.86]]],
	["granary", "merc", 50, [[3.704, 21.44], [18.16, 17.68], [14.45, -8.59]]],
	["granary", "guard", -149, [[29.83, 4.01]]],
	["farm", "guard", 55, [[0.7, 5.12], [-7.0, -5.41], [-12.93, 3.517], [10.46, 4.012]]],
	["farm", "guard", -71, [[-39.24, -4.43], [-25.04, -4.51], [-14.88, -4.743]]],
	["farm", "guard", 25, [[23.78, -6.59], [31.4, 5.94], [42.341, 2.347]]],
	["checkpoint", "merc", 0, [[2.618, -9.882], [1.012, 2.673], [-7.317, 11.272]]],
	["checkpoint", "guard", -70, [[-11.29, -12.327], [-18.217, -3.52], [-25.5, -1.442]]],
	["pump", "guard", 70, [[-5.23, 13.34], [-7.24, -3.16], [-5.74, -16.28]]],
	["depot", "guard", -51, [[-7.09, 5.762], [-15.167, 3.14], [-23.36, -2.39]]],
	["depot", "merc", 180, [[10.749, -14.21], [11.73, -1.26], [11.794, 7.74]]],
	["tower", "guard", 120, [[1.77, 3.89], [6.54, 7.88], [10.54, 2.912]]],
	["hunting", "merc", -77, [[5.72, 6.88], [9.81, -3.74], [8.199, -12.54]]],
	["relay", "guard", 130, [[3.43, 2.96], [0.1, 5.52], [-6.87, 3.45]]],
	["vet", "guard", -122, [[4.42, -6.492], [1.34, -0.19], [-4.138, 8.13]]],
	["shed", "guard", 45, [[2.75, 2.741], [5.94, -4.18], [9.24, 4.717]]],
	["boat", "guard", 100, [[-22.5, 8.74], [-14.2, 13.7], [-6.3, 18.8], [-14.7, 19.0]]]
]

func create(raid):
	var nav = raid.nav
	var player = raid.player
	var seed0 = raid.raid_seed
	var result = []
	for i in LINES.size():
		var spec = LINES[i]
		var origin = raid.level.sites[spec[0]].global_position
		var pts = PackedVector3Array()
		var clear = true
		for local in spec[3]:
			var point = nav.viable(origin.x + local[0], origin.z + local[1])
			if player.global_position.distance_to(point) < 94.0: clear = false
			pts.append(point)
		if not clear: continue

		if spec[0] == "motel" and raid.profile.stats.trips == 0 and i >= 2: continue
		var guard = load("res://raid/guard.gd").new()
		raid.add_child(guard)
		guard.setup(player, nav, spec[1], pts, deg_to_rad(spec[2]), i + 1, seed0, 11.0)
		guard.district = spec[0]
		guard.max_range_scale = {"clear": 1.0, "mist": 0.67, "dusk": 0.81} [raid.weather]
		guard.fired.connect(raid.enemy_shot)
		guard.died.connect(raid.enemy_down)
		guard.audio_callback = Callable(raid, "guard_step")
		result.append(guard)
	return result
