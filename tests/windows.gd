extends SceneTree
const Desktop = preload("res://desktop.gd")
const Perch = preload("res://window_perch.gd")

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var desktop := Desktop.new()
	root.add_child(desktop)
	desktop.testing = true
	desktop.patrol.enabled = false
	desktop.work.session.automatic = false
	desktop.work.session.reminders = false
	desktop.dog.habits.manual_quiet = false
	desktop.screen = DisplayServer.get_primary_screen()
	desktop.zoom = .5
	desktop.place()
	var area := DisplayServer.screen_get_usable_rect(desktop.screen)
	var origin := root.position
	var helper := OS.execute_with_pipe(ProjectSettings.globalize_path("res://../.tools/WindowFixture.exe"),[],false)
	var io: FileAccess = helper.stdio
	for i in 60:
		await create_timer(.05).timeout
		if io.get_buffer(128).get_string_from_ascii().contains("ready"):
			break
	var perch := desktop.perch
	perch.attach(area.position+Vector2i(150,area.size.y/2+80),origin,helper.pid)
	desktop.dog.command(Desktop.Companion.Pose.SIT)
	await create_timer(1.3).timeout
	print("Attached ",perch.border," ",root.position)
	assert(perch.active and perch.border.has_area() and root.position.y<perch.border.position.y)
	var x := root.position.x
	desktop.menu.id_pressed.emit(Perch.Item.NUDGE)
	io.store_line("move")
	await create_timer(.6).timeout
	assert(root.position.x==x+30 and perch.push==0.)
	io.store_line("unchanged")
	await create_timer(.2).timeout
	assert(io.get_buffer(128).get_string_from_ascii().strip_edges()=="ok")
	desktop.menu.id_pressed.emit(Perch.Item.NUDGE)
	await create_timer(1.).timeout
	io.store_line("verify")
	await create_timer(.3).timeout
	var result := io.get_buffer(128).get_string_from_ascii().strip_edges()
	print("Nudge ",result)
	assert(result=="ok")
	desktop.actions.id_pressed.emit(Perch.Item.WALK)
	await create_timer(2.6).timeout
	print("Walk ",root.position)
	assert(root.position.x>x+30 and root.position.x+root.size.x<=perch.border.end.x)
	for i in 80:
		if not perch.walking:
			break
		await create_timer(.1).timeout
	assert(not perch.walking and desktop.dog.posture==Desktop.Companion.Pose.SIT)
	desktop.menu.id_pressed.emit(Desktop.WorkControls.Item.SHORT)
	desktop.menu.id_pressed.emit(Perch.Item.NUDGE)
	assert(perch.push==0. and not perch.walking)
	io.store_line("min")
	await create_timer(.6).timeout
	assert(not perch.active and root.position==origin)
	io.store_line("restore")
	await create_timer(.5).timeout
	perch.attach(area.position+Vector2i(150,area.size.y/2+80),origin,helper.pid)
	await create_timer(.6).timeout
	assert(perch.border.has_area())
	io.store_line("max")
	await create_timer(.6).timeout
	assert(not perch.active and root.position==origin)
	io.store_line("quit")
	print("PASS window perch, follow, nudge, walk, focus, minimize and maximize")
	quit()
