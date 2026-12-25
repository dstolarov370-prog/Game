extends SceneTree
## Use only in-memory profiles. Simulate actual CharacterBody movement, weapon
## events, weather, retrieval and raid completion against the exported assets.
var app
const DT = 1.0/60.0

func _initialize():
	call_deferred("run")

func run():
	app = load("res://scenes/main.tscn").instantiate()
	app.fixture = true
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	assert(app.page == "home" and app.p.ready_weapon() and app.p.path == "")
	for i in app.RAID.STARTS.size():
		await run_route(i)
	app.queue_free()
	await create_timer(.5).timeout
	print("Raid tests OK")
	quit()

func run_route(index):
	var weather = ["clear","mist","dusk"][index%3]
	app.begin(index, weather)
	var r = app.r
	r.raid_seed = 9810 + index
	r.rng.seed = r.raid_seed
	while not r.load_step(): pass
	assert(r.guards.size() >= 30)
	assert(r.level.loot.size() > 100)
	app.ready_to_move()
	await physics_frame
	assert(app.page == "game" and app.p.in_raid)
	for i in 30: r.tick(DT)
	var start_pos = r.player.position
	assert(r.player.is_on_floor())
	for i in 90: r.tick(DT, {"move":Vector2.UP})
	assert(r.footfalls > 0 and start_pos.distance_to(r.player.position) > 2)
	var rounds = r.arms.gun.rounds
	r.tick(DT,{"pull":true})
	assert(r.arms.gun.rounds == rounds - 1 and r.report.shots == 1)
	r.tick(DT,{"reload":true})
	for i in 210: r.tick(DT)
	assert(r.arms.gun.rounds == rounds)
	r.tick(DT,{"switch":"pistol"})
	for i in 35: r.tick(DT)
	assert(r.arms.last_key == "pm")
	app.go("pause")
	assert(app.audio.paused and not app.playing())
	app.back()
	assert(not app.audio.paused and app.playing())
	var lake = Vector3(-199, r.land.SEA, -98)
	assert(r.land.water_hit(lake + Vector3.UP,lake + Vector3.DOWN) != null)
	assert(r.land.water_hit(start_pos + Vector3.UP,start_pos + Vector3.DOWN) == null)
	r.player.global_position = lake + Vector3.UP*.35
	r.player.velocity = Vector3.ZERO
	for i in 180: r.tick(DT,{"crouch":true,"move":Vector2.UP})
	assert(r.player.deep and not r.player.crouched)
	assert(r.player.eye.global_position.y > r.land.SEA)
	assert(not r.arms.fire())
	r.player.global_position = r.spawn
	r.player.velocity = Vector3.ZERO
	for i in 30: r.tick(DT)
	assert(not r.player.in_water)
	var played = app.audio.played
	for unit in r.guards:
		unit.grace = 300
	var exit_id = r.exits()[0]
	var end = r.EXITS[exit_id].pos
	r.player.global_position = r.land.point(end.x,end.y,.04)
	for i in 155: r.tick(DT)
	assert(r.exit_hold > 2 and not r.is_over)
	r.player.global_position = r.spawn
	r.tick(DT)
	assert(r.exit_hold == 0)
	r.player.global_position = r.land.point(end.x,end.y,.04)
	for i in 490: r.tick(DT)
	assert(app.page == "result" and app.p.last_result.success and not app.p.in_raid)
	assert(app.p.stats.exits == index+1)
	assert(played > 9)
	print("Route ",index, " / ", weather, " / ",r.guards.size()," guards / ",r.level.loot.size()," containers / ",app.p.last_result.reason)
	app.go("home")
	await process_frame
