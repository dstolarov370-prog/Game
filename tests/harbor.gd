extends SceneTree
## End-to-end lake run using the same locomotion, interaction and damage rules
## as a player. No position overrides, invulnerability or timer shortcuts.
const DT = 1.0/60.0
var app
var r
var swam = false

func _initialize():
	call_deferred("run")

func face(target: Vector3):
	var d = target - r.player.eye.global_position
	r.player.rotation.y = atan2(-d.x,-d.z)
	r.player.pitch = asin(d.normalized().y)
	r.player.head.rotation.x = r.player.pitch

func travel(to: Vector2, radius = 1.6):
	var player = r.player
	for step in 6100:
		if r.is_over: return false
		var diff = to - Vector2(player.position.x,player.position.z)
		if diff.length() < radius:
			print("Reached ",to," at ",player.position," t=",snappedf(r.elapsed,.1)," HP=",r.vitals.health)
			return true
		player.rotation.y = atan2(-diff.x,-diff.y)
		player.pitch = -.01
		r.tick(DT,{"move":Vector2.UP, "sprint":diff.length()>4.})
		swam = swam or player.deep
		if step%120 == 0: await physics_frame
	print("Stuck at ",player.position," approaching ",to)
	return false

func run():
	app = load("res://scenes/main.tscn").instantiate()
	app.fixture = true
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.begin(app.RAID.LAKE_START,"dusk")
	r = app.r
	r.raid_seed = 9803
	r.rng.seed = r.raid_seed
	r.report.seed = r.raid_seed
	while not r.load_step(): pass
	app.ready_to_move()
	await physics_frame
	var passed = await lake()
	if not passed:
		push_error("Lake route failed at t=%s in %s / %s" % [r.elapsed, r.player.position, r.report])
		if not r.is_over: app.abandon()
	app.queue_free()
	await create_timer(.55).timeout
	quit(0 if passed else 1)

func lake():
	for i in 25: r.tick(DT)
	if r.boat_time != 600.0: return false
	if not await travel(r.HARBOR.TRANSMITTER): return false
	for i in 15: r.tick(DT)
	face(r.harbor.station.pos)
	if not swam or r.trace_focus().get("type","") != "signal": return false
	r.tick(DT,{"interact":true})
	if r.job != "signal": return false
	for i in 45: r.tick(DT)
	r.tick(DT,{"cancel":true})
	if r.called or r.job != "" or r.boat_time != 600.: return false
	r.tick(DT,{"interact":true})
	for i in 207: r.tick(DT)
	if not r.called or absf(r.until_exit("boat")-r.HARBOR.NOTICE) > .1: return false
	var arrival = r.boat_time
	r.tick(DT,{"interact":true})
	if r.job != "" or r.boat_time != arrival: return false
	print("Call received. Arrival scheduled for t=",snappedf(arrival,.1))
	swam = false
	if not await travel(Vector2(-152,-134),.65): return false
	var ladder = r.HARBOR.LADDER
	if not await travel(Vector2(ladder.x,ladder.z)): return false
	if not swam or r.trace_focus().get("type","") != "climb": return false
	r.tick(DT,{"interact":true})
	if r.job != "climb": return false
	for i in 145: r.tick(DT,{"sprint":true})
	if r.job != "" or r.player.in_water or not r.player.is_on_floor(): return false
	print("On deck at ",r.player.position," waiting ",snappedf(r.until_exit("boat"),.1)," s")
	if not await travel(Vector2(-207.12,-59.32),.22): return false
	for i in 6500:
		if r.is_over: break
		if r.elapsed < arrival and r.exit_hold > 0.: return false
		r.tick(DT,{"crouch":true})
		if i%120 == 0 and not r.is_over: await physics_frame
	var result = app.p.last_result
	if not r.is_over or not r.has_signaled or not result.get("success",false): return false
	if result.point != "boat" or result.get("rescue_bonus",0) != 3200 or result.bonus != 5000: return false
	if result.time < floori(arrival + r.EXIT_SECONDS) or app.p.in_raid: return false
	print("Lake route OK / ",result.meters," m in ",result.time," s / ",result.bonus," ₽ / ",r.vitals.health," HP")
	return true
