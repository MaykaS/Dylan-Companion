extends RefCounted

const Pose = preload("res://rest_motion.gd").Pose
enum Action { WALK = 7, RUN, STRETCH, SNIFF, TOY, NEAR, SHAKE, YAWN }

# Temperament is stable. Needs evolve only while the overlay is awake.
var affection := .9
var protectiveness := .6
var playfulness := .48
var curiosity := .55
var stubbornness := .42
var mischievousness := .2

var energy := .78
var happiness := .75
var boredom := .0
var sleepiness := .25
var attention_wait := 180.0
var night := false
var previous := -1
var rng := RandomNumberGenerator.new()

func configure(settings: ConfigFile) -> void:
	for trait_name in ["affection","protectiveness","playfulness","curiosity","stubbornness","mischievousness"]:
		var value = settings.get_value("personality",trait_name,get(trait_name))
		if value is float or value is int:
			set(trait_name,clampf(value,0.,1.))

func update(dt: float, sleeping: bool, effort: float) -> void:
	attention_wait = maxf(0.,attention_wait-dt)
	energy = clampf(energy+dt*(.004 if sleeping else -.0007-.023*effort),0.,1.)
	sleepiness = clampf(sleepiness+dt*(-.006 if sleeping else .001+float(night)*.0015+.009*effort),0.,1.)
	boredom = clampf(boredom+dt*(-.006 if sleeping else .002-.06*effort),0.,1.)
	happiness = move_toward(happiness,.6,dt*.0006)

func pet(rump: bool) -> void:
	happiness = minf(1.,happiness+affection*(.15 if rump else .08))
	boredom = 0.
	attention_wait = maxf(attention_wait,300.)

func choose(quiet := false, belly_bias := .33) -> int:
	# Quiet work and nighttime share a shortlist with no movement or requests.
	var tired := sleepiness+1.-energy+float(night)*.8
	var scores := {Pose.SIT:.55+protectiveness, Pose.DOWN:1.4,
		Pose.CURL:.3+tired, Pose.SPRAWL:.25+tired}
	if not quiet and not night:
		scores[Action.WALK] = energy*(.4+curiosity+playfulness+boredom)
		scores[Action.SNIFF] = curiosity*(.5+boredom)
		scores[Action.NEAR] = affection*.45
		if attention_wait<=0:
			scores[Pose.BELLY] = affection*(.3+mischievousness+1.-happiness+belly_bias)
			if energy>.55 and boredom>.55:
				scores[Action.TOY] = playfulness*(1.+boredom)
	scores.erase(previous)
	previous = scores.keys()[rng.rand_weighted(PackedFloat32Array(scores.values()))]
	if previous in [Pose.BELLY,Action.TOY]:
		attention_wait = 360.
	return previous

func duration(pose: int) -> float:
	if pose == Pose.BELLY:
		return rng.randf_range(12,22)
	var nap := pose in [Pose.CURL,Pose.SPRAWL]
	return rng.randf_range(90,155) if nap else rng.randf_range(35,70)*(1.+.5*stubbornness)
