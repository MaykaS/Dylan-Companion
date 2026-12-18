extends Node3D

const MODEL = preload("res://model.tscn")
const Gaze = preload("res://gaze.gd")
enum Mood { REST, WATCH, PET }
var state := Mood.REST
var remaining := 0.0
var player: AnimationPlayer
var gaze := Gaze.new()
var target := Vector2.ZERO
var elapsed := 0.0

func _ready() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	skeleton.add_child(gaze)
	print("Clips ", player.get_animation_list(), " bones ", skeleton.get_bone_count())
	player.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	player.play("Idle")

func pet() -> void:
	state = Mood.PET
	remaining = 1.8
	if player.has_animation("Pet"):
		player.play("Pet", 0.25)

func _process(delta: float) -> void:
	elapsed += delta
	remaining -= delta
	if remaining <= 0:
		if state == Mood.PET:
			player.play("Idle", 0.35)
		state = Mood.WATCH if target.length() < 2.2 else Mood.REST
	var focus := Vector2(0.36 + 0.14*sin(elapsed*0.81), 0.045*sin(elapsed*1.37))
	if state == Mood.WATCH:
		focus = Vector2(0.64, 0.06) + target.limit_length() * Vector2(0.42, 0.27)
	focus = focus.lerp(Vector2(0.035*sin(elapsed*2.3),0.05),clampf(absf(rotation.y)*1.45,0,1))
	var response := 1.0 - exp(-delta*5.0)
	gaze.aim = gaze.aim.lerp(focus, response)
	gaze.tilt = lerpf(gaze.tilt, 0.29 if state == Mood.PET else 0.0, response)
	player.speed_scale = lerpf(player.speed_scale, 1.42 if state == Mood.PET else 1.0, response)


