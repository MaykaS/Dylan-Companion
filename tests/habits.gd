extends SceneTree

const Habits = preload("res://habits.gd")
const Dog = preload("res://companion.gd")
const Pose = Dog.Pose
const Action = Dog.Action

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var h := Habits.new()
	h.observe(600.,true)
	assert(h.guard and h.quiet)
	h.observe(301.,false)
	h.observe(.1,true)
	assert(not h.quiet and h.welcome>0.)
	h.manual_quiet = true
	h.observe(.1,true)
	assert(h.quiet and h.welcome==0.)
	for i in 4:
		h.touch(i*.2,"body",.6,true)
	assert(h.present>0 and h.counts.body==1)
	h.touch(1.,"rump",.5,true)
	var path := "user://test-favorites-%s.cfg"%Time.get_ticks_usec()
	h.save_memory(path)
	var learned := Habits.new()
	learned.load_memory(path)
	assert(learned.counts==h.counts and learned.preference("rump")>learned.preference("belly"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	h.advance(19.,true,false)
	assert(h.dream>0)
	h.advance(.1,false,true)
	assert(h.dream==0)
	var brain := Dog.Personality.new()
	brain.rng.seed = 42
	for i in 1000:
		brain.night = i<300
		brain.boredom = 1.
		brain.attention_wait = 0.
		var choice := brain.choose(i>=300 and i<600)
		if i<600:
			assert(choice in [Pose.SIT,Pose.DOWN,Pose.CURL,Pose.SPRAWL])
		assert(choice in [Pose.SIT,Pose.DOWN,Pose.CURL,Pose.SPRAWL,Pose.BELLY,Action.WALK,Action.SNIFF,Action.NEAR])
	var dog := Dog.new()
	dog.personality.stubbornness = 1.
	dog.command(Pose.CURL)
	dog.auto_wake = 1.
	assert(dog.routine(1.)==-1 and dog.auto_wake==25.)
	assert(dog.routine(25.)==Action.STRETCH)
	dog.command(Pose.SPRAWL)
	assert(dog.routine(600.)==-1)
	root.add_child(dog)
	dog.set_process(false)
	dog.command(Pose.STAND)
	dog.pet(true)
	for step in 5:
		dog.pet(true)
		dog._process(.15)
	assert(dog.gaze.content>.9 and dog.gaze.scratch>.9)
	dog.command(Action.SNIFF)
	for step in 20:
		dog._process(.1)
	assert(dog.gaze.sniff>.95)
	dog.command(Action.YAWN)
	dog._process(.9)
	assert(dog.gaze.yawn>.95)
	dog.command(Action.SHAKE)
	assert(Dog.COMMANDS.size()==Action.YAWN+1)
	dog._process(.1)
	assert(dog.gaze.shake_wave(0.)>0. and dog.gaze.shake_wave(.15)==0.)
	var separation := 0.
	for frame in 60:
		dog._process(1./30.)
		separation = maxf(separation,absf(dog.gaze.shake_wave(0.)-dog.gaze.shake_wave(.15)))
	assert(separation>1.5)
	assert(dog.gaze.shake_wave(.24)==0.)
	dog.free()
	print("PASS habits, quiet hours, memory and nap priority")
	quit()
