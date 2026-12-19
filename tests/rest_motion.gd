extends SceneTree
const Motion = preload("res://rest_motion.gd")
const Gaze = preload("res://gaze.gd")
const Pose = Motion.Pose

func _initialize() -> void:
	var gaze := Gaze.new()
	for fps in [15,30,60]:
		var dt: float = 1.0 / fps
		for source in Pose.values():
			for target in Pose.values():
				for duration in [.37,1.27,3.0]:
					var rest := Motion.new()
					rest.advance(0.,Pose.STAND,gaze)
					for step in roundi(duration*fps):
						rest.advance(dt,source,gaze)
					for step in 4*fps:
						var prior := gaze.breath
						rest.advance(dt,target,gaze)
						assert(absf(gaze.breath-prior)<=1.86*dt)
						assert(gaze.sit+gaze.low<=1.0001)
						if gaze.roll>0.0:
							assert(gaze.low>.98 and gaze.curl==0. and gaze.sleep==0.)
						if gaze.sleep>0.0:
							assert(gaze.low>.98)
					assert(is_equal_approx(gaze.sit,float(target==Pose.SIT)))
					assert(is_equal_approx(gaze.low,float(target>=Pose.DOWN)))
					assert(is_equal_approx(gaze.sleep,float(target in [Pose.CURL,Pose.SPRAWL])))
					assert(is_equal_approx(gaze.curl,float(target==Pose.CURL)))
					if target == Pose.BELLY:
						assert(absf(gaze.roll-1.92)<.02)
					else:
						assert(is_equal_approx(gaze.roll,2.88 if target==Pose.BACK else 0.))
	gaze.free()
	print("PASS rest motion at 15/30/60 FPS")
	quit()
