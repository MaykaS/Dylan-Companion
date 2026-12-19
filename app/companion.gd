extends Node3D

const Personality = preload("res://personality.gd")
const Action = Personality.Action
var habits := preload("res://habits.gd").new()
var lingered := false
var personality := Personality.new()
var stretch_time := 0.
const SMILE := .25
const MODEL = preload("res://model.tscn")
const Gaze = preload("res://gaze.gd")
enum Mood { REST, WATCH, PET }
const RestMotion = preload("res://rest_motion.gd")
const Pose = RestMotion.Pose
var rest := RestMotion.new()
const COMMANDS = ["Stand up", "Sit", "Lie down", "Curl up and sleep", "Sprawl and sleep", "Ask for belly rubs", "Roll onto back", "Walk", "Run", "Stretch",
	"Sniff around", "Bring a ball", "Settle nearby", "Shake off", "Yawn"]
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
	gaze.attach_ball(skeleton)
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
	var waking := habits.asleep>2.
	habits.present = 0.
	habits.offer = 12. if id==Action.TOY else 0.
	habits.sniff = 4. if id==Action.SNIFF else 0.
	habits.yawn = 1.8 if id in [Pose.CURL,Pose.SPRAWL,Action.YAWN] or waking else 0.
	habits.shake = 1.6 if id==Action.SHAKE else 0.
	lingered = false
	posture = (Pose.STAND if id >= Action.WALK else id) as RestMotion.Pose
	stretch_time = 3.4 if id == Action.STRETCH else 0.
	auto_wake = 0
	idle_time = 0
	next_rest = randf_range(55,105)
	last_rub = -10.0

func routine(delta: float) -> int:
	if habits.guard and posture==Pose.STAND and not settled and state==Mood.REST:
		habits.guard = false
		return Pose.SIT
	if auto_wake > 0:
		auto_wake -= delta
		if auto_wake <= 0:
			# Only unsolicited naps can linger. A user command always wins.
			if posture in [Pose.CURL,Pose.SPRAWL]:
				if not lingered and personality.rng.randf()<personality.stubbornness:
					lingered = true
					auto_wake = 25.
					return -1
				return Action.STRETCH
			return Action.SHAKE if posture==Pose.DOWN and not habits.quiet and not personality.night else Pose.STAND
	elif posture == Pose.STAND and state == Mood.REST and not settled:
		idle_time += delta
		if idle_time >= next_rest:
			return personality.choose(habits.quiet,habits.preference("belly"))
	return -1

func pet(rump := false) -> void:
	var belly := posture in [Pose.BELLY,Pose.BACK]
	habits.touch(elapsed,"belly" if belly else ("rump" if rump else "body"),target.x,posture==Pose.STAND)
	if auto_wake>0 and belly:
		auto_wake = maxf(auto_wake,5.)
	gaze.paw_side = int(target.x>=0)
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
	habits.advance(delta,gaze.sleep>.95,gaze.low+gaze.sit<.05)
	# Let the yawn finish before folding into a nap.
	var dozing := posture in [Pose.CURL,Pose.SPRAWL]
	rest.advance(delta,Pose.DOWN if dozing and habits.yawn>.85 else posture,gaze)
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
	if habits.offer>0 or habits.yawn>0:
		expression = SMILE
	set_expression(lerpf(gaze.relaxed_jaw,expression,response))
	settled = stretch_time>0 or gaze.stretch>0 or posture != Pose.STAND or gaze.low+gaze.sit>.001
	react(delta,focus,response,belly)

func react(delta: float, focus: Vector2, response: float, belly: bool) -> void:
	var since := elapsed-last_rub
	# One gentle reach after strokes stop. A new stroke eases the paw back.
	var request := sin(PI*clampf((since-1.18)/.88,0,1)) if belly or scratching or posture==Pose.STAND else 0.0
	gaze.nudge = move_toward(gaze.nudge,request,delta*4.8)
	gaze.scratch = lerpf(gaze.scratch,1 if state==Mood.PET and scratching else 0,response)
	var engaged := state==Mood.PET
	gaze.lean = lerpf(gaze.lean,habits.lean if engaged else 0.,response)
	gaze.content = lerpf(gaze.content,1. if engaged and habits.strokes>=3 and since<.9 else 0.,response)
	gaze.dream = habits.pulse(habits.dream,1.25)
	gaze.yawn = habits.pulse(habits.yawn,1.8)*(1.-gaze.sleep)
	gaze.shake = habits.pulse(habits.shake,1.6)*(1.-gaze.low)
	gaze.greeting = habits.pulse(habits.welcome,3.)*(1.-gaze.sleep)
	gaze.ball.visible = habits.offer>0 and gaze.low<.1
	gaze.sniff = habits.pulse(habits.sniff,4.)*(1.-gaze.low)
	focus = focus.lerp(Vector2(.5+.4*sin(elapsed*3.),.94+.05*sin(elapsed*10.)),gaze.sniff)
	focus.y -= .26*gaze.nudge+.35*gaze.yawn+.13*gaze.greeting
	focus.x += .35*gaze.nudge*clampf(target.x,-1.,1.)
	gaze.aim = gaze.aim.lerp(focus*(1.0-maxf(gaze.sleep,gaze.roll/PI)),response)
	gaze.tilt = lerpf(gaze.tilt,.23 if engaged else .22*gaze.nudge+.13*gaze.greeting,response)
	player.speed_scale = lerpf(player.speed_scale,1.6 if state==Mood.PET else 1.0-.67*gaze.sleep,response)
