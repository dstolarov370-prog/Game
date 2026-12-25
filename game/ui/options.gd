extends "res://ui/district_map.gd"


const TABS = ["Графика", "Игра", "Звук", "Управление"]
const FIELDS = {
	"preset": "Профиль качества", "mode": "Режим экрана", "resolution": "Разрешение", "scale": "Масштаб рендера", "cap": "Ограничение FPS",
	"vsync": "Вертикальная синхронизация", "texture": "Текстуры", "shadow": "Тени", "light": "Освещение", "reflect": "Отражения",
	"aa": "Сглаживание", "view": "Дальность видимости", "plant": "Растительность", "effects": "Эффекты",
	"fov": "Поле зрения", "bob": "Качание камеры", "sensitivity": "Чувствительность", "ads_gain": "Чувствительность в прицеле",
	"inverse": "Инверсия по вертикали", "toggle_aim": "Прицел по нажатию", "toggle_crouch": "Приседание по нажатию", "toggle_sprint": "Бег по нажатию",
	"fps": "Счётчик кадров", "compass": "Компас", "markers": "Метка на компасе", "hits": "Отметки попаданий", "hints": "Стартовые подсказки и часы",
	"contrast": "Контраст", "gamma": "Яркость", "hud_scale": "Размер индикаторов",
	"master": "Общая громкость", "music": "Фон главного меню", "sounds": "Оружие и движения", "wind": "Окружение", "ui": "Интерфейс", "mute_focus": "Без звука в фоне"
}
const COLUMNS = [
	[["Экран", "preset", "mode", "resolution", "scale", "cap", "vsync", "gamma", "contrast"], ["Детализация", "texture", "shadow", "light", "reflect", "aa", "view", "plant", "effects"]],
	[["Обзор и движения", "fov", "bob", "sensitivity", "ads_gain", "inverse", "toggle_aim", "toggle_crouch", "toggle_sprint"], ["Интерфейс", "hud_scale", "fps", "compass", "markers", "hits", "hints"]],
	[["Громкость", "master", "music", "sounds", "wind", "ui", "mute_focus"], ["Уровни сигнала"]]]
const SLIDERS = ["fov", "scale", "sensitivity", "ads_gain", "bob", "contrast", "gamma", "hud_scale", "master", "music", "sounds", "wind", "ui"]
const QUESTIONS = {
	"mode": "В окне меняется размер окна. На весь экран изображение подстраивается под монитор.",
	"resolution": "Размер окна или целевое разрешение трёхмерной сцены в полноэкранном режиме.",
	"scale": "Уменьшает или повышает разрешение трёхмерной сцены. Подписи остаются чёткими.",
	"preset": "Пять уровней качества от Very Low до Ultra. Отдельные изменения сохраняются в своём профиле.",
	"texture": "Влияет на резкость поверхностей и детализацию текстур вдали.",
	"light": "На высоких уровнях доступны непрямой свет в экранном пространстве и объёмная дымка.",
	"shadow": "Задаёт разрешение теней, дальность и мягкость границы.",
	"reflect": "На высоких уровнях используются экранные отражения в режиме Forward+.",
	"aa": "TAA сглаживает движение. MSAA обрабатывает границы объектов.",
	"view": "Дальность видимости меняет прорисовку окружения. Дистанция зрения бойцов не меняется.",
	"plant": "Меняет траву и дальность деревьев. Крупные стволы остаются препятствиями.",
	"effects": "Частицы от попаданий, дым, свечение и погодные эффекты.",
	"sensitivity": "Поворот при движении мыши. В прицеле действует дополнительный множитель.",
	"fov": "Угол обзора по горизонтали для экрана 16 на 9.",
	"hud_scale": "Масштаб фигуры, выносливости и боеприпасов. Прицельная сетка остаётся в центре.",
	"bind": "Нажмите клавишу для назначения. При совпадении две команды обменяются клавишами."}
var editing = PREF.new()
var tab_index = 0
var wait_key = ""
var slider = ""
var slider_rects = {}
var adjust_code = ""
var keychange = false

func options_open():
	editing.data = cfg.data.duplicate()
	editing.binds = cfg.binds.duplicate()
	editing.dirty = false
	wait_key = ""
	slider = ""
	slider_rects.clear()

func apply_edits():
	var window = editing.data.resolution != cfg.data.resolution or editing.data.mode != cfg.data.mode
	cfg.data = editing.data.duplicate()
	cfg.binds = editing.binds.duplicate()
	opts_after()
	app.apply_options(window)
	editing.dirty = false
	notice("Настройки сохранены")

func opts_after():
	wait_key = ""
	slider = ""

func show_value(key):
	var value = editing.data[key]
	if value is bool: return "Вкл." if value else "Выкл."
	match key:
		"mode": return ["В окне", "Без рамки", "На весь экран"][value]
		"resolution":
			var v = PREF.RES[value]
			return "%d × %d" % [v.x, v.y]
		"cap": return str(PREF.CAPS[value]) + " FPS" if value > 0 else "Без ограничения"
		"fov": return str(int(value)) + "°"
		"sensitivity", "ads_gain": return "%.2f" % value
		"bob": return "%d %%" % roundi(value * 100.0)
		"preset": return PREF.PRESETS[value] + "  /  " + PREF.INTERNATIONAL[value] if value < 5 else PREF.PRESETS[value]
		"aa":
			if RenderingServer.get_current_rendering_method() == "forward_plus": return ["Выкл.", "FXAA", "MSAA 2× + FXAA", "TAA", "MSAA 4×"][value]
			return ["Выкл.", "FXAA", "MSAA 2× + FXAA", "FXAA", "MSAA 4×"][value]
		"reflect": return ["Базовые", "Низкие", "Средние", "Высокие", "Ультра"][value]
		"light": return ["Базовое", "Низкое", "Среднее", "Высокое", "Ультра"][value]
	if key in PREF.PARTS: return PREF.PRESETS[value]
	return "%d %%" % value

func change_value(key, step):
	var value = editing.data[key]
	if value is bool: editing.set_value(key, not value)
	else:
		var a = editing.range_for(key)
		var upper = 4 if key == "preset" else a[1]
		var to = value + a[2] * step
		if key not in SLIDERS:
			if to > upper: to = a[0]
			if to < a[0]: to = upper
			if key == "preset" and value == 5 and step < 0: to = 4
		editing.set_value(key, to)
	if app.audio and tab_index == 2: app.audio.configure(editing.data)
	queue_redraw()

func slide():
	if slider == "" or not slider_rects.has(slider): return
	var box = slider_rects[slider]
	var t0 = clampf((ptr.x - box.position.x) / box.size.x, 0.0, 1.0)
	var a = editing.range_for(slider)
	editing.set_value(slider, lerpf(a[0], a[1], t0))
	if tab_index == 2 and app.audio: app.audio.configure(editing.data)
	queue_redraw()

func rebind(code):
	if code == KEY_ESCAPE: wait_key = ""
	elif editing.bind_key(wait_key, code):
		wait_key = ""
		tap("tap")
	else: notice("Эта клавиша зарезервирована", true)
	queue_redraw()

func option_command(kind, key):
	match kind:
		"tab": tab_index = int(key)
		"prev": change_value(key, -1)
		"next", "switch": change_value(key, 1)
		"bind": wait_key = key
		"default":
			editing.reset()
			editing.data.mode = cfg.data.mode
			editing.data.resolution = cfg.data.resolution
			notice("Восстановлены исходные значения. Для сохранения нажмите «Применить»")
		"apply": apply_edits()
		"preview": tap("radio", 0.92)

func field0(x, y, key):
	var base = Rect2(x, y, 842, 69)
	var code = hovered.get_slice("/", 1)
	var active = code == key or slider == key
	var tint = HI if active else PAPER
	var step = editing.range_for(key)
	var data = editing.data[key]
	var start = x + 406
	if active:
		adjust_code = key
		draw_rect(base, Color("ccd1ca0b"))
	t(x + 12, y + 19, FIELDS[key], 22, tint, UI, 387)
	solid(x, y + 68, 842, 1, EDGE)
	if data is bool:
		var back = Rect2(x + 745, y + 17, 71, 35)
		var clr = COOL if data else FAINT
		mark("switch/" + key, base)
		draw_rect(back, shade(clr, 0.22))
		stroke(back, shade(clr, 0.68))
		solid(back.position.x + (36 if data else 4), back.position.y + 4, 31, 27, clr)
		t(x + 561, y + 19, show_value(key), 22, clr, SEMI, 165, END)
	else:
		if key in SLIDERS:
			var box = Rect2(start + 53, y + 6, 218, 58)
			slider_rects[key] = box
			mark("slide/" + key, box)
			var factor = (float(data) - float(step[0])) / (float(step[1]) - float(step[0]))
			meter(box.position.x, box.get_center().y, box.size.x, 4, factor, AMBER if active else PAPER, LINE)
			solid(box.position.x + box.size.x * factor - 4, y + 23, 8, 28, AMBER if active else HI)
			label(Rect2(start + 279, y + 10, 106, 52), show_value(key), 20, tint, MONO)
		else:
			var box = Rect2(start + 53, y + 11, 326, 48)
			draw_rect(box, shade(INK, 0.51))
			stroke(box, LINE if active else EDGE)
			var text = show_value(key)
			label(box, text, 19 if tw(text, 21, SEMI) > 300 else 21, AMBER if key == "preset" else tint, SEMI)
			mark("next/" + key, box)
		icon_button("prev/" + key, "prev", Rect2(start, y + 10, 44, 51))
		icon_button("next/" + key, "next", Rect2(start + 388, y + 10, 44, 51))

func bindings():
	var keys = PREF.BINDS.keys()
	for i in keys.size():
		var col = int(i / 13)
		var x = 74 + 923 * col
		var y = 251 + (i % 13) * 51
		var key = keys[i]
		var rect = Rect2(x + 507, y + 4, 295, 43)
		var hot = mark("bind/" + key, rect)
		t(x + 8, y + 10, PREF.ACTION_NAMES[key], 20, HI if hot else PAPER, UI, 484)
		draw_rect(rect, Color("303231") if hot else Color("151919"))
		stroke(rect, AMBER if hot else EDGE)
		solid(x, y + 49, 801, 1, EDGE)
		label(rect, editing.label(key), 20, AMBER if hot else HI, MONO)
	adjust_code = "bind"

func options():
	deck(0.95)
	t(62, 122, "НАСТРОЙКИ", 39, HI, TITLE)
	var x = 530
	for j in TABS.size(): x = ping("tab/%d" % j, ["gear", "target", "rank", "map"][j], TABS[j], x, 130, 251, tab_index == j)
	solid(61, 185, 1784, 1, LINE)
	adjust_code = ""
	slider_rects.clear()
	if tab_index == 3: bindings()
	else:
		for i in 2:
			var col = COLUMNS[tab_index][i]
			var left = 62 + i * 932
			topic(left, 222, 842, col[0])
			for j in range(1, col.size()): field0(left, 278 + (j - 1) * 74, col[j])
		if tab_index == 2:
			var keys = ["music", "sounds", "wind", "ui"]
			for i in keys.size():
				var k = keys[i]
				var y = 306 + i * 76
				t(1007, y, FIELDS[k], 21, PAPER)
				var level = editing.data[k] * editing.data.master * 0.0001
				for j in 40:
					solid(1315 + 12 * j, y + 6, 8, 21, COOL if level > j * 0.025 else EDGE)
			button("preview", Rect2(1007, 666, 344, 59), "Проверить звук", 0, "rank")
	solid(957, 245 if tab_index == 3 else 221, 1, 640, EDGE)
	var help = QUESTIONS.get(adjust_code, "")
	if help == "":
		match tab_index:
			0: help = "Меняйте параметры по отдельности или выберите готовый профиль качества."
			1: help = "При включённом режиме по нажатию второе нажатие выключит действие."
			2: help = "Сигнал справа учитывает общую громкость. При сворачивании игра ставится на паузу."
	if help != "":
		glyph("info", 86, 936, 24, FAINT)
		t(118, 921, help, 21, MUTED, UI, 1709)
	bar()
	var key = key_legend(62, 1020, "Esc", "Отменить и вернуться")
	if editing.dirty: t(key + 24, 1020, "Есть несохранённые изменения", 20, YELLOW)
	button("default", Rect2(1145, 1005, 329, 60), "По умолчанию", 0)
	button("apply", Rect2(1501, 1005, 343, 60), "ПРИМЕНИТЬ", 1, "yes", editing.dirty)

func capture_key():
	popup_back(Rect2(605, 395, 710, 290))
	t(647, 433, "Назначение клавиши", 30, HI, SEMI)
	t(647, 518, PREF.ACTION_NAMES[wait_key], 24, AMBER, SEMI)
	t(647, 582, "Нажмите клавишу или Esc для отмены", 21, PAPER)
