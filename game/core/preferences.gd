class_name KPreferences
extends RefCounted


const PRESETS = ["Очень низкие", "Низкие", "Средние", "Высокие", "Ультра", "Свои"]
const INTERNATIONAL = ["Very Low", "Low", "Medium", "High", "Ultra", "Custom"]
const RES = [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440), Vector2i(3840, 2160)]
const CAPS = [0, 30, 45, 60, 75, 90, 120, 144, 165, 240]
const PARTS = ["texture", "shadow", "light", "reflect", "aa", "view", "plant", "effects"]
const LIMITS = {
	"preset": [0, 5, 1], "mode": [0, 2, 1], "resolution": [0, 9, 1], "scale": [50, 125, 5], "cap": [0, 9, 1],
	"fov": [70, 112, 1], "bob": [0.0, 1.0, 0.05], "sensitivity": [0.1, 3.0, 0.05], "ads_gain": [0.15, 1.35, 0.05],
	"master": [0, 100, 1], "music": [0, 100, 1], "sounds": [0, 100, 1], "wind": [0, 100, 1], "ui": [0, 100, 1],
	"contrast": [80, 120, 1], "gamma": [75, 130, 1], "hud_scale": [80, 115, 5]
}
const BASE = {"preset": 3, "mode": 0, "resolution": 1, "scale": 100, "cap": 6, "vsync": true, "texture": 3, "shadow": 3, "light": 3, "reflect": 3, "aa": 3, "view": 3, "plant": 3, "effects": 3,
	"fov": 92.0, "bob": 0.65, "sensitivity": 1.0, "ads_gain": 0.72, "inverse": false, "toggle_aim": false, "toggle_crouch": false, "toggle_sprint": false,
	"master": 82, "music": 32, "sounds": 84, "wind": 58, "ui": 64, "mute_focus": true,
	"fps": false, "compass": true, "markers": true, "hits": true, "hints": true, "contrast": 100, "gamma": 100, "hud_scale": 100}
const PATH = "user://preferences.cfg"
const BINDS = {
	"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "sprint": KEY_SHIFT, "slow": KEY_ALT, "crouch": KEY_CTRL, "jump": KEY_SPACE,
	"lean_l": KEY_Q, "lean_r": KEY_E, "interact": KEY_F, "reload": KEY_R, "mode": KEY_B, "inventory": KEY_TAB, "map": KEY_M,
	"primary": KEY_1, "secondary": KEY_2, "pistol": KEY_3, "bandage": KEY_4, "heal": KEY_5, "food": KEY_6, "objectives": KEY_J, "time": KEY_T, "flash": KEY_L
}
const ACTION_NAMES = {
	"forward": "Вперёд", "back": "Назад", "left": "Влево", "right": "Вправо", "sprint": "Бег и задержка дыхания", "slow": "Тихий шаг",
	"crouch": "Присесть", "jump": "Прыжок", "lean_l": "Наклон влево", "lean_r": "Наклон вправо", "interact": "Взаимодействие",
	"reload": "Перезарядить", "mode": "Режим огня", "inventory": "Снаряжение", "map": "Карта", "primary": "Основное оружие", "secondary": "Второе оружие",
	"pistol": "Пистолет", "bandage": "Перевязка", "heal": "Лечение", "food": "Еда или вода", "objectives": "Поручения", "time": "Время и выходы", "flash": "Фонарь"
}
var data = BASE.duplicate()
var binds = BINDS.duplicate()
var path = PATH
var dirty = false
var app_mode = 0
var headless = false
var automated = false
var display_size = Vector2i(1280, 720)
var fresh = true

func open(p = PATH, skip_display = false):
	path = p
	headless = DisplayServer.get_name() == "headless"
	automated = skip_display
	var cfg = ConfigFile.new()
	if not headless:
		display_size = DisplayServer.screen_get_size()
		if display_size.x <= 0: display_size = Vector2i(1280, 720)
	if p != "" and cfg.load(path) == OK:
		fresh = false
		for key in BASE.keys():
			var value = cfg.get_value("game", key, BASE[key])
			if (typeof(BASE[key]) in [TYPE_INT, TYPE_FLOAT] and typeof(value) in [TYPE_INT, TYPE_FLOAT]) or typeof(value) == typeof(BASE[key]): set_value(key, value, false)
		for act in BINDS:
			var code = cfg.get_value("keys", act, BINDS[act])
			if code is int and code > 0: binds[act] = code
	elif not headless and not automated:
		var fits = 1
		for i in RES.size():
			if RES[i].x <= display_size.x and RES[i].y <= display_size.y: fits = i
		data.resolution = fits
		data.mode = 1
	dirty = false

func save():
	if path == "": return true
	var cfg = ConfigFile.new()
	for key in data: cfg.set_value("game", key, data[key])
	for k in binds: cfg.set_value("keys", k, binds[k])
	var err = cfg.save(path)
	if err == OK: dirty = false
	return err == OK

func preset(n):
	if n >= 5: return
	for k in PARTS: data[k] = n
	data.scale = [65, 80, 90, 100, 100][n]
	data.preset = n
	dirty = true

func reset():
	data = BASE.duplicate()
	binds = BINDS.duplicate()
	dirty = true

func range_for(k): return LIMITS.get(k, [0, 4, 1])

func set_value(key, val, mark = true):
	if not BASE.has(key): return
	if BASE[key] is bool: data[key] = bool(val)
	else:
		var range0 = range_for(key)
		var v = clampf(snappedf(float(val), range0[2]), range0[0], range0[1])
		data[key] = int(v) if BASE[key] is int else v
	if not mark: return
	if key == "preset": preset(data.preset)
	elif key in PARTS or key == "scale": data.preset = 5
	dirty = true

func bind_key(action, code):
	if code in [KEY_ESCAPE, KEY_NONE, KEY_F11, KEY_F12]: return false
	for k in binds:
		if binds[k] == code:
			binds[k] = binds[action]
			break
	binds[action] = code
	dirty = true
	return true

func label(action):
	var key = binds.get(action, 0)
	return {KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_SPACE: "Пробел", KEY_ENTER: "Enter"}.get(key, OS.get_keycode_string(key))

func down(action): return Input.is_physical_key_pressed(binds[action])

func apply(root, apply_window = false):
	if headless: return
	if not automated:
		Engine.max_fps = CAPS[int(data.cap)]
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED)
		if apply_window:
			var mode = int(data.mode)
			var res = RES[int(data.resolution)]
			var screen = DisplayServer.window_get_current_screen()
			if mode == 0:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				var rect = DisplayServer.screen_get_usable_rect(screen)
				var size = Vector2i(mini(rect.size.x, res.x), mini(rect.size.y - 39, res.y))
				DisplayServer.window_set_size(size)
				DisplayServer.window_set_position(rect.position + (rect.size - size) / 2)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if mode == 2 else DisplayServer.WINDOW_MODE_FULLSCREEN)
			app_mode = mode
	var factor = float(data.scale) * 0.01
	if data.mode > 0 and not automated:
		var desired = RES[data.resolution]
		factor *= minf(float(desired.x) / display_size.x, float(desired.y) / display_size.y)
	var forward = RenderingServer.get_current_rendering_method() == "forward_plus"
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if forward and factor < 0.99 and data.aa >= 2 else Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = clampf(factor, 0.325, 1.4)
	root.fsr_sharpness = 0.32
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if data.aa in [1, 2] or (data.aa == 3 and not forward) else Viewport.SCREEN_SPACE_AA_DISABLED
	root.use_taa = forward and data.aa == 3
	root.msaa_3d = Viewport.MSAA_4X if data.aa == 4 else (Viewport.MSAA_2X if data.aa == 2 else Viewport.MSAA_DISABLED)
	root.mesh_lod_threshold = [2.8, 2.3, 1.85, 1.36, 0.86][data.view]
	root.texture_mipmap_bias = [1.73, 0.87, 0.32, -0.15, -0.39][data.texture]
