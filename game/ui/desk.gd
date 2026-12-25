extends "res://ui/options.gd"

func present(next, raid):
	if next == "settings" and page != "settings": options_open()
	if page == "settings" and next != "settings":
		opts_after()
		if app.audio: app.audio.configure(cfg.data)
	super(next, raid)
	reset_locker()
	panning = false
	if next == "result": pin = null
	if next == "plan":
		if p.in_raid: spawn_index = r.start_index
		guard_chart()
	if next == "result":
		result_group = 0 if p.last_result.get("success", false) else 2
		result_scroll = 0

func animate(dt):
	super(dt)
	if visible and page in ["inventory", "market", "journal"]: locker_animate(dt)

func _draw():
	if page == "" or not visible: return
	zones.clear()
	ui_interactive = modal == "" and info_item.is_empty() and not dragging
	match page:
		"home": home_draw()
		"inventory": locker()
		"plan": plan()
		"journal": journal()
		"settings": options()
		"market": vendor()
		"load": loading()
		"pause": paused()
		"result": results()
	if page in ["home", "inventory", "journal", "market", "plan", "settings"]: social_bar()
	if page in ["inventory", "market"] and modal == "": overlay_inventory()
	if wait_key != "": capture_key()
	if modal != "":
		ui_interactive = true
		dialog()
	if not toast_list.is_empty(): tips()
	if since < 0.16 and page != "load":
		draw_rect(viewport_box, shade(INK, 0.54 * (1.0 - smoothstep(0.0, 0.16, since))))
	var over = hover_at(ptr)
	if hovered != over:
		hovered = over
		htime = 0.0

func control(ev):
	if wait_key != "":
		if ev is InputEventKey and ev.pressed and not ev.echo: rebind(app.event_code(ev))
		return
	if ev is InputEventMouse:
		old_ptr = ptr
		ptr = viewport_point(ev)
		queue_redraw()
		var hit = hover_at(ptr)
		if hovered != hit:
			hovered = hit
			htime = 0.0
			if hit != "" and not held_mouse: tap("hover", 0.16)
	if exhibit and page == "home" and modal == "":
		if rotating and ev is InputEventMouseMotion:
			exhibit.goal -= (ptr.x - old_ptr.x) * .008
			return
		if ev is InputEventMouseButton:
			if ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed and rotating:
				rotating = false
				return
			if ev.pressed and ROTATE_AREA.has_point(ptr):
				if ev.button_index == MOUSE_BUTTON_LEFT: rotating = true
				elif ev.button_index == MOUSE_BUTTON_RIGHT:
					exhibit.goal = .53
					exhibit.zoom = .0
				elif ev.button_index == MOUSE_BUTTON_WHEEL_UP: exhibit.zoom = minf(1.,exhibit.zoom+.25)
				elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN: exhibit.zoom = maxf(.0,exhibit.zoom-.25)
				return
	if ev is InputEventMouseMotion:
		if held_mouse and panning: pan_chart()
		if slider != "": slide()
		if held_mouse and page == "inventory": move_held()
		if drag_bar and page == "market": move_held()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var code = app.event_code(ev)
		var action = app.action_for(code)
		if modal != "":
			if code == KEY_ESCAPE or (modal == "tutorial" and code == KEY_ENTER): dismiss()
			return
		if page in ["inventory", "market"]:
			if code == KEY_R:
				spin()
				return
			if code == KEY_ESCAPE and not hand.is_empty():
				clear_grip()
				queue_redraw()
				return
			if action == "interact" and page == "inventory" and p.in_raid and not p.active.is_empty() and info_item.is_empty():
				take_everything()
				return
			if code == KEY_ESCAPE and not info_item.is_empty():
				cancel_info()
				return
		if code == KEY_ESCAPE:
			app.back()
			return
		if code == KEY_F1: ask("tutorial")
		if code == KEY_ENTER and page == "plan" and not p.in_raid: chart_key("entry", "")
		if page in ["settings", "pause"]: return
		var ids = {"inventory": "inventory", "map": "plan", "objectives": "journal"}
		if ids.has(action):
			if page == ids[action]: app.back()
			else: nav(ids[action])
		elif code == KEY_ENTER and page == "home": nav("plan")
		return
	if ev is InputEventMouseButton:
		if ev.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			if ev.pressed:
				var d = 1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
				if modal != "" or not info_item.is_empty(): return
				if page == "settings" and hovered.get_slice("/", 0) in ["prev", "next", "slide"]: change_value(hovered.get_slice("/", 1), - d)
				if page == "result": result_scroll += d
				if page == "plan" and MAP_RECT.has_point(ptr): zoom_chart(d, ptr)
				if page in ["market", "inventory"]:
					if ptr.x > 1190 and (not p.in_raid or not p.active.is_empty()): scroll_stash(d)
					elif page == "market": shop_scroll += d
			return
		if ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
			if modal != "": dismiss()
			elif page == "plan" and MAP_RECT.has_point(ptr):
				map_mark(null)
				panning = false
				held_mouse = false
			elif not info_item.is_empty(): cancel_info()
			elif not hand.is_empty(): clear_grip()
			elif hovered.begins_with("item/"): open_info(p.by_id(int(hovered.get_slice("/", 1))))
			return
		if ev.button_index != MOUSE_BUTTON_LEFT: return
		if ev.pressed:
			if not info_item.is_empty():
				if ev.double_click and ptr.distance_to(pick_pos) < 14.0:
					quick_click(info_item, ev)
					return
				if hovered == "":
					cancel_info()
					return
			held_mouse = true
			pressed = hovered
			if page == "plan" and hovered == "chart":
				panning = true
				pan_from = ptr
				pan_origin = chart_focus
				pan_distance = 0.0
			if page == "settings" and hovered.begins_with("slide/"):
				slider = hovered.get_slice("/", 1)
				slide()
			if hovered == "scroller": begin_bar()
			elif hovered.begins_with("item/"):
				var item = p.by_id(int(hovered.get_slice("/", 1)))
				quick_click(item, ev)
			return
		held_mouse = false
		if slider != "":
			slide()
			slider = ""
			pressed = ""
			tap()
			return
		if panning:
			panning = false
			if pan_distance < 6.0 and MAP_RECT.has_point(ptr): map_mark(from_screen(ptr))
			pressed = ""
			return
		if not hand.is_empty():
			release_item()
			pressed = ""
			return
		if drag_bar:
			drag_bar = false
			pressed = ""
			return
		var cmd = pressed
		pressed = ""
		if cmd == hovered and cmd != "" and not cmd.begins_with("item/"):
			tap()
			activate(cmd)

func dismiss():
	pressed = ""
	held_mouse = false
	modal = ""
	zones.clear()
	queue_redraw()

func activate(cmd):
	var kind = cmd.get_slice("/", 0)
	var key = cmd.get_slice("/", 1)
	match kind:
		"nav":
			if key == "settings" and page == "settings": app.back()
			else: nav(key)
		"quit", "retreat", "tutorial": ask(kind)
		"resume": nav("game")
		"back": app.back()
		"group":
			result_group = int(key)
			result_scroll = 0
		"modal_no": dismiss()
		"modal_yes":
			var m = modal
			dismiss()
			if m == "quit": app.close_app()
			if m == "retreat": app.abandon()
			if m == "discard":
				var it = p.by_id(context_ref)
				if not it.is_empty(): confirm(p.discard(it), "Предмет удалён")
		_:
			if page in ["plan", "journal"]: chart_key(kind, key)
			elif page == "settings": option_command(kind, key)
			else: gear_command(kind, key, cmd)
	queue_redraw()
