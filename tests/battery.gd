extends SceneTree
const Battery = preload("res://battery.gd")
const Cue = Battery.Cue

func _initialize() -> void:
	var battery := Battery.new()
	assert(battery.sample(0)==Cue.NONE)
	assert(battery.sample(30)==Cue.NONE) # exactly 20%, unplugged
	assert(battery.sample(29)==Cue.LOW)
	assert(battery.sample(30)==Cue.NONE and battery.sample(29)==Cue.NONE)
	assert(battery.sample(20)==Cue.NONE)
	assert(battery.sample(19)==Cue.PLUG)
	assert(battery.sample(15)==Cue.NONE)
	assert(battery.sample(14)==Cue.CRITICAL)
	assert(battery.sample(10)==Cue.NONE)
	assert(battery.sample(134)==Cue.POWERED)
	assert(battery.sample(135)==Cue.NONE)
	assert(battery.sample(230)==Cue.FULL)
	assert(battery.sample(229)==Cue.NONE and battery.sample(230)==Cue.NONE)
	assert(battery.sample(13)==Cue.CRITICAL)
	battery.display(Cue.LOW)
	assert(battery.tick(.1,true)==Cue.NONE and not battery.visible)
	battery.free()
	print("PASS battery thresholds, reconnect, jitter and quiet mode")
	quit()
