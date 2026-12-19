extends SceneTree

const Personality = preload("res://personality.gd")
const Patrol = preload("res://patrol.gd")
const Pose = Personality.Pose

func _initialize() -> void:
	var dylan := Personality.new()
	var settings := ConfigFile.new()
	settings.set_value("personality","affection",2.)
	dylan.configure(settings)
	assert(dylan.affection==1.)
	dylan.rng.seed = 17
	var requests := 0
	var last_request := -360
	var walks := 0
	for minute in 480:
		var previous := dylan.previous
		var choice := dylan.choose()
		assert(choice != previous and choice != Personality.Action.RUN)
		if choice == Pose.BELLY:
			assert(minute*60-last_request >= 360)
			last_request = minute*60
			requests += 1
			dylan.pet(true)
		if choice == Personality.Action.WALK:
			walks += 1
		dylan.update(60,choice in [Pose.CURL,Pose.SPRAWL],.06 if choice == Personality.Action.WALK else 0.)
		for need in [dylan.energy,dylan.happiness,dylan.boredom,dylan.sleepiness]:
			assert(need >= 0 and need <= 1)
	assert(requests>0 and walks>0 and walks<160)
	var window := Window.new()
	window.size = Vector2i(300,255)
	var area := Rect2i(-1600,0,1600,900)
	for fps in [15,30,60]:
		for fast in [false,true]:
			for start in [-1600,-300]:
				var patrol := Patrol.new()
				window.position = Vector2i(start,400)
				patrol.request(fast)
				patrol.advance(.1,window,area,false)
				assert(patrol.pending and window.position.x==start)
				for frame in 12*fps:
					patrol.advance(1./fps,window,area,true)
					assert(area.encloses(Rect2i(window.position,window.size)))
					assert(patrol.weight>=0. and patrol.weight<=1.)
				assert(abs(window.position.x-start)>200)
				assert(patrol.remaining==0 and patrol.heading==0 and patrol.weight==0)
	var trip := Patrol.new()
	window.position = Vector2i(-300,400)
	trip.request(false,-1200.)
	for frame in 450:
		trip.advance(1./30.,window,area,true)
	assert(window.position.x==-1200 and trip.remaining==0.)
	window.free()
	print("PASS personality and movement")
	quit()
