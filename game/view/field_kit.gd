extends RefCounted
## Rigid accessories are batched by moving body part, shared between soldiers.
## Positions use the actor's unposed local coordinates in metres.
const CANVAS = "625e45"
const TRIM = "39382e"
const THREAD = "a1936c"
const BLACK = "242721"
const STEEL = "535852"
const CU = "867558"
const INK = "151917"
const AMBER = "dbb572"
var st
var meshes = {}
var veteran = false
var strap = CANVAS

func point(p, n, c):
	st.set_normal(n)
	st.set_color(c)
	st.add_vertex(p)

func quad(a,b,c,d,col):
	var n = (c-a).cross(b-a).normalized()
	for p in [a,b,c,a,c,d]: point(p,n,col)

func box(p, size, code, rotation = Vector3.ZERO, metallic = false):
	var color = Color(code).srgb_to_linear()
	color.a = .76 if metallic else .03
	var b = Basis.from_euler(rotation).scaled_local(size*.5)
	for i in 3:
		var x = b[(i+1)%3]
		var y = b[(i+2)%3]
		var z = b[i]
		quad(p+z-x-y,p+z-x+y,p+z+x+y,p+z+x-y,color)
		quad(p-z-x-y,p-z+x-y,p-z+x+y,p-z-x+y,color)

func pipe(a,b,r,code,sides = 6,metallic = false):
	var axis = (b-a).normalized()
	var side = Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT
	var u = axis.cross(side).normalized()
	var v = axis.cross(u)
	var col = Color(code).srgb_to_linear()
	col.a = .76 if metallic else .03
	for i in sides:
		var t = TAU*i/sides
		var n = u*cos(t)+v*sin(t)
		var m = u*cos(t+TAU/sides)+v*sin(t+TAU/sides)
		quad(a+n*r,b+n*r,b+m*r,a+m*r,col)
		point(a,-axis,col)
		point(a+n*r,-axis,col)
		point(a+m*r,-axis,col)
		point(b,axis,col)
		point(b+m*r,axis,col)
		point(b+n*r,axis,col)

func cable(path, r=.003, color=INK):
	for i in range(1,path.size()): pipe(path[i-1],path[i],r,color)

func seam(a,b,count,thread=THREAD):
	for i in count:
		pipe(a.lerp(b,float(i)/count),a.lerp(b,(i+.63)/count),.00092,thread,4)

func batch(part):
	st.index()
	var mesh = st.commit()
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/stores.gdshader")
	mesh.surface_set_material(0,mat)
	meshes[part] = mesh
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func build(merc):
	veteran = merc
	strap = "3d4339" if veteran else "564f3b"
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	helmet()
	batch("Helm")
	mask()
	batch("Head")
	chest()
	batch("Vest")
	webbing()
	batch("Rig")
	ruck()
	batch("Pack")
	for sign0 in [-1,1]:
		knees(sign0)
		batch("ShinR" if sign0 > 0 else "ShinL")
	st = null
	return meshes

func helmet():
	# Cloth band following the taper of the helmet and twin rolled hems.
	var step = TAU/48.0
	for i in 48:
		var a = i*step
		var b = a+step
		var lo = Vector3(sin(a)*.124,1.702,-.036-cos(a)*.158)
		var hi = Vector3(sin(a)*.117,1.735,-.036-cos(a)*.148)
		var lo2 = Vector3(sin(b)*.124,1.702,-.036-cos(b)*.158)
		var hi2 = Vector3(sin(b)*.117,1.735,-.036-cos(b)*.148)
		quad(lo,lo2,hi2,hi,Color(strap).srgb_to_linear())
		pipe(lo,lo2,.002,TRIM,4)
		pipe(hi,hi2,.0018,TRIM,4)
		if i % 6 == 2: pipe(lo,hi,.003,BLACK)
	for s in [-1,1]:
		var x = s*.118
		# Press studs, ear cup ribs, attachment rail.
		for i in 4:
			box(Vector3(s*.15,1.589 + i*.009,-.032),Vector3(.004,.004,.042),BLACK)
		pipe(Vector3(x,1.69,-.021), Vector3(x+s*.005,1.69,-.021),.008,STEEL,10,true)
		box(Vector3(x,1.714,.019),Vector3(.022,.032,.057),TRIM)
		box(Vector3(x+s*.012,1.714,.019),Vector3(.003,.022,.046),BLACK)
		for i in (3 if veteran else 2):
			box(Vector3(x+s*.014,1.714,.007+.011*i),Vector3(.002,.013,.006),AMBER,Vector3(.21,0,0))
	# Bracket with recessed locking tab.
	box(Vector3(0,1.721,-.189),Vector3(.052,.043,.015),STEEL,Vector3(-.32,0,0),true)
	box(Vector3(0,1.719,-.198),Vector3(.032,.025,.008),INK,Vector3(-.32,0,0))
	for s in [-1,1]:
		pipe(Vector3(s*.021,1.709,-.196),Vector3(s*.021,1.709,-.203),.003,CU,8,true)
	box(Vector3(0,1.736,-.193),Vector3(.023,.006,.007),CU,Vector3.ZERO,true)
	if veteran:
		# Elastic loops around a cylindrical helmet lamp.
		var root = Vector3(-.125,1.721,-.017)
		pipe(root+Vector3.BACK*.062,root+Vector3.FORWARD*.08,.017,BLACK,12)
		pipe(root+Vector3.FORWARD*.07,root+Vector3.FORWARD*.097,.021,STEEL,12,true)
		pipe(root+Vector3.FORWARD*.097,root+Vector3.FORWARD*.098,.016,"657f86",12,true)
		for z in [-.044,.032]:
			pipe(root+Vector3.BACK*z,root+Vector3.BACK*(z+.012),.019,strap,12)

func mask():
	# Moulded respirator panels set into the balaclava.
	for side in [-1,1]:
		var s = float(side)
		var shape = [Vector3(0,1.599,-.182),Vector3(s*.05,1.571,-.165),Vector3(s*.061,1.53,-.137),Vector3(s*.043,1.5,-.16),Vector3(0,1.488,-.174)]
		var ridge = Vector3(0,1.54,-.196)
		for i in range(4):
			var a = shape[i]
			var b = shape[i+1]
			var n = (b-ridge).cross(a-ridge).normalized()*s
			if n.z>0: n = -n
			for v in [ridge,a,b]: point(v,n,Color("42433c").srgb_to_linear())
		cable(shape,.003,BLACK)
		cable([shape[1],Vector3(s*.082,1.571,-.117),Vector3(s*.093,1.59,-.067)],.004,TRIM)
		# Goggle edge screws.
		for y in [1.619,1.655]:
			pipe(Vector3(s*.086,y,-.142),Vector3(s*.089,y,-.155),.0024,CU,6,true)
	pipe(Vector3(0,1.544,-.176),Vector3(0,1.544,-.201),.03,BLACK,14)
	pipe(Vector3(0,1.544,-.201),Vector3(0,1.544,-.204),.023,INK,14)
	for i in range(-2,3):
		box(Vector3(.0,1.544+i*.007,-.205),Vector3(.042-.005*absf(i),.0027,.003),STEEL)

func chest():
	# Segmented webbing, stitched edges and shoulder cinches.
	for i in range(-3,4):
		var x = i*.038
		box(Vector3(x,1.282,-.222),Vector3(.035,.023,.009),strap)
		seam(Vector3(x-.014,1.289,-.227),Vector3(x+.014,1.289,-.227),4)
	for s in [-1,1]:
		var x = s*.137
		box(Vector3(x,1.396,-.17),Vector3(.044,.075,.019),strap,Vector3(.26,0,0))
		for y in [1.372,1.401]:
			box(Vector3(x,y,-.186),Vector3(.053,.008,.013),BLACK)
		for edge in [-1,1]:
			box(Vector3(x+edge*.024,1.387,-.186),Vector3(.006,.034,.013),BLACK)
		seam(Vector3(s*.128,1.335,-.224),Vector3(s*.054,1.335,-.224),10)
	# Personal radio, knurled knobs and coiled headset lead.
	var base = Vector3(-.189,1.311,-.155)
	box(base,Vector3(.063,.124,.052),BLACK,Vector3(.055,0,0))
	box(base+Vector3(0,.016,-.028),Vector3(.047,.055,.009),TRIM)
	for i in 6:
		box(base+Vector3(0,i*.007,-.034),Vector3(.037,.003,.004),INK)
	for s in [-1,1]:
		var a = base + Vector3(s*.016,.063,0)
		pipe(a,a+Vector3.UP*.014,.008,STEEL,8,true)
	box(base+Vector3(0,-.03,-.028),Vector3(.066,.026,.012),strap)
	cable([base+Vector3(-.01,.074,0),Vector3(-.213,1.416,-.127),Vector3(-.187,1.466,-.081),Vector3(-.154,1.48,-.006),Vector3(-.112,1.532,-.016)],.004)
	var prev = base+Vector3(.023,.058,-.021)
	for i in 30:
		var p = Vector3(-.153+.0034*i,1.377-.038*sin(PI*i/30.)+.005*sin(2.8*i),-.202-.029*sin(PI*i/30.))
		pipe(prev,p,.0025,INK,5)
		prev=p
	pipe(prev,Vector3(-.049,1.376,-.152),.003,INK)

func webbing():
	for i in 4:
		var x = (i-1.5)*.073
		box(Vector3(x,1.213,-.277),Vector3(.061,.074,.017),strap,Vector3(.036,0,0))
		box(Vector3(x,1.191,-.286),Vector3(.022,.084,.009),TRIM)
		seam(Vector3(x-.027,1.239,-.286),Vector3(x+.027,1.239,-.286),8)
		for s in [-1,1]:
			seam(Vector3(x+.025*s,1.184,-.286),Vector3(x+.025*s,1.24,-.286),7)
		box(Vector3(x,1.165,-.292),Vector3(.034,.026,.008),BLACK)
		pipe(Vector3(x,1.165,-.296),Vector3(x,1.165,-.3),.006,CU,9,true)
		box(Vector3(x,1.133,-.281),Vector3(.016,.043,.007),CANVAS)

func ruck():
	# Elastic shock cord and small tool roll.
	for i in 3:
		var y = 1.144+.058*i
		for s in [-1,1]:
			var a = Vector3(.101*s,y,.359)
			var b = Vector3(-.101*s,y+.058,.359)
			cable([a,Vector3(0,y+.031,.388),b],.0033,TRIM)
			box(a,Vector3(.017,.018,.046),BLACK)
	for s in [-1,1]:
		var x = s*.179
		box(Vector3(x,1.20,.317),Vector3(.044,.065,.016),TRIM)
		pipe(Vector3(x,1.189,.321),Vector3(x,1.189,.331),.006,CU,7,true)
		seam(Vector3(x-.019,1.223,.326),Vector3(x+.019,1.223,.326),5)
	for s in [-1,1]: box(Vector3(s*.101,1.318,.359),Vector3(.017,.018,.048),BLACK)
	# Identification tape and zip tabs.
	box(Vector3(0,1.39,.332),Vector3(.116,.045,.046),TRIM,Vector3(.21,0,0))
	for i in 3: box(Vector3(-.023+.023*i,1.39,.356),Vector3(.012,.024,.005),THREAD,Vector3(.21,0,-.2))
	for x in [.069,.083]:
		cable([Vector3(x,1.437,.318),Vector3(x+.012,1.419,.337),Vector3(x+.008,1.407,.353)],.002,CU)
		box(Vector3(x+.008,1.404,.354),Vector3(.008,.019,.005),BLACK)

func knees(side):
	var x = side*.106
	for s in [-1,1]:
		for y in [.452,.515]:
			var p = Vector3(x+s*.038,y,-.173)
			pipe(p,p+Vector3.FORWARD*.01,.004,STEEL,8,true)
	for i in 4:
		box(Vector3(x,.464+.012*i,-.183),Vector3(.061,.004,.005),TRIM)
	for i in 5:
		var y = .082+i*.019
		var z = -.154+i*.012
		for s in [-1,1]:
			cable([Vector3(x+.041*s,y,z),Vector3(x,y+.01,z-.003),Vector3(x-.041*s,y+.019,z+.012)],.0026,TRIM)
