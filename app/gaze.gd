extends SkeletonModifier3D
# All pose targets are in skeleton space, +Z toward the muzzle.
const Patrol = preload("res://patrol.gd")
var sniff := 0.
var paw_side := 1
var content := 0.
var lean := 0.
var dream := 0.
var yawn := 0.
const SHAKE_DURATION := 1.85
var shake_time := SHAKE_DURATION
var greeting := 0.
var running := false
var turn := 0.
var stretch := 0.
var aim := Vector2.ZERO
var tilt := 0.0
var stride := 0.0
var phase := 0.0
var sit := 0.0
var low := 0.0
var curl := 0.0
var roll := 0.0
var sleep := 0.0
var relaxed_jaw := 1.0
var scratch := 0.0
var nudge := 0.0
var breath := 0.0
var clock := 0.0
var rig: Skeleton3D
var rump_center := Vector3.ZERO

# Start at the neck. Each section lags, speeds up briefly, then settles.
func shake_wave(delay: float) -> float:
	var t := shake_time-delay
	if t<=0. or t>=1.55:
		return 0.
	var strength := smoothstep(0.,.25,t)*(1.-smoothstep(.77,1.55,t))
	return strength*sin(TAU*(3.2*t+.34*t*t)+.14*sin(9.*t))

func place(id: int, at: Vector3, rotation: Basis) -> void:
	var rest := rig.get_bone_global_rest(id)
	rig.set_bone_global_pose(id,Transform3D(rotation*rest.basis,at))

func _process_modification() -> void:
	rig = get_skeleton()
	var head := rig.find_bone("Head")
	if head < 0:
		return
	var pelvis := rig.find_bone("Pelvis")
	var chest := rig.find_bone("Chest")
	var look := Basis(Vector3.UP,aim.x)*Basis(Vector3.RIGHT,aim.y)*Basis(Vector3.BACK,tilt)
	if pelvis < 0 or chest < 0 or rig.find_bone("Tail4") < 0:
		var pose := rig.get_bone_global_pose(head)
		pose.basis = look*pose.basis
		rig.set_bone_global_pose(head,pose)
		return
	var sway := stride*sin(TAU*phase)
	var bounce := .022 if running else .009
	var bob := stride*(bounce*cos(2*TAU*phase)-.016)
	var wiggle := scratch*sin(clock*14.0)
	var brace := smoothstep(.0,.24,shake_time)*(1.-smoothstep(1.26,SHAKE_DURATION,shake_time))
	var toss := shake_wave(.0)
	var ribs := shake_wave(.072)
	var rump := shake_wave(.15)
	var hips := Vector3(.012*sway+.027*wiggle,.461-.319*sit-.318*low+bob,-.208+.111*sit)
	var shoulders := Vector3(-.009*sway,.457-.012*sit-.298*low+bob,.211-.023*sit)
	hips.y -= .012*brace
	shoulders.y -= .027*brace
	hips.x += .033*lean-.011*rump
	shoulders.x += .019*lean-.016*ribs
	shoulders += Vector3(0,-.232,-.062)*stretch
	shoulders.y -= .126*sniff
	hips += Vector3(0,-.018,-.044)*stretch
	var bank := Basis(Vector3.BACK,roll)
	var hip_rot := Basis(Vector3.UP,-curl*.94)*Basis(Vector3.RIGHT,-.89*sit)
	var chest_rot := Basis(Vector3.UP,curl*.95)*Basis(Vector3.RIGHT,-.35*sit+.17*low+.52*sleep+.48*stretch+.55*sniff)
	hips.z += .065*curl
	shoulders.z -= .062*curl
	hips.x -= .058*curl
	shoulders.x -= .058*curl
	rump_center = hips
	hip_rot *= Basis(Vector3.BACK,.12*rump)
	chest_rot *= Basis(Vector3.BACK,.21*ribs)
	place(pelvis,hips,bank*hip_rot)
	var expansion := 1.0+(.019-.005*sleep)*breath
	place(chest,shoulders,bank*chest_rot*Basis.from_scale(Vector3(expansion,1.+.009*breath,1)))
	var neck := chest_rot*Vector3(0,.178,.096)
	neck.y -= .041*brace+.103*sleep+.101*roll/PI
	neck.y += .002*breath*(1.-sleep)-.052*stretch-.45*bob-.092*sniff
	neck.z += .031*nudge-.015*sleep
	neck.x += .032*sleep*(1.0-curl)
	var expression := Basis(Vector3.BACK,-.45*roll)*Basis(Vector3.UP,2.15*curl+.25*roll)*Basis(Vector3.RIGHT,.32*sleep-.19*nudge)
	var head_basis := bank*expression*look*Basis(Vector3.UP,.24*toss)*Basis(Vector3.BACK,.54*toss)
	var head_pos := shoulders+bank*neck
	place(head,head_pos,head_basis)
	var jaw := rig.find_bone("Jaw")
	var closure := maxf(sleep, relaxed_jaw)
	if jaw >= 0 and closure>0:
		var rest_jaw := rig.get_bone_rest(jaw)
		var closed := rest_jaw.basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,lerpf(-.155,-.26,sleep))
		var jaw_pose := rig.get_bone_pose_rotation(jaw).slerp(closed,closure)
		# A small opening for the attentive smile, fading into pant or rest.
		var opening := .079*smoothstep(.0,.25,closure)*(1.-smoothstep(.25,.75,closure))
		opening += .32*yawn
		rig.set_bone_pose_rotation(jaw,jaw_pose*Quaternion(Vector3.RIGHT,opening))
	for i in 2:
		limb("Front"+str(i),shoulders,i,true,bank)
		limb("Rear"+str(i),hips,i,false,bank)
		var eye := rig.find_bone("Eye"+str(i))
		# The loose ear tips trail the skull and rebound after each reversal.
		var ear := rig.find_bone("Ear"+str(i))
		if ear>=0 and brace>0.:
			var lag := shake_wave(.065+.012*i)-toss
			var flap := Quaternion(Vector3.BACK,.31*lag)*Quaternion(Vector3.RIGHT,.16*absf(lag))
			rig.set_bone_pose_rotation(ear,rig.get_bone_pose_rotation(ear)*flap)
		var closed_eye := maxf(maxf(sleep,content),maxf(.76*yawn,.96*brace))
		if eye>=0:
			# The portrait shows a rounder, more open eye on Dylan's right.
			var scale_eye := rig.get_bone_pose_scale(eye)
			scale_eye.x *= .91 if i==0 else .95
			scale_eye.y *= (1.04 if i==0 else .93)*(1.+.06*nudge)
			scale_eye.y = lerpf(scale_eye.y,.035,closed_eye)
			rig.set_bone_pose_scale(eye,scale_eye)
	var tail := rig.find_bone("Tail")
	var base := hips+bank*hip_rot*Vector3(0,.049,-.089)
	var tail_rot := rig.get_bone_global_pose(tail).basis*rig.get_bone_global_rest(tail).basis.inverse()
	var folded := bank*Basis(Vector3.UP,-.76-1.38*curl)*Basis(Vector3.RIGHT,-1.49)
	var wag := bank*Basis(Vector3.UP,wiggle*.42+.15*shake_wave(.24)+.48*greeting*sin(clock*15.))*bank.inverse()*tail_rot
	place(tail,base,wag.orthonormalized().slerp(folded,clampf(low+sit,0,1)))

func limb(prefix: String, origin: Vector3, side: int, front: bool, bank: Basis) -> void:
	var ids: Array[int] = []
	var rest: Array[Vector3] = []
	for k in 4:
		var id := rig.find_bone(prefix+str(k))
		if id < 0:
			return
		ids.append(id)
		rest.append(rig.get_bone_global_rest(id).origin)
	var lateral := 1 if side else -1
	var start := Vector3(.083*lateral,0,0)
	# Four independent beats at a walk, diagonal pairs with suspension at speed.
	var stance := .42 if running else .6
	var cycle := Patrol.RUN if running else Patrol.WALK
	var offset := 0. if front else (.5 if running else .25)
	var beat := fposmod(phase+side*.5+offset,1.)
	var swing := clampf((beat-stance)/(1.-stance),0.,1.)
	var reach := .5*stance-beat if beat<stance else stance*(smoothstep(0.,1.,swing)-.5)
	var lift := sin(PI*swing)*(.089 if running else .057)
	var target := rest[2]-origin+Vector3(0,lift,cycle*reach)*stride
	var pivot := sin(clock*12.+PI*(side+float(front)))
	target.y += .047*absf(turn)*maxf(0.,pivot)
	target.z += .044*turn*lateral*pivot
	if front:
		target = target.lerp(Vector3(.105*lateral,-.164,.295),stretch)
	var seated := Vector3(.10*lateral,-.358,.09) if front else Vector3(.126*lateral,-.098,-.019)
	var prone := Vector3(.108*lateral,-.106,.222) if front else Vector3(.138*lateral,-.102,-.051)
	if sleep>0:
		prone = prone.lerp(Vector3(.092*lateral,-.105,.23) if front else Vector3(.205*lateral,-.092,-.23),sleep)
	if curl>0:
		prone = prone.lerp(Vector3(.185+.09*lateral,-.109,.036 if front else .056),curl)
	var rub := smoothstep(.18,1.85,roll)
	var paw := 1.0 if side else 0.0
	var asking := Vector3(.106*lateral+.082*paw,-.152-.071*paw,.132 if front else -.102)
	# The upper forepaw reaches toward the viewer. The hind leg stays loose.
	if front:
		asking.x += paw*.047*nudge
		asking.y -= paw*(.048*nudge+.006*breath)
		asking.z += paw*(.074*nudge+.005*breath)
	else:
		asking.y += paw*.012*breath
	prone = prone.lerp(asking,rub)
	target = target.lerp(seated,sit).lerp(prone,low)
	if side:
		target.y += .028*dream*maxf(0.,sin(clock*19.+float(front)*2.))
		target.z += .019*dream*sin(clock*14.)
	if front and side==paw_side and roll<.1:
		target += Vector3(.014*lateral,.108,.064)*nudge
	# Two-link analytic IK. The knee and elbow bend in opposite directions.
	var a := rest[1].distance_to(rest[0])
	var b := rest[2].distance_to(rest[1])
	var axis := (target-start).normalized()
	var length := clampf(target.distance_to(start),absf(a-b)+.001,a+b-.0001)
	var along := (length*length+a*a-b*b)/(2*length)
	var pole := Vector3(0,0,-1 if front else 1)
	if not front:
		pole.x += .9*low*lateral*(1.0-rub)
	var bend := (pole-axis*pole.dot(axis)).normalized()
	var mid := start+axis*along+bend*sqrt(maxf(0,a*a-along*along))
	target = start+axis*length
	var points := [start,mid,target]
	for k in 2:
		var from := (rest[k+1]-rest[k]).normalized()
		var to: Vector3 = (points[k+1]-points[k]).normalized()
		place(ids[k],origin+bank*points[k],bank*Basis(Quaternion(from,to)))
	var ankle := Basis(Vector3.RIGHT,(-1.04 if front else -.88)*low-.93*stretch*float(front)-.74*sit*float(not front))
	place(ids[2],origin+bank*target,bank*ankle)
	place(ids[3],origin+bank*(target+ankle*(rest[3]-rest[2])),bank)
