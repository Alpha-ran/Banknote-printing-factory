extends Node3D
var wheel: Node3D
var shuttle: Node3D
var lamp: MeshInstance3D
var label: Label3D
var id: int
var phase := 0.0
var hitbox: Area3D
var bounds: AABB
var cutaway := false

func build(a, which: int, config: Dictionary) -> void:
	id = which
	name = config.id
	position = Vector3(config.x,0,-1.47)
	var wide := id == 0
	var w := 2.48 if wide else 1.49
	var c: String = a.TEAL if wide else a.RED
	var h := 1.34 if wide else 1.84
	a.box(self,Vector3(0,0.115,0),Vector3(w+0.12,0.23,1.44),a.INK)
	a.box(self,Vector3(0,h*0.5+0.16,0),Vector3(w,h,1.29),c,"gloss")
	a.box(self,Vector3(0,h+0.155,0),Vector3(w+0.06,0.105,1.335),a.INK)
	a.box(self,Vector3(0,h+0.228,0),Vector3(w-0.09,0.065,1.24),c)
	a.box(self,Vector3(0,0.914,0.75),Vector3(w*0.59,0.125,0.36),a.BRASS,"gloss")
	a.box(self,Vector3(0,0.58,-0.65),Vector3(w*0.76,0.72,0.04),"403846")
	for j in 4:
		a.box(self,Vector3(0,0.36+j*0.13,-0.68),Vector3(w*0.65,0.04,0.06),"847068")
	if wide:
		wheel = a.group(self,Vector3(-0.72,0.94,0.785),"Flywheel")
		a.ring(wheel,Vector3.ZERO,0.50,0.072,a.RED).rotation.x = PI/2.0
		for i in 3:
			a.box(wheel,Vector3.ZERO,Vector3(0.96,0.071,0.078),a.RED).rotation.z = i*PI/3.0
		a.round_part(wheel,Vector3.ZERO,0.135,0.26,a.BRASS,"gloss").rotation.x = PI/2.0
		a.box(self,Vector3(0.45,1.19,0.66),Vector3(0.86,0.25,0.07),a.INK)
		a.sign_text(self,Vector3(0.45,1.2,0.705),"JADE    /   01",0.116)
	else:
		for i in 5:
			a.box(self,Vector3(0,1.43+i*0.093,0.666),Vector3(1.09,0.047,0.071),a.INK)
		a.box(self,Vector3(0,1.177,0.66),Vector3(1.12,0.205,0.05),a.INK)
		shuttle = a.box(self,Vector3(0,1.178,0.723),Vector3(0.39,0.10,0.085),a.CREAM)
		a.sign_text(self,Vector3(0,0.56,0.66),"CORAL   /   02",0.14)
	lamp = a.round_part(self,Vector3(w*0.36,h+0.33,0.30),0.105,0.18,a.GOLD)
	label = a.sign_text(self,Vector3(0,h+0.65,0.0),config.name,0.23,a.CREAM,true)
	var size := Vector3(w+0.12,h+0.33,1.63)
	var center := Vector3(0,h*0.5+0.16,0.08)
	hitbox = a.pick(self,"m"+str(id),center,size,2)
	bounds = AABB(center - size*0.5,size)

func clear_sightline(eye: Vector3, target: Vector3, tracking: bool) -> void:
	var blocked: bool = tracking and bounds.intersects_segment(to_local(eye),to_local(target)) != null
	if cutaway == blocked:
		return
	cutaway = blocked
	# The independent work lights remain visible during a foreground cut.
	visible = not blocked
	hitbox.collision_layer = 0 if blocked else 4

func animate(a, status: String, dt: float) -> void:
	if status == "运转":
		phase += dt * 3.1
		if wheel != null:
			wheel.rotation.z = phase
		else:
			shuttle.position.x = sin(phase)*0.33
	var color := "69f3a5" if status == "运转" else "ffbb56"
	if status == "故障":
		color = "ff405e"
	lamp.material_override = a.finish(color,"neon")
	label.text = ("青轮 01" if id == 0 else "红匣 02") + " · " + status
