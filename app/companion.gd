extends Node3D

const Personality = preload("res://personality.gd")
const Action = Personality.Action
var personality := Personality.new()
var stretch_time := 0.
const SMILE := .25
const MODEL = preload("res://model.tscn")
const Gaze = preload("res://gaze.gd")
enum Mood { REST, WATCH, PET }
const RestMotion = preload("res://rest_motion.gd")
const Pose = RestMotion.Pose
var rest := RestMotion.new()
const COMMANDS = ["Stand up", "Sit", "Lie down", "Curl up and sleep", "Sprawl and sleep", "Ask for belly rubs", "Roll onto back", "Walk", "Run", "Stretch"]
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
	posture = (Pose.STAND if id >= Action.WALK else id) as RestMotion.Pose
	stretch_time = 3.4 if id == Action.STRETCH else 0.
	auto_wake = 0
	idle_time = 0
	next_rest = randf_range(55,105)
	last_rub = -10.0

func routine(delta: float) -> int:
	if auto_wake > 0:
		auto_wake -= delta
		if auto_wake <= 0:
			return Action.STRETCH if posture in [Pose.CURL,Pose.SPRAWL] else Pose.STAND
	elif posture == Pose.STAND and state == Mood.REST and not settled:
		idle_time += delta
		if idle_time >= next_rest:
			return personality.choose()
	return -1

func pet(rump := false) -> void:
	personality.pet(rump)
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
		state = Mood.WATCH if target.length() < 1.5+personality.curiosity else Mood.REST
	var response := 1.0 - exp(-delta*5.0)
	var focus := Vector2(.45+.18*sin(elapsed*.81),.045*sin(elapsed*1.37))
	if state == Mood.WATCH:
		focus = Vector2(.68,.06)+target.limit_length()*Vector2(.42,.27)
	focus = focus.lerp(Vector2(.035*sin(elapsed*2.3),.05),clampf(absf(rotation.y)*1.45,0,1))
	focus.x += gaze.turn*.28
	focus = focus.lerp(Vector2(0,.24),gaze.stretch)
	gaze.clock = elapsed
	rest.advance(delta,posture,gaze)
	personality.update(delta,gaze.sleep>.8,gaze.stride*(2. if gaze.running else 1.))
	# Finish getting up before shifting weight into a long foreleg stretch.
	if stretch_time>0 and gaze.low+gaze.sit==0:
		stretch_time = maxf(0.,stretch_time-delta)
		gaze.stretch = smoothstep(0.,1.1,3.4-stretch_time)*smoothstep(0.,1.25,stretch_time)
	else:
		gaze.stretch = move_toward(gaze.stretch,0.,delta*2.)
	var belly := posture == Pose.BELLY or posture == Pose.BACK
	var calm := posture==Pose.STAND and state!=Mood.PET and gaze.stride<.05
	var expression := 1.0 if calm else 0.0
	if calm and state == Mood.WATCH:
		expression = SMILE
	if posture in [Pose.CURL,Pose.SPRAWL]:
		expression = 1.0
	elif belly:
		expression = SMILE
	set_expression(lerpf(gaze.relaxed_jaw,expression,response))
	settled = stretch_time>0 or gaze.stretch>0 or posture != Pose.STAND or gaze.low+gaze.sit>.001
	var since := elapsed-last_rub
	# One gentle reach after strokes stop. A new stroke eases the paw back.
	var request := sin(PI*clampf((since-1.18)/.88,0,1)) if belly or scratching else 0.0
	gaze.nudge = move_toward(gaze.nudge,request,delta*4.8)
	gaze.scratch = lerpf(gaze.scratch,1 if state==Mood.PET and scratching else 0,response)
	gaze.aim = gaze.aim.lerp(focus*(1.0-maxf(gaze.sleep,gaze.roll/PI)),response)
	gaze.tilt = lerpf(gaze.tilt,.23 if state==Mood.PET else 0.0,response)
	player.speed_scale = lerpf(player.speed_scale,1.6 if state==Mood.PET else 1.0-.67*gaze.sleep,response)
