extends Node3D
# Blender pivots are imported Y-up. Negative local X flexion reaches forward.
var joints := {}
var stride := 0.0
var timer := 0.0
var ready_to_pose := false
var shelf: Node3D

func build(a) -> void:
	var packed:=load("res://models/Chai.glb") as PackedScene
	if packed==null:
		push_error("Missing Chai.glb")
		return
	var figure:=packed.instantiate()
	add_child(figure)
	var names:=["Pelvis","Chest","Face","IcedTea"]
	for side in ["L","R"]:
		for part in ["Thigh","Shin","Boot","Arm","Forearm","Hand"]:
			names.append(part+side)
	for key in names:
		var pivot:=figure.find_child(key,true,false) as Node3D
		if pivot==null:
			push_error("Missing worker joint "+key)
			return
		joints[key]=pivot
	var tag: Label3D=a.sign_text(joints.Chest,Vector3(.09,.348,.136),"ชัย",.023,"182f30")
	tag.rotation.y=.28
	tag.outline_size=0
	var back: Label3D=a.sign_text(joints.Chest,Vector3(0,.284,-.145),"ซอย 17",.046,"f5d6a1")
	back.rotation.y=PI
	back.outline_size=1
	shelf=joints.IcedTea.duplicate() as Node3D
	get_parent().add_child(shelf)
	shelf.rotation.x=-PI*.5
	shelf.position=Vector3(-4.08,.68,3.27)
	shelf.visible=false
	a.pick(self,"worker",Vector3.UP*.864,Vector3(.69,1.75,.52),2)
	ready_to_pose=true
	print("SOI17_CHAI_LOADED ",joints.size())

func pose(at: Vector3, motion: Vector3, state: String, dt: float, speed: int) -> void:
	position=at
	if not ready_to_pose:
		return
	timer+=dt
	var walking:=state=="walk"
	var working:=state=="work"
	var tea:=state=="rest" or state=="idle"
	var heading:=PI if working else 0.0
	if walking:
		heading=atan2(motion.x,motion.z) if motion.length_squared()>0.0000001 else rotation.y
	rotation.y=lerp_angle(rotation.y,heading,1.0-exp(-11.0*dt*speed))
	stride=fmod(stride+minf(motion.length(),.36)*4.55,TAU)
	var swing:=sin(stride) if walking else 0.0
	var breath:=sin(timer*2.4)
	joints.Pelvis.position.y=.914-(.04*swing*swing if walking else 0.0)
	joints.Chest.rotation=Vector3(.15 if working else .012*breath,-.105*swing if walking else .04*sin(timer*2.1),0)
	joints.Face.rotation=Vector3(.17 if working else -.06+.022*breath,.185*sin(timer*1.42) if tea else .06*swing,0)
	joints.IcedTea.visible=tea
	shelf.visible=not tea
	for side in ["L","R"]:
		var sign_side:=1.0 if side=="L" else -1.0
		var knee:=maxf(0,cos(stride)*sign_side)*.73 if walking else 0.0
		var thigh: float=-.38*swing*sign_side-.42*knee
		joints["Thigh"+side].rotation=Vector3(thigh,0,.041*sign_side)
		joints["Shin"+side].rotation.x=knee
		joints["Boot"+side].rotation=Vector3(-thigh-knee,sign_side*.087,-.041*sign_side)
		var reach:=sin(timer*4.6)*sign_side
		var upper:=.38*swing*sign_side-.025
		var elbow:=-.15
		if working:
			upper=-.93+reach*.14
			elbow=-.67-reach*.23
		elif tea and side=="L":
			upper=-.13
			elbow=-1.44
		joints["Arm"+side].rotation=Vector3(upper,0,sign_side*(.095 if working else .124))
		joints["Forearm"+side].rotation.x=elbow
		joints["Hand"+side].rotation.x=.12 if working else 0.0
