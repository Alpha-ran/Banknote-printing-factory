extends Node3D
# Blender pivots are imported Y-up. Negative local X flexion reaches forward.
var joints := {}
var stride := 0.0
var gait := 0.0
var effort := 0.0
var sip := 1.0
var lean := 0.0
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
	timer+=dt*sqrt(float(speed))
	var walking:=state=="walk"
	var working:=state=="work"
	var tea:=state=="rest" or state=="idle"
	var heading:=PI if working else 0.0
	if walking:
		heading=atan2(motion.x,motion.z) if motion.length_squared()>0.0000001 else rotation.y
	rotation.y=lerp_angle(rotation.y,heading,1.0-exp(-11.0*dt*speed))
		var blend:=1.0-exp(-dt*12.0*speed)
	gait=lerpf(gait,1.0 if walking else 0.0,blend)
	effort=lerpf(effort,1.0 if working else 0.0,blend)
	sip=lerpf(sip,1.0 if tea else 0.0,blend)
	stride=fmod(stride+minf(motion.length(),.37)*4.63,TAU)
	var swing:=sin(stride)*gait
	var breath:=sin(timer*2.18)+.22*sin(timer*3.21)
	var weight:=sin(timer*1.31)*.67+.33*sin(timer*.87)
	var lift: float=pow(maxf(0.0,sin(timer*2.28)),3.0)*effort
	lean=lerpf(lean,.118*effort+.049*gait+.072*lift+.009*breath,blend)
	joints.Pelvis.position=Vector3(.022*sin(stride)*gait+.011*weight*(1.0-gait),.914-.041*swing*swing-.012*lift,0)
	joints.Pelvis.rotation=Vector3(0,.075*swing,-.025*swing)
	joints.Chest.rotation=Vector3(lean,-.193*swing+.046*weight+.053*effort*sin(timer*2.28),.028*swing+.026*weight)
	joints.Face.rotation=Vector3(.19*effort-.027+.016*breath+.036*lift,.152*sin(timer*.93)*sip+.088*swing-.123*effort*sin(timer*1.33),-.032*weight)
	joints.IcedTea.visible=sip>.55
	shelf.visible=not joints.IcedTea.visible
	for side in ["L","R"]:
		var sign_side:=1.0 if side=="L" else -1.0
		var phase:=stride+(0.0 if side=="L" else PI)
		var knee:=pow(maxf(0.0,cos(phase-.24)),1.6)*.83*gait+.08*gait+.111*lift
		var thigh: float=-.394*swing*sign_side-.46*knee
		joints["Thigh"+side].rotation=Vector3(thigh,0,.05*sign_side+.015*swing)
		joints["Shin"+side].rotation.x=knee
		joints["Boot"+side].rotation=Vector3(-thigh-.66*knee+.14*gait*sin(phase+.71),sign_side*.093,-.05*sign_side)
		var reach:=sin(timer*2.28+(.11 if side=="L" else 2.38))
		var upper:=.35*swing*sign_side-.026+.03*weight
		var elbow:=-.131-.17*gait*(1.0+.58*sin(phase+.41))
		upper=lerpf(upper,-.97+.121*reach-.071*lift,effort)
		elbow=lerpf(elbow,-.641-.206*reach+.052*sin(timer*4.56),effort)
		if side=="L":
			upper=lerpf(upper,-.156+.038*breath,sip)
			elbow=lerpf(elbow,-1.44-.038*breath,sip)
		joints["Arm"+side].rotation=Vector3(upper,-sign_side*(.062+.135*effort),sign_side*(.122-.031*effort))
		joints["Forearm"+side].rotation.x=elbow
		joints["Hand"+side].rotation=Vector3((.155+.111*reach)*effort,.08*effort*reach,sign_side*.031)
