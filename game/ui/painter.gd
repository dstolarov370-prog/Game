class_name KPainter
extends Control


const INK = Color("0d1113")
const PANEL = Color("191e20")
const HI = Color("ebece4")
const PAPER = Color("ccd1ca")
const MUTED = Color("9ba5a2")
const LINE = Color("41494a")
const EDGE = Color("343c3d")
const FAINT = Color("697472")
const AMBER = Color("e9a64e")
const YELLOW = Color("f7c27b")
const COOL = Color("8dcea7")
const BAD = Color("e8826b")
const TIER = [Color("a4aba8"), Color("83bc8e"), Color("76abe1"), Color("bf91e0"), Color("fac264")]
const WEIGHT = 2003265652
const UI = 0
const SEMI = 1
const TITLE = 2
const MONO = 3
const COND = 4
const MID = HORIZONTAL_ALIGNMENT_CENTER
const END = HORIZONTAL_ALIGNMENT_RIGHT
const LEFT = HORIZONTAL_ALIGNMENT_LEFT
const GOLOS = preload("res://assets/fonts/golos.ttf")
const OSWALD = preload("res://assets/fonts/oswald.ttf")
const PLEX = preload("res://assets/fonts/plex.ttf")
const SYMBOL = preload("res://assets/k98.svg")
const BASIS = Vector2(1920.0, 1080.0)
static var fonts = []
static var atlas = {}
var viewport_box = Rect2(Vector2.ZERO, BASIS)
var canvas = BASIS
var center = BASIS * 0.5
var time = 0.0

func _ready():
	if fonts.is_empty():
		fonts = [GOLOS, weight(GOLOS, 590), weight(OSWALD, 620), PLEX, weight(OSWALD, 450)]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(align_view)
	align_view()

func align_view():
	canvas = get_viewport().get_visible_rect().size
	position = ((canvas - BASIS) * 0.5).round()
	size = BASIS
	viewport_box = Rect2(- position, canvas)
	center = BASIS * 0.5
	queue_redraw()

func weight(base, n):
	var f = FontVariation.new()
	f.base_font = base
	f.variation_opentype = {WEIGHT: n}
	return f

func shade(c, alpha): return Color(c, clampf(alpha, 0.0, 1.0))

func img(path):
	if atlas.has(path): return atlas[path]
	if not ResourceLoader.exists(path): return null
	var value = load(path)
	atlas[path] = value
	return value

func icon_tex(k): return img("res://assets/icons/" + k + ".png")

func tex(k): return img("res://assets/interface/" + k)

func solid(x, y, w, h, c):
	if w > 0.0 and h > 0.0: draw_rect(Rect2(x, y, w, h), c)

func line(x, y, x1, y1, c, thick = 1.0):
	draw_line(Vector2(x, y), Vector2(x1, y1), c, thick, (x != x1 and y != y1))

func stroke(r, c = LINE, w = 1.0):
	var sw = maxf(1.53, w)
	draw_rect(r.grow(- sw * 0.5), c, false, sw)

func fade(r, a, b, vertical = false):
	if r.size.x <= 0.0 or r.size.y <= 0.0: return
	var pts = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	draw_polygon(pts, PackedColorArray([a, a, b, b] if vertical else [a, b, b, a]))

func poly(points0, c, origin = Vector2.ZERO, s = 1.0):
	var pts = PackedVector2Array()
	for i in range(0, points0.size(), 2): pts.append(origin + Vector2(points0[i], points0[i + 1]) * s)
	draw_colored_polygon(pts, c)

func chain(points0, c, origin = Vector2.ZERO, s = 1.0, thick = 2.0):
	var pts = PackedVector2Array()
	for i in range(0, points0.size(), 2): pts.append(origin + Vector2(points0[i], points0[i + 1]) * s)
	draw_polyline(pts, c, thick, true)

func gradient_glow(p, r, c, n = 28):
	for j in range(n, 0, -1):
		var t = j / float(n)
		draw_circle(p, r * t, shade(c, c.a * 1.85 * (1.0 - t) / n))

func notch(r, c, l = 9.0, thick = 2.0):
	for x in [r.position.x, r.end.x]:
		for y in [r.position.y, r.end.y]:
			line(x, y, x + l * (1.0 if x == r.position.x else -1.0), y, c, thick)
			line(x, y, x, y + l * (1.0 if y == r.position.y else -1.0), c, thick)

func meter(x, y, w, h, v, c = HI, base = EDGE):
	solid(x, y, w, h, base)
	solid(x, y, w * clampf(v, 0.0, 1.0), h, c)

func natural(tex0, r, pad = 0.0):
	r = r.grow(- pad)
	var ratio = tex0.get_size()
	var k = minf(r.size.x / ratio.x, r.size.y / ratio.y)
	return Rect2((r.get_center() - ratio * k * 0.5).round(), (ratio * k).round())

func photo(tex0, r, col = Color.WHITE, rot = false, pad = 0.0):
	if not tex0: return
	if rot:
		draw_set_transform(r.get_center(), PI * 0.5)
		var vr = Rect2(- r.size.y * 0.5, - r.size.x * 0.5, r.size.y, r.size.x)
		draw_texture_rect(tex0, natural(tex0, vr, pad), false, col)
		draw_set_transform(Vector2.ZERO, 0.0)
	else: draw_texture_rect(tex0, natural(tex0, r, pad), false, col)

func cover(tex0, r, col = Color.WHITE):
	if not tex0: return
	var ext = tex0.get_size()
	var scale0 = maxf(r.size.x / ext.x, r.size.y / ext.y)
	var dst = Rect2(r.get_center() - ext * scale0 * 0.5, ext * scale0)
	draw_texture_rect(tex0, dst, false, col)

func tw(value, sz = 21, f = UI): return fonts[f].get_string_size(str(value), LEFT, -1, int(sz)).x

func ellipsis(value, w, sz = 21, f = UI):
	var string = str(value)
	if tw(string, sz, f) <= w: return string
	while string.length() > 0 and tw(string + "…", sz, f) > w: string = string.left(-1)
	return string + "…"

func t(x, y, value, sz = 21, c = PAPER, f = UI, w = -1.0, a = LEFT, shadow = false):
	var text = str(value)
	if text == "": return
	var font = fonts[f]
	var pt = Vector2(roundf(x), roundf(y + font.get_ascent(int(sz))))
	if shadow: draw_string_outline(font, pt + Vector2(0, 1), text, a, w, int(sz), 4, Color(0, 0, 0, 0.56))
	draw_string(font, pt, text, a, w, int(sz), c)

func label(r, value, sz = 21, c = HI, f = SEMI, a = MID, shadow = false):
	t(r.position.x, r.get_center().y - fonts[f].get_height(int(sz)) * 0.5, value, sz, c, f, r.size.x, a, shadow)

func paragraph(x, y, w, text, sz = 21, c = PAPER, f = UI, step = 0.0, limit = 0):
	var rows = 0
	if step <= 0.0: step = sz * 1.42
	for par in str(text).split("\n"):
		var buffer = ""
		for word in par.split(" "):
			var proposal = word if buffer == "" else buffer + " " + word
			if tw(proposal, sz, f) > w and buffer != "":
				rows += 1
				if rows == limit:
					t(x, y, ellipsis(proposal, w, sz, f), sz, c, f, w)
					return y + step
				t(x, y, buffer, sz, c, f, w)
				y += step
				buffer = word
			else: buffer = proposal
		t(x, y, buffer, sz, c, f, w)
		y += step
		rows += 1
		if rows == limit: break
	return y

func money(n, unit = true):
	var s = str(absi(int(n)))
	var a = ""
	while s.length() > 3:
		a = " " + s.right(3) + a
		s = s.left(-3)
	return ("−" if n < 0 else "") + s + a + (" ₽" if unit else "")

func clock(value):
	var n = maxi(0, ceili(float(value)))
	return "%02d:%02d" % [int(n / 60.0), n % 60]

func glyph(k, x, y, size0 = 24.0, c = PAPER):
	var origin = Vector2(x, y)
	var s = size0 / 24.0
	var h = maxf(1.7, 1.77 * s)
	match k:
		"next", "prev", "down", "up":
			var angle = {"next": 0.0, "prev": PI, "up": - PI * 0.5, "down": PI * 0.5} [k]
			var v = Vector2.RIGHT.rotated(angle) * s
			var b = v.orthogonal()
			draw_polyline(PackedVector2Array([origin - 4.0 * v - 7.0 * b, origin + 3.0 * v, origin - 4.0 * v + 7.0 * b]), c, h, true)
		"arrow":
			chain([-10, 0, 10, 0, 3, -7, 10, 0, 3, 7], c, origin, s, h)
		"exit":
			chain([3, -10, -10, -10, -10, 10, 3, 10], c, origin, s, h)
			chain([-4, 0, 10, 0, 4, -6, 10, 0, 4, 6], c, origin, s, h)
		"close", "plus":
			var d = Vector2(7, 7) if k == "close" else Vector2(9, 0)
			draw_line(origin - s * d, origin + s * d, c, h, true)
			draw_line(origin - s * d.orthogonal(), origin + s * d.orthogonal(), c, h, true)
		"home":
			chain([-11, 0, 0, -10, 11, 0, 8, 0, 8, 9, 2, 9, 2, 3, -2, 3, -2, 9, -8, 9, -8, 0, -11, 0], c, origin, s, h)
		"bag":
			chain([-8, 10, -8, -4, -5, -7, 5, -7, 8, -4, 8, 10, -8, 10, -8, 1, 8, 1], c, origin, s, h)
			chain([-3, -7, -3, -10, 3, -10, 3, -7], c, origin, s, h)
			line(x - s * 4, y - s * 3, x + s * 4, y - s * 3, c, h)
		"map":
			chain([-10, -7, -3, -10, 4, -7, 10, -10, 10, 7, 4, 10, -3, 7, -10, 10, -10, -7], c, origin, s, h)
			line(x - 3 * s, y - 10 * s, x - 3 * s, y + 6 * s, c, h)
			line(x + 4 * s, y - 6 * s, x + 4 * s, y + 10 * s, c, h)
		"pin", "pin2":
			chain([0, 11, -7, 0, -7, -5, -4, -9, 0, -10, 4, -9, 7, -5, 7, 0, 0, 11], c, origin, s, h)
			draw_circle(origin + Vector2(0, -3) * s, 2.6 * s, c, true, -1, true)
		"task":
			chain([-4, -8, -9, -8, -9, 10, 9, 10, 9, -8, 4, -8, 4, -5, -4, -5, -4, -10, 4, -10, 4, -7], c, origin, s, h)
			chain([-5, 1, -1, 5, 5, -1], c, origin, s, h)
		"trade":
			chain([-10, -4, 9, -4, 4, -9], c, origin, s, h)
			chain([10, 4, -9, 4, -4, 9], c, origin, s, h)
		"credit":
			chain([-10, -7, 10, -7, 10, 7, -10, 7, -10, -7], c, origin, s, h)
			draw_circle(origin, 3.0 * s, c, false, h, true)
			line(x - 6 * s, y + 11 * s, x + 7 * s, y + 11 * s, c, h)
		"gear":
			draw_arc(origin, 8.0 * s, 0.0, TAU, 20, c, h, true)
			draw_arc(origin, 3.2 * s, 0.0, TAU, 14, c, h, true)
			for j in 8:
				var d = Vector2.RIGHT.rotated(TAU * j / 8.0) * s
				draw_line(origin + 8.0 * d, origin + 11.0 * d, c, 3.0 * s, true)
		"power":
			draw_arc(origin, 9.0 * s, - PI * 0.29, PI * 1.29, 26, c, h, true)
			line(x, y - 11 * s, x, y - s, c, h)
		"yes": chain([-9, 0, -3, 6, 9, -7], c, origin, s, h)
		"health":
			chain([-11, -4, -8, -8, -4, -8, 0, -5, 4, -8, 8, -8, 11, -4, 11, 0, 0, 10, -11, 0, -11, -4], c, origin, s, h)
			chain([-11, 0, -4, 0, -2, -3, 1, 3, 3, 0, 10, 0], c, origin, s, h * 0.8)
		"cross": poly([-3, -10, 3, -10, 3, -3, 10, -3, 10, 3, 3, 3, 3, 10, -3, 10, -3, 3, -10, 3, -10, -3, -3, -3], c, origin, s)
		"energy": poly([1, -11, -8, 2, -1, 2, -4, 11, 9, -3, 2, -3, 6, -11], c, origin, s)
		"water":
			chain([0, -11, 6, -2, 7, 3, 5, 8, 0, 10, -5, 8, -7, 3, -6, -2, 0, -11], c, origin, s, h)
			chain([-3, 3, -2, 5, 0, 6], c, origin, s, h)
		"mass":
			chain([-7, -3, 7, -3, 10, 9, -10, 9, -7, -3], c, origin, s, h)
			draw_arc(origin + Vector2(0, -6) * s, 3.7 * s, 0.0, TAU, 16, c, h, true)
		"clock":
			draw_arc(origin, 9.5 * s, 0.0, TAU, 24, c, h, true)
			chain([0, -6, 0, 0, 4, 3], c, origin, s, h)
		"box":
			chain([-10, -6, 0, -11, 10, -6, 10, 6, 0, 11, -10, 6, -10, -6, 0, -1, 10, -6, 0, -1, 0, 11], c, origin, s, h)
			line(x - 5 * s, y - 8 * s, x + 5 * s, y - 3 * s, c, h)
		"sort":
			for j in 3: line(x - 9 * s, y + (-6 + 6 * j) * s, x + (8 - 5 * j) * s, y + (-6 + 6 * j) * s, c, h)
			chain([7, 0, 7, 9, 3, 5, 7, 9, 11, 5], c, origin, s, h)
		"lock":
			draw_arc(origin - Vector2(0, 3) * s, 5.0 * s, PI, TAU, 16, c, h, true)
			stroke(Rect2(x - 8 * s, y - 3 * s, 16 * s, 13 * s), c, h)
			line(x, y + s, x, y + 6 * s, c, h)
		"shield": chain([-9, -8, 0, -11, 9, -8, 9, 0, 6, 6, 0, 11, -6, 6, -9, 0, -9, -8], c, origin, s, h)
		"rank":
			for i in [-4, 2]: chain([-10, i + 3, 0, i - 2, 10, i + 3], c, origin, s, h * 1.4)
		"bullet":
			for i in [-6, 0, 6]:
				poly([i - 2, 7, i - 2, -4, i, -10, i + 2, -4, i + 2, 7], c, origin, s)
				line(x + (i - 2) * s, y + 9 * s, x + (i + 2) * s, y + 9 * s, c, 1.3 * s)
		"target":
			draw_arc(origin, 7.3 * s, 0.0, TAU, 24, c, h, true)
			for i in 4:
				var d = Vector2.RIGHT.rotated(i * PI * 0.5) * s
				draw_line(origin + 4.0 * d, origin + 11.0 * d, c, h, true)
		"info", "alert":
			draw_arc(origin, 10.0 * s, 0.0, TAU, 22, c, h, true)
			line(x, y - 6 * s, x, y + 2 * s, c, h)
			draw_circle(origin + Vector2(0, 5) * s, 1.3 * s, c)

func keycap(x, y, what, h = 31.0, tint = PAPER, alpha = 1.0):
	var w = maxf(h, 14.0 + tw(what, h * 0.56, MONO))
	var rect = Rect2(x, y, w, h)
	draw_rect(rect, shade(INK, 0.78 * alpha))
	stroke(rect, shade(tint, 0.68 * alpha), 1.3)
	label(rect, what, h * 0.56, shade(tint, alpha), MONO)
	return x + w

func doll(p, hp, damage, col = HI):

	var a = hp / 142.0
	var bulk = shade(Color.BLACK, 0.32)
	var shape = [[-10, 23, -4, 19, -4, 15, -7, 13, -8, 7, -6, 2, -3, 0, 3, 0, 6, 2, 8, 7, 7, 13, 4, 15, 4, 19, 10, 23],
		[-14, 23, -7, 21, 7, 21, 14, 23, 16, 35, 12, 48, 11, 59, 14, 71, 9, 76, -9, 76, -14, 71, -11, 59, -12, 48, -16, 35],
		[-16, 24, -20, 27, -21, 36, -24, 50, -28, 67, -28, 75, -25, 79, -23, 72, -24, 68, -17, 53, -14, 42],
		[16, 24, 20, 27, 21, 36, 24, 50, 28, 67, 28, 75, 25, 79, 23, 72, 24, 68, 17, 53, 14, 42],
		[-14, 72, -1, 77, -2, 93, -5, 107, -6, 119, -10, 135, -9, 141, -21, 141, -20, 138, -15, 134, -15, 118, -14, 108, -15, 92],
		[14, 72, 1, 77, 2, 93, 5, 107, 6, 119, 10, 135, 9, 141, 21, 141, 20, 138, 15, 134, 15, 118, 14, 108, 15, 92]]
	for i in 6:
		poly(shape[i], bulk, p + Vector2(0, 1.8 * a), a)
		var c = col.lerp(Color("d55340"), clampf(damage[i] / 33.0, 0.0, 1.0))
		poly(shape[i], c, p, a)
