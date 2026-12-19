extends RefCounted
# All channels are normalized travel, so reversing a command keeps its position.
enum Pose { STAND, SIT, DOWN, CURL, SPRAWL, BELLY, BACK }
var down := 0.0
var seat := 0.0
var tuck := 0.0
var doze := 0.0
var turn := 0.0
var breath_phase := 0.0

func advance(dt: float, pose: Pose, gaze: SkeletonModifier3D) -> void:
	var sleeping := pose in [Pose.CURL,Pose.SPRAWL]
	var belly := pose in [Pose.BELLY,Pose.BACK]
	# Lift the chin before unwinding. Keep weight on the chest until upright.
	var ready := down >= .96 and turn == 0.0
	var tucked := pose != Pose.CURL or tuck >= .45
	doze = move_toward(doze, float(sleeping and ready and tucked), dt/.73)
	var hold := doze > .58 and not sleeping
	if not hold:
		tuck = move_toward(tuck, float(ready and pose == Pose.CURL), dt/.78)
	var roll_goal := 0.0
	if belly and down >= .96 and tuck == 0.0 and doze == 0.0:
		roll_goal = 1.0 if pose == Pose.BACK else .613
	turn = move_toward(turn, roll_goal, dt/1.14)
	var grounded := pose >= Pose.DOWN or turn+tuck+doze > 0.0
	down = move_toward(down, float(grounded), dt/.88)
	seat = move_toward(seat, float(pose == Pose.SIT and not grounded), dt/.78)

	gaze.low = smoothstep(0.,1.,down)
	gaze.sit = minf(smoothstep(0.,1.,seat),1.-gaze.low)
	gaze.curl = smoothstep(0.,1.,tuck)
	gaze.sleep = smoothstep(0.,1.,doze)
	gaze.roll = 2.88*smoothstep(0.,1.,turn)
	# Integrate frequency so falling asleep never jumps to another breath.
	breath_phase = fmod(breath_phase+dt*lerpf(1.85,1.24,gaze.sleep),TAU)
	gaze.breath = sin(breath_phase)
