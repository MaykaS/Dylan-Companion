extends Node3D

const Companion = preload("res://companion.gd")
const Studio = preload("res://studio.gd")
const FILE = "user://overlay.cfg"
var patrol = preload("res://patrol.gd").new()
var studio := Studio.new()
var dog := Companion.new()
var prefs := ConfigFile.new()
var menu := PopupMenu.new()
var icon := StatusIndicator.new()
var screen := 0
var zoom := 1.0
var dragging := false
var offset := Vector2i.ZERO
var press := Vector2i.ZERO
var sample_in := 0.0
var paused := false
var testing := false

func _ready() -> void:
	var win := get_window()
	win.transparent = true
	win.transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0,0,0,0))
	testing = "--test" in OS.get_cmdline_user_args()
	if not testing:
		prefs.load(FILE)
	screen = clampi(prefs.get_value("ui","screen",DisplayServer.get_primary_screen()),0,DisplayServer.get_screen_count()-1)
	zoom = prefs.get_value("ui","size",1.0)
	win.always_on_top = prefs.get_value("ui","top",true)
	Engine.max_fps = prefs.get_value("ui","fps",30)
	win.msaa_3d = prefs.get_value("ui","aa",Viewport.MSAA_2X)
	place()
	patrol.enabled = prefs.get_value("ui","roam",true)
	studio.shadows.visible = prefs.get_value("ui","shadow",false)
	add_child(studio)
	add_child(dog)
	menu.name = "Controls"
	add_child(menu)
	menu.id_pressed.connect(select)
	menu.prefer_native_menu = true
	rebuild()
	icon.icon = preload("res://assets/paw.svg")
	icon.tooltip = "Dylan - temporary 3D preview"
	icon.menu = ^"../Controls"
	add_child(icon)
	print("Tray ", icon.get_node(icon.menu).is_native_menu(), " transparent ", win.transparent)
	if testing:
		smoke()

func place() -> void:
	patrol.remaining = 0
	var area := DisplayServer.screen_get_usable_rect(screen)
	var factor := zoom * maxf(1.0, DisplayServer.screen_get_dpi(screen)/96.0)
	factor = minf(factor,minf(area.size.x/400.0, area.size.y/340.0))
	var win := get_window()
	win.size = Vector2i(Vector2(400,340)*factor)
	win.position = area.end - win.size - Vector2i(12,4)

func rebuild() -> void:
	menu.clear()
	menu.add_item("Resume" if paused else "Pause", 0)
	menu.add_check_item("Always on top",1)
	menu.set_item_checked(1,get_window().always_on_top)
	menu.add_item("Smaller",2)
	menu.add_item("Larger",3)
	menu.add_item("Next monitor / reset position",4)
	menu.add_item("Frame rate (%d FPS)" % Engine.max_fps,5)
	menu.add_check_item("Smooth edges",6)
	menu.set_item_checked(6,get_window().msaa_3d != Viewport.MSAA_DISABLED)
	menu.add_check_item("Walk along taskbar",8)
	menu.set_item_checked(menu.item_count-1,patrol.enabled)
	menu.add_check_item("Contact shadows",9)
	menu.set_item_checked(menu.item_count-1,studio.shadows.visible)
	menu.add_separator()
	menu.add_item("Quit Dylan",7)

func select(id: int) -> void:
	var win := get_window()
	match id:
		0:
			paused = not paused
			dog.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
		1: win.always_on_top = not win.always_on_top
		2,3:
			zoom = clampf(zoom + (0.25 if id == 3 else -0.25),0.5,2.0)
			place()
		4:
			screen = (screen+1)%DisplayServer.get_screen_count()
			place()
		5: Engine.max_fps = {15:30,30:60,60:15}.get(Engine.max_fps,30)
		6: win.msaa_3d = Viewport.MSAA_DISABLED if win.msaa_3d else Viewport.MSAA_2X
		8:
			patrol.enabled = not patrol.enabled
			patrol.stop()
			if patrol.enabled:
				place()
				patrol.delay = 0.5
		9: studio.shadows.visible = not studio.shadows.visible
		7:
			get_tree().quit()
			return
	prefs.set_value("ui","roam",patrol.enabled)
	prefs.set_value("ui","shadow",studio.shadows.visible)
	prefs.set_value("ui","size",zoom)
	prefs.set_value("ui","top",win.always_on_top)
	prefs.set_value("ui","screen",screen)
	prefs.set_value("ui","fps",Engine.max_fps)
	prefs.set_value("ui","aa",win.msaa_3d)
	if not testing:
		prefs.save(FILE)
	rebuild.call_deferred()

func _process(delta: float) -> void:
	var win := get_window()
	var mouse := DisplayServer.mouse_get_position()
	if dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		dragging = false
	if dragging:
		win.position = mouse-offset
		return
	if not paused and DisplayServer.get_name()!="headless":
		screen = clampi(screen,0,DisplayServer.get_screen_count()-1)
		patrol.advance(delta,win,DisplayServer.screen_get_usable_rect(screen))
		dog.rotation.y = patrol.heading
		dog.gaze.phase = patrol.phase
		dog.gaze.stride = patrol.weight
		studio.shadows.rotation.y = patrol.heading
	var local := mouse-win.position
	dog.target = Vector2(local)/Vector2(win.size)*2.0-Vector2.ONE
	sample_in -= delta
	if sample_in > 0 or DisplayServer.get_name()=="headless":
		return
	sample_in = 0.05
	var hit := false
	if Rect2i(Vector2i.ZERO,win.size).has_point(local):
		var frame := win.get_texture().get_image()
		if frame and Rect2i(Vector2i.ZERO,frame.get_size()).has_point(local):
			hit = solid(frame,local)
	if win.mouse_passthrough == hit:
		win.mouse_passthrough = not hit

func solid(frame: Image, pixel: Vector2i) -> bool:
	return frame.get_pixelv(pixel).a > 0.8

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse := DisplayServer.mouse_get_position()
		if event.pressed:
			patrol.stop()
			press = mouse
			offset = mouse-get_window().position
		elif dragging:
			if press.distance_to(mouse)<6 and not paused:
				dog.pet()
			else:
				patrol.enabled = false
				rebuild.call_deferred()
			var current := get_window().current_screen
			if current != screen:
				screen = current
				place()
		dragging = event.pressed
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()

func smoke() -> void:
	await get_tree().create_timer(0.8).timeout
	assert(dog.player.is_playing() and dog.player.current_animation_position > 0.0)
	var rig := dog.gaze.get_skeleton()
	var tail := rig.find_bone("Tail")
	if tail >= 0:
		var before := rig.get_bone_pose_rotation(tail)
		await get_tree().create_timer(0.16).timeout
		assert(not before.is_equal_approx(rig.get_bone_pose_rotation(tail)))
	assert(dog.gaze.get_skeleton().find_bone("Head") >= 0)
	dog.pet()
	assert(dog.state == Companion.Mood.PET)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var frame := get_window().get_texture().get_image()
		frame.save_png(ProjectSettings.globalize_path("res://").path_join("../.tools/test.png"))
		print("Bounds ",frame.get_used_rect()," corner ",frame.get_pixel(0,0))
		assert(frame.get_pixel(0,0).a == 0 and frame.get_used_rect().size.y > frame.get_height()/2)
		assert(not solid(frame,Vector2i.ZERO) and solid(frame,frame.get_size()/2))
		assert(menu.is_native_menu() and get_window().transparent)
		await check_compositor()
		select(1)
		assert(not get_window().always_on_top)
		select(1)
		select(5)
		assert(Engine.max_fps == 60)
		select(2)
		assert(zoom == 0.75)
		select(0)
		assert(paused)
		select(0)
		select(8)
		assert(not patrol.enabled)
		select(8)
		patrol.delay = 0
		select(9)
		assert(studio.shadows.visible)
	await get_tree().create_timer(2.0).timeout
	assert(dog.state != Companion.Mood.PET)
	if DisplayServer.get_name() != "headless" and DisplayServer.screen_get_usable_rect(screen).size.x > get_window().size.x:
		assert(patrol.phase > 0.0 and patrol.weight > 0.0)
		await RenderingServer.frame_post_draw
		var walk := get_window().get_texture().get_image()
		walk.save_png(ProjectSettings.globalize_path("res://").path_join("../.tools/walk.png"))
	print("PASS preview")
	get_tree().quit()




# Test Windows composition, independently of the viewport texture alpha.
func check_compositor() -> void:
	var win := get_window()
	win.gui_embed_subwindows = false
	var card := Window.new()
	card.visible = false
	card.force_native = true
	card.always_on_top = true
	card.borderless = true
	card.size = win.size
	card.position = win.position
	var fill := ColorRect.new()
	fill.size = card.size
	card.add_child(fill)
	add_child(card)
	card.show()
	win.always_on_top = false
	win.always_on_top = true
	win.grab_focus()
	card.position = win.position
	for color in [Color("#2966dc"),Color("#ce4758")]:
		fill.color = color
		await get_tree().create_timer(0.45).timeout
		var sample := DisplayServer.screen_get_pixel(win.position+Vector2i(18,18))
		var center := DisplayServer.screen_get_pixel(win.position+win.size/2)
		print("Windows composition ",sample," expected ",color," body ",center)
		assert(absf(sample.r-color.r)<0.07 and absf(sample.b-color.b)<0.07)
		assert(absf(center.g-color.g)>0.1 or absf(center.b-color.b)>0.1)
	card.queue_free()


