extends Label
const Session = preload("res://work_session.gd")
const Item = Session.Item
const Stage = Session.Stage
const PROBE := "res://../.tools/QuietProbe.exe"
var session := Session.new()
var probe := Thread.new()
var next_check := 0
var last_tick := Time.get_ticks_msec()
var previous_status := ""
var probe_current := false
signal changed
signal status_changed(text: String)

func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_color_override("font_color", Color("#fff5de"))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#203139")
	box.set_corner_radius_all(12)
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	add_theme_stylebox_override("normal",box)
	get_viewport().size_changed.connect(resize)
	resize()

func resize() -> void:
	var width := get_viewport_rect().size.x
	add_theme_font_size_override("font_size",clampi(roundi(width*.044),10,19))
	size = Vector2(width*.94,0)
	position = Vector2(width*.03,3)

func add_controls(menu: PopupMenu, tray: bool) -> void:
	if session.stage==Stage.IDLE:
		menu.add_item("Focus for 25 min",Item.SHORT)
		menu.add_item("Focus for 50 min",Item.LONG)
	elif session.stage==Stage.DUE:
		menu.add_item("Take a %d min break" % session.break_minutes,Item.TAKE)
		menu.add_item("Remind me in 5 min",Item.LATER)
		menu.add_item("Skip this break",Item.SKIP)
	else:
		menu.add_item("Resume timer" if session.paused else "Pause timer",Item.PAUSE)
		menu.add_item("End timer",Item.CANCEL)
	menu.add_check_item("Meeting quiet",Item.MEETING)
	menu.set_item_checked(menu.item_count-1,session.manual)
	if tray:
		menu.add_check_item("Break reminders every 50 min",Item.REMIND)
		menu.set_item_checked(menu.item_count-1,session.reminders)
		menu.add_check_item("Auto quiet for meetings / full screen",Item.AUTO)
		menu.set_item_checked(menu.item_count-1,session.automatic)
		menu.set_item_disabled(menu.item_count-1,not FileAccess.file_exists(PROBE))

func select(id: int) -> void:
	session.select(id)
	if id==Item.AUTO:
		probe_current = false
		next_check = 0
	refresh()
	changed.emit()

func tick(active: bool, suspended: bool) -> void:
	var now := Time.get_ticks_msec()
	var second_changed := now/1000 != last_tick/1000
	var seconds := (now-last_tick)*.001
	last_tick = now
	var before := session.meeting
	var stage := session.stage
	if probe.is_started() and not probe.is_alive():
		var result = probe.wait_to_finish()
		if probe_current:
			session.detected = result==1
	if session.automatic and now>=next_check and not probe.is_started():
		next_check = now+10000
		probe_current = probe.start(check_windows)==OK
	if not suspended:
		session.advance(seconds,active)
	var transition := stage!=session.stage or before!=session.meeting
	if transition:
		changed.emit()
	if transition or (second_changed and session.remaining>0.):
		refresh()
	visible = not suspended and not session.meeting and session.visible_for>0.

func flash(message: String, seconds := 4.) -> void:
	session.notice = message
	session.visible_for = seconds
	refresh()

func refresh() -> void:
	text = session.notice
	visible = not session.meeting and session.visible_for>0.
	var current := session.status()
	if current!=previous_status:
		previous_status = current
		status_changed.emit(current)

func check_windows() -> int:
	return OS.execute(ProjectSettings.globalize_path(PROBE),[])

func _exit_tree() -> void:
	if probe.is_started():
		probe.wait_to_finish()
