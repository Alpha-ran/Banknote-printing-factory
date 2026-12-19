extends Node3D
var wheel: Node3D
var shuttle: Node3D
var drum: Node3D
var lamp: MeshInstance3D
var label: Label3D
var id: int
var phase := 0.0
var hitbox: Area3D
const IRON := "27313d"
const STEEL := "a5b8b9"
const GOLD := "dd994b"

func build(a, which: int, config: Dictionary) -> void:
	id = which
	name = config.id
	position = Vector3(config.x,0,-1.47)
	var wide := id==0
	var w := 2.64 if wide else 1.66
	var c := "245953" if wide else "923830"
	var casing: Node3D = a.group(self,Vector3.ZERO,"Castings")
	var m = casing
	for side in [-1,1]:
		a.box(m,Vector3(side*(w/2-0.18),0.11,0),Vector3(0.26,0.22,1.57),IRON)
	a.box(m,Vector3(0,0.24,0),Vector3(w+0.10,0.16,1.56),IRON,"gloss")
	a.box(m,Vector3(0,0.58,0),Vector3(w,0.58,1.34),c,"gloss")
	a.box(m,Vector3(0,0.89,0),Vector3(w+0.04,0.07,1.42),STEEL,"gloss")
	for x in [-0.28,0.28]:
		a.box(m,Vector3(x*w,0.57,0.68),Vector3(w*0.39,0.43,0.038),IRON)
		for j in 5:
			a.box(m,Vector3(x*w,0.42+j*0.074,0.705),Vector3(w*0.35,0.032,0.045),c)
	if wide:
		# Open cast side frames, drive, rollers, sloping delivery board.
		for sign_x in [-1,1]:
			var x: float = sign_x*0.96
			a.box(m,Vector3(x,1.26,-0.09),Vector3(0.31,0.74,1.21),c,"gloss")
			a.box(m,Vector3(x,1.66,-0.09),Vector3(0.34,0.07,1.26),"5ca497")
			for z in [-0.57,0.35]:
				a.round_part(m,Vector3(x,1.735,z),0.06,0.08,STEEL,"gloss")
		for j in 3:
			var z := -0.49+0.38*j
			var y := 1.39 if j==1 else 1.26
			var roller: Node3D = a.group(self,Vector3(0,y,z))
			if j==1:
				drum=roller
			a.round_part(roller,Vector3.ZERO,0.23 if j==1 else 0.145,1.61,[IRON,"d8e1d8","403447"][j],"gloss").rotation.z=PI/2
			for x in [-0.71,0.71]:
				a.round_part(roller,Vector3(x,0,0),0.241 if j==1 else 0.153,0.06,GOLD,"gloss").rotation.z=PI/2
		a.box(drum,Vector3(0,0.23,0),Vector3(1.24,0.02,0.035),"556976")
		a.box(m,Vector3(0.22,1.0,0.54),Vector3(1.23,0.09,0.72),IRON).rotation.x=0.28
		sheets(a,m,Vector3(0.24,1.045,0.65))
		wheel=a.group(self,Vector3(-0.93,0.98,0.78),"Drive")
		for radius in [0.52,0.43]:
			a.ring(wheel,Vector3.ZERO,radius,0.048,"d94c29").rotation.x=PI/2
		for i in 4:
			a.box(wheel,Vector3.ZERO,Vector3(0.93,0.061,0.082),"c64c32").rotation.z=i*PI/4
		a.round_part(wheel,Vector3.ZERO,0.15,0.22,GOLD,"gloss").rotation.x=PI/2
		a.round_part(wheel,Vector3(0,0,0.14),0.077,0.10,IRON).rotation.x=PI/2
		a.round_part(wheel,Vector3(0.32,0,0.13),0.052,0.25,STEEL).rotation.x=PI/2
	else:
		# Tall enclosed press with twin guide posts and a reciprocating platen.
		a.box(m,Vector3(0,1.42,-0.46),Vector3(1.62,1.13,0.43),c)
		for x in [-0.66,0.66]:
			a.round_part(m,Vector3(x,1.405,0.37),0.063,1.03,STEEL,"gloss")
			a.box(m,Vector3(x,1.37,-0.12),Vector3(0.24,1.0,0.51),c)
		a.box(m,Vector3(0,1.86,-0.02),Vector3(1.69,0.32,1.23),c,"gloss")
		a.box(m,Vector3(0,2.04,-0.02),Vector3(1.56,0.056,1.11),"8d2b30")
		for i in 7:
			a.box(m,Vector3(-0.51+i*0.10,2.075,-0.07),Vector3(0.055,0.017,0.62),IRON)
		shuttle=a.group(self,Vector3(0,1.43,0.34))
		a.round_part(shuttle,Vector3(0,0.18,-0.1),0.145,0.43,STEEL,"gloss")
		a.box(shuttle,Vector3.ZERO,Vector3(1.18,0.13,0.73),IRON)
		for i in 7:
			a.box(shuttle,Vector3(-0.49+i*0.162,0,0.372),Vector3(0.08,0.13,0.02),GOLD).rotation.z=-0.43
		sheets(a,m,Vector3(0,0.94,0.45))
	var h := 1.71 if wide else 2.09
	# Raised access panels, screw heads, inspection gauge, dial and feed guides.
	for side in [-1,1]:
		for i in 4:
			var z := -0.54+i*0.34
			a.round_part(m,Vector3(side*(w/2-0.09),0.938,z),0.04,0.05,"aab6be","gloss")
		for y in [0.35,0.79]:
			a.round_part(m,Vector3(side*(w/2-0.078),y,0.705),0.044,0.048,"aab6be").rotation.x=PI/2
	var gauge: Node3D = a.group(m,Vector3(-0.64 if wide else -0.46,h+0.025,0.36))
	gauge.rotation.x=-0.61
	for i in 3:
		a.round_part(gauge,Vector3(0,0,i*0.045),0.176-i*0.026,0.084,[IRON,STEEL,"e4d9b4"][i]).rotation.x=PI/2
	a.box(gauge,Vector3(0.02,0.027,0.139),Vector3(0.014,0.144,0.013),"751f15").rotation.z=-0.5
	if wide:
		for x in [-1.19,1.19]:
			a.box(m,Vector3(x,1.33,-0.08),Vector3(0.095,0.41,1.24),IRON)
			for j in 7:
				a.box(m,Vector3(x,1.55,-0.59+j*0.17),Vector3(0.11,0.035,0.04),STEEL)
		for j in 20:
			var angle := j*PI*0.1
			a.box(wheel,Vector3(0.549*cos(angle),0.549*sin(angle),-0.055),Vector3(0.09,0.069,0.089),"8b989b").rotation.z=angle
	else:
		for j in 4:
			a.box(m,Vector3(0.54,2.081,-0.38+j*0.14),Vector3(0.38,0.068,0.066),STEEL)
		for x in [-0.7,0.7]:
			a.box(m,Vector3(x,1.91,0.615),Vector3(0.035,0.29,0.07),STEEL)
	var panel: Node3D = a.group(m,Vector3(w/2-0.17,h-0.28,0.61))
	panel.rotation.x=-0.42
	a.box(panel,Vector3.ZERO,Vector3(0.46,0.52,0.16),IRON)
	a.box(panel,Vector3(0,0.12,0.09),Vector3(0.33,0.15,0.03),"a2edd4","neon")
	for i in 3:
		a.round_part(panel,Vector3(-0.13+i*0.13,-0.12,0.10),0.048,0.08,["68d6a1","ffc64e","eb4941"][i]).rotation.x=PI/2
	a.round_part(m,Vector3(w/2-0.17,h+0.10,-0.31),0.052,0.24,IRON)
	lamp=a.round_part(self,Vector3(w/2-0.17,h+0.28,-0.31),0.087,0.17,GOLD)
	label=a.sign_text(self,Vector3(0,h+0.53,-0.74),config.name,0.22,a.CREAM,true)
	hitbox=a.pick(self,"m"+str(id),Vector3(0,h*0.5,0.05),Vector3(w,h,1.6),2)
	a.batch_boxes(casing)

func sheets(a, m: Node3D, at: Vector3) -> void:
	var tray: Node3D = a.group(m,at)
	tray.rotation.x=0.22
	for i in 4:
		a.box(tray,Vector3(0,0.025*i,0),Vector3(0.81,0.026,0.5),"f5dfac" if i%2 else "bf996c")
	for i in 3:
		a.box(tray,Vector3(-0.24+0.24*i,0.095,0),Vector3(0.204,0.016,0.4),"785678")
		a.round_part(tray,Vector3(-0.24+0.24*i,0.111,0),0.069,0.018,"f1bd56")

func animate(a, status: String, dt: float) -> void:
	if status=="运转":
		phase += dt*3.1
		if wheel!=null:
			wheel.rotation.z=phase
			drum.rotation.x=-phase*1.6
		else:
			shuttle.position.y=1.42-0.27*pow(sin(phase),4.0)
	var color := "69f3a5" if status=="运转" else "ffc054"
	if status=="故障":
		color="ff405e"
	lamp.material_override=a.finish(color,"neon")
	label.text=("青轮 01" if id==0 else "红匣 02")+" · "+status
