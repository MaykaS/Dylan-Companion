extends Node3D

const SMILE := .25
const MODEL = preload("res://model.tscn")
const Gaze = preload("res://gaze.gd")
enum Mood { REST, WATCH, PET }
enum Pose { STAND, SIT, DOWN, CURL, SPRAWL, BELLY, BACK }
const COMMANDS = ["Stand up", "Sit", "Lie down", "Curl up and sleep", "Sprawl and sleep", "Ask for belly rubs", "Roll onto back"]
var state := Mood.REST
var posture := Pose.STAND
var remaining := 0.0
var player: AnimationPlayer
var gaze := Gaze.new()
var target := Vector2.ZERO
var elapsed := 0.0
var scratching := false
var panting_tongue: MeshInstance3D
var mouth_details: Array[MeshInstance3D] = []
var last_rub := -10.0
var settled := false
var idle_time := 0.0
var next_rest := 32.0
var auto_wake := 0.0

func _ready() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	skeleton.add_child(gaze)
	var eye_surface := ShaderMaterial.new()
	eye_surface.shader = preload("res://eye.gdshader")
	var markings := preload("res://assets/markings.png")
	eye_surface.set_shader_parameter("markings", markings)
	var surfaces: Array[ShaderMaterial] = []
	for index in 4:
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://portrait.gdshader")
		surface.set_shader_parameter("markings", markings)
		surface.set_shader_parameter("region", index)
		surfaces.append(surface)
	var fibres := ShaderMaterial.new()
	fibres.shader = preload("res://coat.gdshader")
	for part in model.find_children("*","MeshInstance3D",true,false):
		if part.name.begins_with("Brown eye"):
			part.material_override = eye_surface
		elif part.name.begins_with("Lid margin"):
			part.material_override = surfaces[3]
		elif part.name == "Dylan coat":
			part.material_override = surfaces[0]
		elif part.name == "Nose":
			part.material_override = surfaces[1]
		elif part.name.begins_with("Fold"):
			part.material_override = surfaces[2]
		elif part.name == "Guard hairs":
			part.material_override = fibres
		if part.name == "Tongue":
			panting_tongue = part
		elif (part.name.begins_with("Tongue base") or part.name.begins_with("Canine")
				or part.name.begins_with("Incisor") or part.name.begins_with("Gingiva")):
			mouth_details.append(part)
	set_expression(1.0)
	print("Clips ", player.get_animation_list(), " bones ", skeleton.get_bone_count())
	player.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	player.play("Idle")

func set_expression(relaxed: float) -> void:
	gaze.relaxed_jaw = relaxed
	var closure := maxf(gaze.sleep,relaxed)
	if panting_tongue:
		panting_tongue.visible = closure < .12
	for part in mouth_details:
		part.visible = closure < .55

func command(id: int) -> void:
	posture = id as Pose
	auto_wake = 0
	idle_time = 0
	next_rest = randf_range(46,103)
	last_rub = -10.0

func routine(delta: float) -> void:
	if auto_wake > 0:
		auto_wake -= delta
		if auto_wake <= 0:
			command(Pose.STAND)
	elif posture == Pose.STAND and state == Mood.REST:
		idle_time += delta
		if idle_time >= next_rest:
			command([Pose.SIT,Pose.DOWN,Pose.CURL,Pose.SPRAWL,Pose.BELLY].pick_random())
			auto_wake = randf_range(30,86)

func pet(rump := false) -> void:
	state = Mood.PET
	remaining = 1.8
	scratching = rump
	last_rub = elapsed
	idle_time = 0
	if player.has_animation("Pet"):
		player.play("Pet", 0.25)

func _process(delta: float) -> void:
	elapsed += delta
	remaining -= delta
	if remaining <= 0:
		if state == Mood.PET:
			player.play("Idle", 0.35)
		state = Mood.WATCH if target.length() < 2.2 else Mood.REST
	var response := 1.0 - exp(-delta*5.0)
	var focus := Vector2(.45+.18*sin(elapsed*.81),.045*sin(elapsed*1.37))
	if state == Mood.WATCH:
		focus = Vector2(.68,.06)+target.limit_length()*Vector2(.42,.27)
	focus = focus.lerp(Vector2(.035*sin(elapsed*2.3),.05),clampf(absf(rotation.y)*1.45,0,1))
	gaze.clock = elapsed
	var wants_low := posture >= Pose.DOWN
	var belly := posture == Pose.BELLY or posture == Pose.BACK
	var sleeping := posture == Pose.SPRAWL or posture == Pose.CURL
	# Unroll before rising. Settle onto the sternum before turning onto a side.
	gaze.roll = move_toward(gaze.roll,(2.88 if posture==Pose.BACK else 1.92) if belly and gaze.low>.97 and gaze.curl<.01 and gaze.sleep<.01 else 0.0,delta*2.8)
	gaze.curl = move_toward(gaze.curl,1.0 if posture==Pose.CURL and gaze.low>.91 and gaze.roll<.01 else 0.0,delta*1.4)
	gaze.sleep = move_toward(gaze.sleep,1.0 if sleeping and gaze.low>.93 and gaze.roll<.01 else 0.0,delta*1.8)
	# Relax the jaw when standing quietly. Leave the existing resting poses intact.
	var calm := posture==Pose.STAND and state!=Mood.PET and gaze.stride<.05
	var expression := 1.0 if calm else 0.0
	if calm and state == Mood.WATCH:
		expression = SMILE
	set_expression(lerpf(gaze.relaxed_jaw,expression,response))
	var upright := gaze.roll+gaze.curl+gaze.sleep<.01
	gaze.low = move_toward(gaze.low,1.0 if wants_low or not upright else 0.0,delta*1.35)
	gaze.sit = move_toward(gaze.sit,1.0-gaze.low if posture==Pose.SIT and upright else 0.0,delta*1.35)
	settled = posture != Pose.STAND or gaze.low+gaze.sit>.001
	var since := elapsed-last_rub
	gaze.nudge = sin(PI*clampf((since-1.3)/.83,0,1)) if belly or scratching else 0
	gaze.scratch = lerpf(gaze.scratch,1 if state==Mood.PET and scratching else 0,response)
	gaze.aim = gaze.aim.lerp(focus*(1.0-maxf(gaze.sleep,gaze.roll/PI)),response)
	gaze.tilt = lerpf(gaze.tilt,.23 if state==Mood.PET else 0.0,response)
	player.speed_scale = lerpf(player.speed_scale,1.6 if state==Mood.PET else 1.0-.67*gaze.sleep,response)
