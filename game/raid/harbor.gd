extends "res://raid/structures.gd"
## Rescue launch and island transmitter. Gameplay is driven by raid time,
## including in headless tests. Only the lightweight render rig rocks.
const TRANSMITTER = Vector2(-155.5, -138.5)
const CHANNEL = Vector2(-220, -220)
const MOORING = Vector2(-211.92, -65.95)
const CROSSING = 34.0
const NOTICE = 95.0
const LADDER = Vector3(-205.64,1.4,-59.54)
const ON_DECK = Vector3(-206.38,2.53,-59.54)
const CLIMB = {"type":"climb","name":"Причал · восточный борт","pos":LADDER}
var climb_start = Vector3.ZERO
const BULWARK = "d2ccad"
const HULL = "3c6968"
const RAIL = "98988c"
const WOOD = "907353"
const GLASS = "244554"

var station
var launch
var pilot_light
var signal_lamp
var led
var hull_body = AnimatableBody3D.new()
var engine
var wash_time = 0.0
var is_moving = false
var moored = false

func setup(raid):
	init_level(raid.land,raid.settings,not raid.draw_enabled)
	island()
	raid.index_object(station)
	build_ladder()
	deck_cargo()
	boat()
	configure(raid.settings)
	tick(raid,0.0)

func island():
	var ground = land.point(TRANSMITTER.x,TRANSMITTER.y)
	start("Маяк",ground)
	var tower = Vector3(-.53,0,-.24)
	for x in [-.38,.38]:
		for z in [-.24,.24]:
			box(Vector3(x,.26,z),Vector3(.09,1.47,.09),"wood",WOOD,false)
	box(Vector3(0,.98,0),Vector3(1.08,.085,.63),"plank",WOOD,false)
	box(Vector3(0,.64,0),Vector3(.81,.62,.48),"boards","918470",false)
	box(Vector3(0,1.22,0),Vector3(.78,.405,.48),"paint","525946",false)
	trim(0,1.22,.246,.729,.35,.016,"metal","272f30")
	trim(-.133,1.294,.26,.314,.09,.018,"bulb","f9c665")
	for i in 13: trim(-.268+.023*i,1.289,.272,.004,.044 if i%3==0 else .019,.006,"metal","343328")
	for i in 7: trim(.181,1.134+.032*i,.256,.217,.013,.018,"rubber","161c1b")
	for x in [-.26,-.138,-.025]:
		pipe(Vector3(x,1.138,.241),Vector3(x,1.138,.298),.042,"rubber","292626",12)
		trim(x,1.157,.3,.006,.019,.006,"paint",BULWARK)
	if not logical_only:
		text_sign("КАНАЛ 03",Vector3(.0,1.52,.127),.089,"f2d49f")
		box(Vector3(0,1.52,.106),Vector3(.77,.16,.034),"paint","2c3937",false)
		for s in [-1,1]:
			pipe(Vector3(.31*s,1.42,.106),Vector3(.31*s,1.53,.106),.016,"rust")
		pipe(tower-Vector3.UP*.36,tower+Vector3.UP*5.95,.042,"metal",RAIL,8,false)
		for h in [2.2,3.84,5.38]:
			pipe(tower+Vector3.UP*h,tower+Vector3.UP*(h+.37),.049,"paint","ad4022",8,false)
		for i in 3:
			var offset = Vector3.BACK.rotated(Vector3.UP,i*TAU/3)*2.21
			var base = land.point(ground.x+offset.x,ground.z+offset.z)-ground
			pipe(base,tower+Vector3.UP*4.05,.006,"metal","353935",5)
			pipe(base-Vector3.UP*.21,base+Vector3.UP*.19,.027,"rust","645140",6)
		for i in 3:
			var pos = tower+Vector3.UP*(5.92+.29*i)
			pipe(pos-Vector3.RIGHT*(1.02-.19*i),pos+Vector3.RIGHT*(1.02-.19*i),.021,"metal",RAIL,6,false)
		pipe(tower+Vector3.UP*5.65,tower+Vector3.UP*6.81,.023,"metal",RAIL,8,false)
		led = MeshInstance3D.new()
		led.mesh = SphereMesh.new()
		led.mesh.radius = .114
		led.mesh.height = .255
		led.material_override = StandardMaterial3D.new()
		led.material_override.emission_enabled = true
		led.material_override.emission = Color("ff582a")
		led.position = tower + Vector3.UP*6.76
		anchor.add_child(led)
		signal_lamp = lamp(tower+Vector3.UP*6.74,2.5,2.8,"ff572b",158.)
	var body = StaticBody3D.new()
	body.set_meta("surface","metal")
	var hit = CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(1.02,1.63,.62)
	hit.position = Vector3(0,.745,0)
	body.add_child(hit)
	anchor.add_child(body)
	station = {"body":body,"pos":ground+Vector3.UP*1.22,"type":"signal","name":"Островная радиостанция · 03"}
	seal()

func plate(a,b,c,d,n,key,color):
	var g = group(key,false)
	var uv = Vector2(a.x+a.z,a.y)
	var tint = tint_color(color)
	var size0 = Vector2(a.distance_to(b),a.distance_to(d))
	if (c-a).cross(b-a).dot(n) >= 0:
		g.quad(a,b,c,d,uv,size0,tint)
	else:
		g.quad(a,d,c,b,uv,Vector2(size0.y,size0.x),tint)

func section(spec, side, t):
	var w = spec.y * side
	return [
		Vector3(w*.59,-.34,spec.x*.94),
		Vector3(w*.94,.096,spec.x*.993),
		Vector3(w,spec.z-.21,spec.x),
		Vector3(w,spec.z-.112,spec.x),
		Vector3(w,spec.z-.062,spec.x),
		Vector3(w,spec.z,spec.x),
		Vector3(0,spec.z,spec.x)
	][t]

func hull():
	# V-section workboat with a tapered bow, rub rail and painted waterline.
	var ribs = [Vector3(-2.86,.86,.69),Vector3(-2.29,1.02,.71),Vector3(-.46,1.07,.76),Vector3(1.35,1.04,.81),Vector3(2.08,.88,.88),Vector3(2.72,.53,.97),Vector3(3.23,.049,1.054)]
	for s in [-1,1]:
		for j in range(1,ribs.size()):
			var a = ribs[j-1]
			var b = ribs[j]
			for k in 6:
				plate(section(a,s,k),section(b,s,k),section(b,s,k+1),section(a,s,k+1),Vector3.RIGHT*s if k<5 else Vector3.UP,["metal","paint","paint","rubber","metal","plank"][k],["2c3638",HULL,BULWARK,"252522",RAIL,WOOD][k])
			var start0 = section(a,s,5)
			var end0 = section(b,s,5)
			pipe(start0,end0,.046,"metal",RAIL,7,false)
			for k in 2:
				var rise = Vector3.UP*(.156+k*.194)
				pipe(start0+rise,end0+rise,.016,"metal",RAIL,6)
			pipe(start0,start0+Vector3.UP*.35,.022,"metal",RAIL,7)
		for z in [-2.16,-1.21,1.46]:
			var upper = Vector3(s*1.055,1.06,z)
			var lower = Vector3(s*1.138,.629,z+.083)
			pipe(upper,lower,.012,"fabric","877754",5)
			pipe(lower,lower-Vector3.UP*.43,.098,"rubber","202529",10)
			pipe(lower-Vector3.UP*.043,lower-Vector3.UP*.123,.101,"paint",BULWARK,10)
		text_sign("КЛ  98",Vector3(s*1.078,.34,.23),.19,"c8c7a4",s*PI*.5)
	for i in [0,ribs.size()-1]:
		var rib = ribs[i]
		for j in 5:
			plate(section(rib,-1,j),section(rib,1,j),section(rib,1,j+1),section(rib,-1,j+1),Vector3.FORWARD if i==0 else Vector3.BACK,"paint",HULL)
	# Stern bench, bollards and outboard.
	for z in [-2.51,-1.62]:
		box(Vector3(0,.892,z),Vector3(1.45,.236,.31),"wood","81623e",false)
	for s in [-1,1]:
		for z in [-2.64,2.27]:
			var p = Vector3(s*.54,1.034,z)
			pipe(p-Vector3.UP*.37,p,.047,"metal",RAIL)
			pipe(p-Vector3.BACK*.108,p+Vector3.BACK*.108,.027,"metal",RAIL)
	box(Vector3(0,.175,-3.046),Vector3(.24,1.025,.336),"metal","373b37",false)
	box(Vector3(0,.659,-3.13),Vector3(.57,.498,.627),"paint","464b48",false)
	box(Vector3(0,.819,-3.13),Vector3(.591,.096,.644),"paint","c54621",false)
	text_sign("48",Vector3(0,.657,-3.45),.146,BULWARK,PI)

func cabin():
	box(Vector3(0,.98,.26),Vector3(1.649,.543,2.63),"paint",BULWARK,false)
	box(Vector3(0,1.63,.245),Vector3(1.556,.893,2.376),"glass",GLASS,false)
	box(Vector3(0,2.09,.23),Vector3(1.81,.131,2.754),"paint",BULWARK,false)
	box(Vector3(0,2.158,.23),Vector3(1.831,.045,2.787),"paint",HULL,false)
	for s in [-1,1]:
		for z in [-.939,.195,1.424]:
			box(Vector3(.782*s,1.62,z),Vector3(.076,.86,.071),"paint",BULWARK,false)
		for y in [1.26,1.971]:
			box(Vector3(.782*s,y,.244),Vector3(.078,.079,2.45),"paint",BULWARK,false)
		trim(.794*s,1.493,-.385,.038,.66,.053,"metal",RAIL)
		box(Vector3(.838*s,1.047,.25),Vector3(.034,.091,2.645),"paint","bb5628",false)
		pipe(Vector3(.717*s,2.176,1.23),Vector3(.717*s,2.306,1.23),.083,"bulb","fa4429" if s>0 else "32c996",8,false)
		# Segmented lifebuoy and its perimeter line.
		for i in 24:
			var t = TAU*i/24
			var end = t+TAU/24
			var centre = Vector3(.874*s,1.218,-.5)
			var a = Vector3(0,cos(t),sin(t))
			var b = Vector3(0,cos(end),sin(end))
			pipe(centre+a*.305,centre+b*.305,.071,"paint",BULWARK if i%6<2 else "d45419",8)
			pipe(centre+a*.413,centre+b*.413,.011,"fabric","b8a980",5)
			if i%6==0: pipe(centre+a*.312,centre+a*.413,.018,"fabric",BULWARK)
	for z in [1.446,-.967]:
		box(Vector3(0,1.636,z),Vector3(.069,.873,.061),"paint",BULWARK,false)
		trim(0,1.972,z,1.61,.105,.084,"paint",BULWARK)
		trim(0,1.274,z,1.61,.093,.084,"paint",BULWARK)
	text_sign("ВЫМПЕЛ",Vector3(0,.991,1.587),.147,"1d3938")
	for s in [-1,1]:
		pipe(Vector3(.54*s,1.311,1.477),Vector3(.32*s,1.803,1.48),.009,"rubber","151818",6)
		pipe(Vector3(.49*s,1.591,1.482),Vector3(.207*s,1.866,1.483),.018,"rubber","171717",6)
	pipe(Vector3(.4,2.07,-.774),Vector3(.44,3.47,-.856),.012,"metal",RAIL)
	pipe(Vector3(0,2.158,.4),Vector3(0,2.274,.4),.146,"rubber","37342c")
	pipe(Vector3(0,2.274,.4),Vector3(0,2.46,.4),.121,"bulb","ffa41e",12,false)
	pilot_light = lamp(Vector3(0,2.54,.4),2.65,4.7,"ff9c25",125.)

func boat():
	hull_body.sync_to_physics = false
	hull_body.set_meta("surface","metal")
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.98,1.19,5.41)
	shape.position.y = .316
	hull_body.add_child(shape)
	var roof = CollisionShape3D.new()
	roof.shape = BoxShape3D.new()
	roof.shape.size = Vector3(1.63,1.39,2.654)
	roof.position = Vector3(0,1.434,.24)
	hull_body.add_child(roof)
	add_child(hull_body)
	if logical_only: return
	start("Вымпел",Vector3.ZERO)
	launch = anchor
	hull()
	cabin()
	seal()

func tick(raid, dt):
	var left = raid.boat_time - raid.elapsed
	var f = smoothstep(0.,1.,1.0-left/CROSSING)
	var p = CHANNEL.lerp(MOORING, f)
	var speed = 4.0*f*(1.0-f)
	var t = raid.elapsed
	hull_body.position = Vector3(p.x,land.SEA,p.y)
	hull_body.rotation.y = .083*speed
	if logical_only: return
	launch.position = hull_body.position + Vector3.UP*(.036*sin(t*1.81)+.045*speed)
	launch.rotation = Vector3(.017*cos(t*1.81)-.035*speed,hull_body.rotation.y,.024*sin(t*1.34))
	var blink = smoothstep(.56,.96,sin(t*4.15))
	led.material_override.emission = Color("98ffc9") if raid.called else Color("ff6328")
	led.material_override.emission_energy_multiplier = 1.3 + 8.*blink
	signal_lamp.light_energy = 3.1 * blink
	pilot_light.light_energy = (.7+4.4*blink) if left<CROSSING else .0
	if left < CROSSING and not is_moving:
		is_moving = true
		if raid.audio:
			engine = AudioStreamPlayer3D.new()
			launch.add_child(engine)
			engine.stream = raid.audio.clip("motor",true)
			engine.bus = raid.audio.BUSES.sounds
			engine.unit_size = 9.0
			engine.max_distance = 140
			engine.position = Vector3(0,.52,-2.8)
			engine.play()
			raid.audio.motor = engine
	if is_moving:
		if engine and engine.playing:
			engine.pitch_scale = .67+.53*speed
			engine.volume_db = -10.+6.*speed
		land.water.set_shader_parameter("vessel",Vector4(p.x,p.y,speed,1.))
		wash_time -= dt
		if wash_time<=0:
			wash_time = .42 if speed>.1 else 1.13
			land.splash(launch.position+Vector3.FORWARD*3.22,.21+.46*speed)
		if not moored and left<=0:
			moored = true
			raid.sound_at("horn", launch.position+Vector3.UP*1.46, 1.45, 133.0)

func build_ladder():
	if logical_only: return
	start("Трап",LADDER)
	for s in [-1,1]:
		var z = s*.35
		pipe(Vector3(0,-.83,z),Vector3(0,1.86,z),.034,"paint","d3912e",9,false)
		pipe(Vector3(0,1.86,z),Vector3(-.27,1.86,z),.034,"paint","d3912e",9,false)
		pipe(Vector3(-.27,1.86,z),Vector3(-.27,1.03,z),.034,"paint","d3912e",9,false)
		for i in 3:
			var h = 1.21 + .21*i
			pipe(Vector3(0,h,z),Vector3(0,h+.1,z),.035,"rubber","292519")
	for i in 7:
		var h = .986 - .26*i
		pipe(Vector3(0,h,-.36),Vector3(0,h,.36),.025,"metal",RAIL)
	trim(-.095,.93,0,.045,.216,.878,"paint","dd9a31")
	text_sign("03",Vector3(-.06,.933,0),.132,"212329",PI*.5)
	lamp(Vector3(-.11,1.68,-.37),.61,2.9,"ffc15f")
	seal()

func at_ladder(player):
	var p = player.position
	return (p.y < LADDER.y+.52 and p.x > LADDER.x-.29 and
			Vector2(p.x-LADDER.x,p.z-LADDER.z).length() <= 2.02)

func climb(player, t):
	# Go to the foot of the ladder, rise clear of the planks, then step in.
	var p = climb_start.lerp(LADDER+Vector3(.41,-1.11,0),smoothstep(.0,.21,t))
	p.y = lerpf(p.y,ON_DECK.y+.13,smoothstep(.19,.82,t))
	p = p.lerp(ON_DECK,smoothstep(.79,1.,t))
	player.position = p
	player.velocity = Vector3.ZERO
	player.pace = 0.
	player.running = false
	player.moving = false
	player.aiming = .0
	player.feet_submerged = maxf(.0,land.SEA-p.y)
	player.in_water = player.feet_submerged>.084
	player.deep = player.feet_submerged>1.1

func deck_cargo():
	# Cover on the port side. The passage next to the ladder stays clear.
	start("Груз",Vector3(-207.48,2.489,-58.38))
	for i in 2:
		part(Vector3(.045*i,.671*i,.03*i),-.06 if i else 0.)
		var wood = "967451" if i else "7b684e"
		box(Vector3(0,.336,0),Vector3(1.242,.643,.853),"boards",wood)
		if logical_only: continue
		for s in [-1,1]:
			for y in [.07,.605]:
				trim(0,y,s*.439,1.279,.099,.036,"wood","b79871")
				trim(s*.636,y,0,.037,.099,.869,"wood","a08560")
			for z in [-.355,.355]:
				trim(s*.633,.336,z,.038,.459,.098,"wood","a08560")
			trim(s*.495,.333,0,.041,.666,.931,"metal","605c51")
			trim(0,.339,s*.441,.952,.09,.039,"wood","ad8d65",Vector3(0,0,s*.413))
			trim(s*.654,.357,0,.015,.099,.283,"metal","4a4c46")
			trim(s*.682,.363,0,.046,.029,.209,"metal","3e413d")
		trim(.662,.227,-.1,.013,.128,.216,"paint","d6c6a2")
		trim(.666,.237,-.05,.014,.084,.073,"paint","a33e22")
		for j in 4: trim(.666,.215+.019*j,-.131,.014,.007,.069,"paint","524b43")
	seal()
