extends Node3D

const Companion = preload("res://companion.gd")
const Studio = preload("res://studio.gd")
const WorkControls = preload("res://work_controls.gd")
const Perch = preload("res://window_perch.gd")
var perch := Perch.new()
const Battery = preload("res://battery.gd")
var battery := Battery.new()
var work := WorkControls.new()
var in_meeting := false
const FILE = "user://overlay.cfg"
var patrol = preload("res://patrol.gd").new()
var studio := Studio.new()
var dog := Companion.new()
var prefs := ConfigFile.new()
var menu := PopupMenu.new()
var icon := StatusIndicator.new()
var screen := 0
var zoom := 0.75
var actions := PopupMenu.new()
var stroke := 0.0
var last_mouse := Vector2i.ZERO
var dragging := false
var offset := Vector2i.ZERO
var press := Vector2i.ZERO
var sample_in := 0.0
var nearby := false
var presentation := 0.
var check_time := 0.
var paused := false
var testing := false
var testing_failed := false

func _ready() -> void:
	var win := get_window()
	win.transparent = true
	win.transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0,0,0,0))
	testing = "--test" in OS.get_cmdline_user_args()
	if not testing:
		prefs.load(FILE)
		work.session.reminders = prefs.get_value("work","reminders",false)
		work.session.automatic = prefs.get_value("work","auto",false) and FileAccess.file_exists(WorkControls.PROBE)
		dog.personality.configure(prefs)
		dog.habits.load_memory()
		dog.habits.manual_quiet = prefs.get_value("ui","quiet",false)
	screen = clampi(prefs.get_value("ui","screen",DisplayServer.get_primary_screen()),0,DisplayServer.get_screen_count()-1)
	zoom = prefs.get_value("ui","size",0.75)
	win.always_on_top = prefs.get_value("ui","top",true)
	Engine.max_fps = prefs.get_value("ui","fps",30)
	win.msaa_3d = prefs.get_value("ui","aa",Viewport.MSAA_2X)
	place()
	patrol.enabled = prefs.get_value("ui","roam",true)
	studio.shadows.visible = prefs.get_value("ui","shadow",false)
	add_child(studio)
	add_child(dog)
	add_child(work)
	add_child(battery)
	battery.enabled = battery_available() and prefs.get_value("work","battery",true)
	work.changed.connect(sync_work)
	work.status_changed.connect(func(value: String): icon.tooltip = value)
	actions.name = "Actions"
	add_child(actions)
	actions.prefer_native_menu = true
	actions.id_pressed.connect(command)
	menu.name = "Controls"
	add_child(menu)
	menu.id_pressed.connect(select)
	menu.prefer_native_menu = true
	rebuild()
	icon.icon = preload("res://assets/paw.svg")
	work.refresh()
	icon.menu = ^"../Controls"
	add_child(icon)
	print("Tray ", icon.get_node(icon.menu).is_native_menu(), " transparent ", win.transparent)
	if testing:
		smoke()

func place() -> void:
	leave_window()
	patrol.stop()
	var area := DisplayServer.screen_get_usable_rect(screen)
	var factor := zoom * maxf(1.0, DisplayServer.screen_get_dpi(screen)/96.0)
	factor = minf(factor,minf(area.size.x/400.0, area.size.y/340.0))
	var win := get_window()
	win.size = Vector2i(Vector2(400,340)*factor)
	win.position = area.end - win.size - Vector2i(12,4)

func battery_available() -> bool:
	return FileAccess.file_exists(Battery.PROBE)

func rebuild() -> void:
	actions.clear()
	for id in Companion.COMMANDS.size():
		actions.add_item(Companion.COMMANDS[id],id)
	actions.add_separator()
	perch.add_menu(actions)
	work.add_controls(actions,false)
	menu.clear()
	work.add_controls(menu,true)
	perch.add_menu(menu)
	menu.add_check_item("Battery icons",11)
	menu.set_item_checked(menu.item_count-1,battery.enabled)
	menu.set_item_disabled(menu.item_count-1,not battery_available())
	menu.add_separator()
	menu.add_item("Resume" if paused else "Pause", 0)
	menu.add_check_item("Always on top",1)
	menu.set_item_checked(1,get_window().always_on_top)
	menu.add_check_item("Quiet while working",10)
	menu.set_item_checked(menu.item_count-1,dog.habits.manual_quiet)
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

func sync_work() -> void:
	var session := work.session
	if session.calm:
		cancel_play()
		patrol.stop()
		nearby = false
		dog.habits.welcome = 0.
		if dog.auto_wake>0 and dog.posture==Companion.Pose.BELLY:
			dog.command(Companion.Pose.DOWN)
			dog.auto_wake = 60.
	if session.meeting!=in_meeting:
		in_meeting = session.meeting
		dragging = false
		stroke = 0.
		dog.process_mode = Node.PROCESS_MODE_DISABLED if paused or in_meeting else Node.PROCESS_MODE_INHERIT
	rebuild.call_deferred()

func leave_window(restore := true) -> void:
	perch.countdown = 0.
	if not perch.active:
		return
	perch.detach()
	patrol.stop()
	if restore:
		get_window().position = perch.home
	dog.command(Companion.Pose.STAND)
	rebuild.call_deferred()

func cancel_play() -> void:
	perch.countdown = 0.
	perch.push = 0.
	if perch.walking:
		perch.walking = false
		patrol.stop()
		dog.command(Companion.Pose.SIT)

func window_action(id: int) -> void:
	if id==Perch.Item.LEAVE:
		leave_window()
		return
	if paused or in_meeting:
		return
	if id==Perch.Item.PICK:
		patrol.stop()
		nearby = false
		perch.countdown = 3.
		work.flash("Point at a window for 3 seconds",3.)
		return
	if not perch.border.has_area() or perch.walking or perch.push>0.:
		return
	if work.session.calm or dog.habits.quiet or dog.habits.manual_quiet:
		work.flash("Quiet mode is on")
		return
	if id==Perch.Item.WALK:
		if perch.border.size.x < get_window().size.x+48:
			work.flash("Window too narrow for a walk")
			return
		perch.walking = true
		dog.command(Companion.Pose.STAND)
		patrol.request(false)
	elif id==Perch.Item.NUDGE:
		dog.paw_time = 1.1
		perch.request_nudge()

func track_window(dt: float, mouse: Vector2i, area: Rect2i) -> void:
	var win := get_window()
	if perch.countdown>0.:
		perch.countdown = maxf(0.,perch.countdown-dt)
		if perch.countdown==0.:
			perch.attach(mouse,win.position)
			if perch.active:
				dog.command(Companion.Pose.SIT)
				rebuild.call_deferred()
	if perch.active:
		if work.session.calm or dog.habits.quiet:
			cancel_play()
		if not perch.follow(dt,win,area,patrol):
			leave_window()
		elif perch.walking and not patrol.pending and patrol.remaining<=0. and patrol.turn==0.:
			cancel_play()
	if perch.message:
		work.flash(perch.message)
		perch.message = ""

func command(id: int) -> void:
	if id>=Perch.Item.PICK:
		window_action(id)
		return
	if id>=WorkControls.Item.SHORT:
		select(id)
		return
	if in_meeting:
		return
	if paused:
		select(0)
	leave_window()
	patrol.stop()
	dog.command(id)
	nearby = id==Companion.Action.NEAR
	if nearby:
		# Move beside the cursor horizontally without covering its target.
		var win := get_window()
		var area := DisplayServer.screen_get_usable_rect(screen)
		var mouse := DisplayServer.mouse_get_position()
		var goal := win.position.x
		if area.has_point(mouse):
			var offset_x := -win.size.x-24 if mouse.x>area.get_center().x else 24
			goal = clampi(mouse.x+offset_x,area.position.x,area.end.x-win.size.x)
		patrol.request(false,goal)
	if id in [Companion.Action.WALK,Companion.Action.RUN]:
		patrol.request(id == Companion.Action.RUN)

func select(id: int) -> void:
	if id>=Perch.Item.PICK:
		window_action(id)
		return
	var win := get_window()
	if id>=WorkControls.Item.SHORT:
		work.select(id)
		prefs.set_value("work","reminders",work.session.reminders)
		prefs.set_value("work","auto",work.session.automatic)
		if not testing:
			prefs.save(FILE)
		return
	match id:
		0:
			cancel_play()
			paused = not paused
			dog.process_mode = Node.PROCESS_MODE_DISABLED if paused or in_meeting else Node.PROCESS_MODE_INHERIT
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
			leave_window()
			patrol.enabled = not patrol.enabled
			patrol.stop()
			if patrol.enabled and not work.session.calm:
				dog.command(0)
				place()
				patrol.request(false)
		11:
			battery.enabled = not battery.enabled
			prefs.set_value("work","battery",battery.enabled)
		10:
			dog.habits.manual_quiet = not dog.habits.manual_quiet
			if dog.habits.manual_quiet:
				cancel_play()
				patrol.stop()
				nearby = false
		9: studio.shadows.visible = not studio.shadows.visible
		7:
			get_tree().quit()
			return
	prefs.set_value("ui","quiet",dog.habits.manual_quiet)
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

func _exit_tree() -> void:
	perch.detach()
	if not testing:
		dog.habits.save_memory()

func power_cue(cue: int) -> void:
	battery.display(cue)
	# A battery cue must never wake Dylan, cancel a pose or move the overlay.
	if work.session.calm or dog.habits.quiet or dog.settled or patrol.remaining>0:
		return
	if cue<=Battery.Cue.CRITICAL:
		dog.paw_time = 1.1
	elif not dog.personality.night:
		dog.habits.welcome = 3.

func observe_activity(delta: float, moved: bool) -> void:
	check_time -= delta
	if check_time<=0.:
		var hour := int(Time.get_time_dict_from_system().hour)
		dog.personality.night = hour>=22 or hour<7
		dog.habits.save_memory()
		check_time = 30.
	dog.habits.observe(delta,moved,work.session.calm)

func _process(delta: float) -> void:
	var win := get_window()
	var mouse := DisplayServer.mouse_get_position()
	work.tick(dog.habits.still<90.,paused)
	if not testing:
		var cue := battery.tick(delta,paused or in_meeting or work.visible or dragging)
		if cue!=Battery.Cue.NONE:
			power_cue(cue)
	if in_meeting:
		win.mouse_passthrough = true
		return
	if dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		dragging = false
	if dragging:
		if press.distance_to(mouse)>=6:
			leave_window(false)
		if not perch.active:
			win.position = mouse-offset
		return
	if not paused and DisplayServer.get_name()!="headless":
		screen = clampi(screen,0,DisplayServer.get_screen_count()-1)
		if not testing:
			observe_activity(delta,mouse!=last_mouse)
		var area := DisplayServer.screen_get_usable_rect(screen)
		track_window(delta,mouse,area)
		if nearby and not patrol.pending and patrol.remaining<=0 and patrol.turn==0:
			command(Companion.Pose.DOWN)
			dog.auto_wake = 50.
		if patrol.enabled and not testing and not perch.active and perch.countdown<=0 and not patrol.pending and patrol.remaining<=0:
			var choice := dog.routine(delta)
			if choice >= 0:
				command(choice)
				if dog.posture != Companion.Pose.STAND:
					dog.auto_wake = dog.personality.duration(choice)
		patrol.advance(delta,win,perch.border if perch.active else area,not dog.settled)
		dog.gaze.running = patrol.running
		dog.gaze.turn = patrol.pivot*patrol.direction
		studio.contacts.visible = not dog.settled
		dog.position.y = dog.gaze.low*.038
		var inviting: bool = dog.habits.present>0 and not dog.settled and patrol.remaining<=0
		presentation = move_toward(presentation,float(inviting),delta*.85)
		dog.rotation.y = patrol.heading-1.86*smoothstep(0.,1.,presentation)
		dog.gaze.phase = patrol.phase
		dog.gaze.stride = patrol.weight
		studio.shadows.rotation.y = dog.rotation.y
	var local := mouse-win.position
	dog.target = Vector2(local)/Vector2(win.size)*2.0-Vector2.ONE
	sample_in -= delta
	if sample_in > 0 or DisplayServer.get_name()=="headless":
		return
	sample_in = 0.05
	var hit := false
	if Rect2i(Vector2i.ZERO,win.size).has_point(local):
		var frame := win.get_texture().get_image()
		if (work.visible and work.get_rect().has_point(Vector2(local))) or (
				battery.visible and battery.get_global_rect().has_point(Vector2(local))):
			frame = null
		if frame and Rect2i(Vector2i.ZERO,frame.get_size()).has_point(local):
			hit = solid(frame,local)
	if hit and not paused and not actions.visible and not testing:
		var distance := mouse.distance_to(last_mouse)
		if distance < win.size.x*.23:
			stroke += distance
		if stroke > win.size.x*.14:
			nearby = false
			patrol.stop()
			dog.pet(on_rump(local))
			stroke = 0
	else:
		stroke = 0
	last_mouse = mouse
	if win.mouse_passthrough == hit:
		win.mouse_passthrough = not hit

func solid(frame: Image, pixel: Vector2i) -> bool:
	return frame.get_pixelv(pixel).a > 0.8

func on_rump(pixel: Vector2i) -> bool:
	var rig := dog.gaze.get_skeleton()
	var idx := rig.find_bone("Pelvis")
	if idx < 0 or dog.gaze.roll>0.3:
		return false
	var pos := rig.to_global(dog.gaze.rump_center)
	var center := get_viewport().get_camera_3d().unproject_position(pos)
	return center.distance_to(Vector2(pixel)) < get_window().size.y*.155

func _input(event: InputEvent) -> void:
	if in_meeting:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		nearby = false
		cancel_play()
		patrol.stop()
		actions.position = DisplayServer.mouse_get_position()
		actions.popup()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse := DisplayServer.mouse_get_position()
		if event.pressed:
			nearby = false
			patrol.stop()
			press = mouse
			offset = mouse-get_window().position
		elif dragging:
			if press.distance_to(mouse)<6 and not paused:
				dog.pet(on_rump(mouse-get_window().position))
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
		await check_work()
		select(1)
		assert(not get_window().always_on_top)
		select(1)
		select(5)
		assert(Engine.max_fps == 60)
		select(2)
		assert(zoom == 0.5)
		select(0)
		assert(paused)
		select(0)
		select(8)
		assert(not patrol.enabled)
		select(8)
		select(9)
		assert(studio.shadows.visible)
	await get_tree().create_timer(2.0).timeout
	assert(dog.state != Companion.Mood.PET)
	if DisplayServer.get_name() != "headless" and DisplayServer.screen_get_usable_rect(screen).size.x > get_window().size.x:
		assert(patrol.phase > 0.0 and patrol.weight > 0.0)
		await RenderingServer.frame_post_draw
		var walk := get_window().get_texture().get_image()
		walk.save_png(ProjectSettings.globalize_path("res://").path_join("../.tools/walk.png"))
	if DisplayServer.get_name() != "headless":
		if not testing_failed:
			await check_movement()
			if not testing_failed:
				await check_poses()
	if not testing_failed:
		print("PASS preview")
	get_tree().quit()




# Test Windows composition, independently of the viewport texture alpha.
func check_compositor() -> void:
	testing_failed = true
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
	testing_failed = false




func check_work() -> void:
	actions.id_pressed.emit(WorkControls.Item.SHORT)
	await get_tree().process_frame
	assert(work.session.calm and work.visible and patrol.remaining==0.)
	work.session.remaining = .1
	menu.id_pressed.emit(WorkControls.Item.MEETING)
	await get_tree().create_timer(.25).timeout
	assert(in_meeting and not work.visible and work.session.remaining==.1)
	assert(get_window().mouse_passthrough and not dog.can_process())
	menu.id_pressed.emit(WorkControls.Item.MEETING)
	await get_tree().create_timer(.3).timeout
	assert(work.session.stage==WorkControls.Stage.DUE and work.visible and dog.can_process())
	await RenderingServer.frame_post_draw
	get_window().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/break.png"))
	menu.id_pressed.emit(WorkControls.Item.SKIP)
	await get_tree().process_frame
	assert(not work.session.calm and not work.visible)
	power_cue(Battery.Cue.LOW)
	await get_tree().create_timer(.54).timeout
	assert(battery.visible and dog.gaze.nudge>.8)
	await RenderingServer.frame_post_draw
	get_window().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/low-power.png"))
	battery.tick(.1,true)
	print("PASS work controls")

func check_movement() -> void:
	testing_failed = true
	patrol.enabled = false
	var win := get_window()
	var area := DisplayServer.screen_get_usable_rect(screen)
	if area.size.x > win.size.x:
		place()
		actions.id_pressed.emit(Companion.Action.RUN)
		await get_tree().create_timer(1.05).timeout
		assert(patrol.running and patrol.weight>.5 and area.encloses(Rect2i(win.position,win.size)))
		await RenderingServer.frame_post_draw
		win.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/run.png"))
	actions.id_pressed.emit(Companion.Action.STRETCH)
	await get_tree().create_timer(1.65).timeout
	assert(dog.gaze.stretch>.98 and patrol.remaining==0.)
	await RenderingServer.frame_post_draw
	win.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/stretch.png"))
	await get_tree().create_timer(2.).timeout
	assert(dog.gaze.stretch==0.)
	testing_failed = false

func check_poses() -> void:
	testing_failed = true
	select(3)
	select(3)
	Engine.max_fps = 30
	patrol.enabled = false
	for id in [4,3,2,5,6,1,0]:
		actions.id_pressed.emit(id)
		await get_tree().create_timer(2.6).timeout
		assert(dog.posture==id)
		assert(dog.gaze.sit+dog.gaze.low<=1.001)
		if id==3 or id==4:
			assert(dog.gaze.sleep>.99 and dog.mouth_details.size()>=1)
		if id==6:
			assert(dog.gaze.roll>2.8)
		await RenderingServer.frame_post_draw
		var frame := get_window().get_texture().get_image()
		var bounds := frame.get_used_rect()
		print(Companion.COMMANDS[id]," ",bounds)
		frame.save_png(ProjectSettings.globalize_path("res://").path_join("../.tools/pose%d.png"%id))
		assert(bounds.size.x>frame.get_width()*.2 and bounds.position.y>0 and bounds.end.y<frame.get_height())
		if id==5:
			dog.pet()
			var peak := 0.0
			var start := dog.elapsed
			while dog.elapsed-start<2.3:
				await get_tree().process_frame
				peak = maxf(peak,dog.gaze.nudge)
			print("Nudge peak ",peak)
			assert(peak>.75 and dog.gaze.nudge<.05)

	dog.pet(true)
	await get_tree().create_timer(.5).timeout
	assert(dog.gaze.scratch>.8)
	testing_failed = false
