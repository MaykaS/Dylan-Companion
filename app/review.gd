extends SceneTree
# Reproducible transparent stills from the game renderer. Run with --script res://review.gd.
const Studio = preload("res://studio.gd")
const Companion = preload("res://companion.gd")

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1440,1280)
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var studio := Studio.new()
	viewport.add_child(studio)
	studio.shadows.visible = false
	var model := Companion.new()
	viewport.add_child(model)
	model.set_process(false)
	model.player.seek(0.75,true)
	model.player.pause()
	var camera := viewport.get_camera_3d()
	var out := ProjectSettings.globalize_path("res://../.tools/")
	for shot in [
		["front",0.0,0.0,0.0],
		["three-quarter",.85,.47,.03],
		["profile",PI/2,0.0,0.0],
		["other-side",-1.28,-.37,0.0],
		["panting",.85,.47,.03],
		["legs",.66,0.0,0.0],
		["standing",.35,.755,.14],
		["reference",.0,0.0,.10],
		["portrait",.37,.13,0.0]]:
		var relaxed := 1.0
		if shot[0] in ["panting","standing"]:
			relaxed = 0.0
		elif shot[0] in ["reference","three-quarter","portrait"]:
			relaxed = Companion.SMILE
		model.set_expression(relaxed)
		var angle: float = shot[1]
		var close: bool = shot[0]=="portrait"
		var center := Vector3(0,.668,.366) if close else Vector3(0,.407,.042)
		camera.fov = 12 if close else 24
		camera.position = center+Vector3(sin(angle),.05 if close else .105,cos(angle))*(1.93 if close else 2.65)
		if shot[0]=="standing":
			center = Vector3(0,.39,.11)
			camera.fov = 41
			camera.position = center+Vector3(.47,.255,1.445)
		if shot[0]=="legs":
			center = Vector3(0,.144,.183)
			camera.fov = 15
			camera.position = center+Vector3(.97,.40,1.29)
		if shot[0]=="reference":
			center = Vector3(0,.66,.421)
			camera.fov = 22
			camera.position = center+Vector3(0,.05,.89)
		camera.look_at(center)
		model.gaze.aim = Vector2(shot[2],shot[3])
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := viewport.get_texture().get_image()
		frame.resize(720,640,Image.INTERPOLATE_LANCZOS)
		var bounds := frame.get_used_rect()
		print(shot[0]," ",bounds)
		if frame.save_png(out+shot[0]+".png") != OK or frame.get_pixel(0,0).a != 0:
			quit(1)
			return
	quit()
