extends RefCounted

# Distances in model metres. A stance covers 0.19 m in 60% of a cycle.
const STRIDE := 0.317
const PERIOD := 0.82
var enabled := true
var delay := 12.0
var direction := -1
var remaining := 0.0
var phase := 0.0
var weight := 0.0
var heading := 0.0
var x := 0.0
var turning := 0.0

func stop() -> void:
	remaining = 0.0
	delay = randf_range(27, 56)

func advance(dt: float, win: Window, area: Rect2i) -> void:
	var pixels := win.size.y / 1.14
	var left := area.position.x
	var right := area.end.x - win.size.x
	if remaining <= 0:
		delay -= dt
		weight = move_toward(weight, 0.0, dt*3)
		heading = move_toward(heading, 0.0, dt*2.6)
		if not enabled or delay > 0 or right <= left:
			return
		x = win.position.x
		direction = -1 if x > (left+right)*0.5 else 1
		remaining = minf(absf(x-(left if direction < 0 else right)), pixels*randf_range(1.1,2.8))
		turning = 0.0
	# Face the direction of travel before translating the window.
	var goal := -0.77 if direction < 0 else 2.37
	turning = move_toward(turning,1.0,dt/0.92)
	heading = goal*smoothstep(0.0,1.0,turning)
	if turning < 1.0:
		return
	weight = move_toward(weight,1.0,dt*3)
	var step := minf(remaining, pixels*STRIDE*dt*weight/PERIOD)
	phase = fposmod(phase+step/(pixels*STRIDE),1.0)
	x = clampf(x + direction*step,left,right)
	win.position = Vector2i(roundi(x),win.position.y)
	remaining -= step
	if remaining <= 0:
		stop()
