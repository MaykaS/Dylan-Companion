extends RefCounted

# Metres per cycle and seconds per cycle. The IK solver shares these distances.
const WALK := .317
const RUN := .56
var enabled := true
var destination := INF
var pending := false
var running := false
var direction := -1
var remaining := 0.0
var phase := 0.0
var weight := 0.0
var heading := 0.0
var x := 0.0
var turn := 0.0
var pivot := 0.0

func request(fast: bool, goal := INF) -> void:
	stop()
	destination = goal
	pending = true
	running = fast

func stop() -> void:
	pending = false
	destination = INF
	remaining = 0.

func advance(dt: float, win: Window, area: Rect2i, ready: bool) -> void:
	var pixels := win.size.y / 1.14
	var left := area.position.x
	var right := area.end.x - win.size.x
	var desired := -1 if win.position.x > (left+right)*.5 else 1
	if pending and is_finite(destination):
		desired = signi(roundi(destination-win.position.x))
	if pending and ready and (turn==0. or desired==direction):
		pending = false
		x = win.position.x
		direction = desired
		var room := x-left if direction<0 else right-x
		remaining = minf(room,pixels*(3.6 if running else randf_range(1.1,2.1))) if right>left else 0.
		if is_finite(destination):
			remaining = minf(room,absf(destination-x)) if right>left else 0.
		if weight == 0.:
			phase = 0.
	var moving := remaining>0. and ready
	var angle := -.77 if direction<0 else 2.37
	turn = move_toward(turn,float(moving),dt/(.54+.28*absf(angle)))
	heading = angle*smoothstep(0.,1.,turn)
	pivot = sin(PI*turn)*(1. if moving else -1.) if turn<1. else 0.
	if turn<1. or not moving:
		weight = move_toward(weight,0.,dt*4.)
		return
	# Drive the feet from actual travel, including acceleration and braking.
	var cycle := pixels*(RUN if running else WALK)
	var speed := cycle/(.43 if running else .82)
	var brake := sqrt(8.*remaining/speed)
	weight = minf(weight+dt*4.,minf(brake,1.))
	var step := minf(remaining,speed*weight*dt)
	phase = fposmod(phase+step/cycle,1.)
	x = clampf(x+direction*step,left,right)
	win.position = Vector2i(roundi(x),win.position.y)
	remaining -= step
