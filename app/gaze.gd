extends SkeletonModifier3D

var aim := Vector2.ZERO
var tilt := 0.0

func _process_modification() -> void:
	var rig := get_skeleton()
	if stride > 0:
		step_legs(rig)
	var head := rig.find_bone("Head")
	if head < 0:
		return
	var swivel := Quaternion(Vector3.UP, aim.x)
	var nod := Quaternion(Vector3.RIGHT, aim.y)
	var lean := Quaternion(Vector3.BACK, tilt)
	var pose := rig.get_bone_global_pose(head)
	pose.basis = Basis(swivel * nod * lean) * pose.basis
	rig.set_bone_global_pose(head, pose)

var stride := 0.0
var phase := 0.0

func step_legs(rig: Skeleton3D) -> void:
	for pair in ["Front","Rear"]:
		for side in 2:
			var prefix: String = pair+str(side)
			var hip := rig.find_bone(prefix+"0")
			var knee := rig.find_bone(prefix+"1")
			var ankle := rig.find_bone(prefix+"2")
			if mini(hip,mini(knee,ankle)) < 0:
				continue
			var p := fposmod(phase+side*0.5+(0.25 if pair=="Rear" else 0.0),1.0)
			var swing := clampf((p-0.6)/0.4,0.0,1.0)
			var reach := 0.095-0.317*p if p<0.6 else lerpf(-0.095,0.095,smoothstep(0,1,swing))
			var lift := sin(PI*swing)*0.058
			var bend := (1 if pair=="Front" else -1)*lift*4.1
			# Opposing upper/lower rotations shorten the limb on recovery.
			var angle := -reach/0.39
			for part in [[hip,angle+bend],[knee,angle-bend],[ankle,0.0]]:
				var pose := rig.get_bone_global_pose(part[0])
				var rest := rig.get_bone_global_rest(part[0])
				pose.basis = Basis(Vector3.RIGHT,part[1]*stride)*rest.basis
				rig.set_bone_global_pose(part[0],pose)

