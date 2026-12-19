extends Control

const PROBE := "res://../.tools/BatteryProbe.exe"
enum Cue { NONE, LOW, PLUG, CRITICAL, POWERED, FULL }
var enabled := true
var full_sent := false
var previous := -1
var warned := Cue.NONE
var cue := Cue.NONE
var left := 0.
var next_check := 0
var worker := Thread.new()

func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(resize)
	resize()

func resize() -> void:
	var factor := clampf(get_viewport_rect().size.x/360.,.7,1.5)
	scale = Vector2.ONE*factor
	size = Vector2(78,47)
	position = Vector2(6,4)

func sample(code: int) -> int:
	if not (code>=10 and code<=110 or code>=130 and code<=230):
		return Cue.NONE
	var last := previous
	previous = code
	if code>=130:
		warned = Cue.NONE
		if code==230 and not full_sent:
			full_sent = true
			if last>=130:
				return Cue.FULL
		if last>=10 and last<=110:
			return Cue.POWERED
		return Cue.NONE
	# Latch the deepest threshold until AC reconnects. Skip intermediate
	# warnings after a large drop or a meeting.
	full_sent = false
	var percent := code-10
	var level := Cue.CRITICAL if percent<5 else (Cue.PLUG if percent<10 else Cue.LOW)
	if percent>=20 or level<=warned:
		return Cue.NONE
	warned = level
	return level

func tick(dt: float, muted: bool) -> int:
	if not enabled or muted:
		hide()
		next_check = 0
		left = 0.
		return Cue.NONE
	left = maxf(0.,left-dt)
	visible = left>0.
	var now := Time.get_ticks_msec()
	if worker.is_started() and not worker.is_alive():
		var result := int(worker.wait_to_finish())
		if now<next_check:
			return sample(result)
	if now>=next_check and not worker.is_started():
		next_check = now+15000
		worker.start(read_power)
	return Cue.NONE

func read_power() -> int:
	return OS.execute(ProjectSettings.globalize_path(PROBE),[])

func _exit_tree() -> void:
	if worker.is_started():
		worker.wait_to_finish()

func display(value: int) -> void:
	cue = value
	left = 6. if cue<=Cue.CRITICAL else 3.
	show()
	queue_redraw()

func _draw() -> void:
	var ink := Color("#213844")
	var paper := Color("#fffaeb")
	var box := StyleBoxFlat.new()
	box.bg_color = paper
	box.set_corner_radius_all(15)
	box.set_border_width_all(2)
	box.border_color = ink
	draw_style_box(box,Rect2(0,0,78,37))
	draw_circle(Vector2(63,40),4.,paper,true,-1,true)
	draw_circle(Vector2(70,45),2.,paper,true,-1,true)
	draw_rect(Rect2(10,11,27,15),ink,false,2.)
	draw_rect(Rect2(38,15,3,7),ink)
	var powered := cue>=Cue.POWERED
	var color := Color("#119572") if powered else Color("#e45135")
	draw_rect(Rect2(13,14,21 if powered else 4,9),color)
	if cue==Cue.LOW:
		draw_arc(Vector2(64,20),4.,-PI/2,PI/2,12,ink,2.,true)
		draw_rect(Rect2(49,16,15,9),ink)
		draw_line(Vector2(48,28),Vector2(66,28),ink,2.)
		for x in [53,58]:
			draw_line(Vector2(x,8),Vector2(x,13),ink,2.,true)
	elif cue==Cue.CRITICAL:
		draw_line(Vector2(57,8),Vector2(57,21),color,5.,true)
		draw_circle(Vector2(57,27),2.6,color,true,-1,true)
	elif cue==Cue.FULL:
		draw_polyline(PackedVector2Array([Vector2(48,18),Vector2(55,25),Vector2(67,10)]),color,4.,true)
	else:
		draw_rect(Rect2(50,14,15,9),ink)
		for x in [53,62]:
			draw_line(Vector2(x,8),Vector2(x,14),ink,3.)
		draw_line(Vector2(57,23),Vector2(57,29),ink,3.)
