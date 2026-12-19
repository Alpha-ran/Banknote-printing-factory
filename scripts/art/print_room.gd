extends Node3D
var rotor: Node3D
var a
const DARK := "23303b"
const BRASS := "bd8449"
const STEEL := "728689"

func build(art) -> void:
	a=art
	var env: Node3D = a.group(self,Vector3.ZERO,"Foundry")
	var rng := RandomNumberGenerator.new()
	rng.seed=1719
	# Cool concrete and two worn work bays.
	for i in 12:
		for j in 8:
			a.box(env,Vector3(i-5.5,-0.008,j-3.5),Vector3(0.993,0.026,0.993),["596d69","637572","5e716e","687973"][rng.randi_range(0,3)])
	for i in 110:
		a.box(env,Vector3(rng.randf_range(-5.8,5.8),0.007,rng.randf_range(-3.7,3.7)),Vector3(rng.randf_range(0.025,0.18),0.002,0.019),"465b5c" if i%3 else "90a096").rotation.y=rng.randf_range(-1.2,1.2)
	for x in [-2.35,1.8]:
		a.box(env,Vector3(x,0.016,-1.45),Vector3(3.18,0.019,2.21),DARK)
		for i in 13:
			a.box(env,Vector3(x-1.44+i*0.24,0.03,-0.43),Vector3(0.12,0.012,0.135),"dcac50").rotation.y=-0.45
		for side in [-1,1]:
			a.box(env,Vector3(x+side*1.63,0.012,-1.14),Vector3(0.053,0.008,2.77),"d5ae66")
			a.box(env,Vector3(x+side*1.14,0.012,0.24),Vector3(1.02,0.008,0.053),"d5ae66")
	for i in 3:
		var x := -2.8+i*2.8
		a.box(env,Vector3(x,0.016,3.45),Vector3(2.71,0.025,0.29),DARK)
		for k in 22:
			a.box(env,Vector3(x-1.25+k*0.12,0.033,3.45),Vector3(0.051,0.012,0.25),STEEL)
	for x in [-5.65,-3.94,-0.33,3.28,5.67]:
		a.box(env,Vector3(x,1.65,-3.68),Vector3(0.245,3.3,0.37),"344b54")
		for y in [0.25,2.93]:
			a.box(env,Vector3(x,y,-3.68),Vector3(0.32,0.28,0.47),DARK)
	# Louvered windows and independent light strips.
	for x in [-2.18,1.49]:
		a.box(env,Vector3(x,2.08,-3.78),Vector3(3.18,1.67,0.16),DARK)
		for i in 6:
			a.box(env,Vector3(x-1.27+0.51*i,2.08,-3.68),Vector3(0.465,1.48,0.045),"3b7579" if i%3 else "498e91","gloss")
		for i in 4:
			a.box(env,Vector3(x,1.48+0.395*i,-3.63),Vector3(3.12,0.049,0.09),DARK)
		a.box(env,Vector3(x,2.86,-3.25),Vector3(2.21,0.17,0.35),DARK)
		a.box(env,Vector3(x,2.84,-3.055),Vector3(1.98,0.068,0.06),"b6ffe8","neon")
	for j in 2:
		var y := 3.1+j*0.19
		a.round_part(env,Vector3(-1.12,y,-3.51),0.072,8.96,BRASS if j else STEEL,"gloss").rotation.z=PI/2
		for i in 8:
			a.round_part(env,Vector3(-5.2+1.14*i,y,-3.51),0.095,0.086,DARK).rotation.z=PI/2
	a.box(env,Vector3(-0.29,2.41,-3.03),Vector3(1.94,0.65,0.14),"311f38")
	a.sign_text(env,Vector3(-0.29,2.43,-2.93),"十七號印務",0.29,"ff80ab")
	for y in [2.14,2.67]:
		a.box(env,Vector3(-0.29,y,-2.95),Vector3(1.84,0.031,0.031),"db3765","neon")
	a.lamp(self,Vector3(-0.3,2.54,-2.4),"ff4475",1.13,2.48)
	a.lamp(self,Vector3(-4.14,2.27,1.14),"58d7c7",1.26,3.25)
	a.box(env,Vector3(-4.81,2.22,-3.62),Vector3(1.31,1.48,0.22),DARK)
	rotor=a.group(self,Vector3(-4.81,2.22,-3.42))
	a.ring(env,rotor.position,0.56,0.052,STEEL).rotation.x=PI/2
	for i in 4:
		a.box(rotor,Vector3.ZERO,Vector3(0.95,0.15,0.046),STEEL).rotation.z=i*PI/4
	a.round_part(rotor,Vector3.ZERO,0.115,0.16,BRASS).rotation.x=PI/2
	for i in 8:
		a.box(env,Vector3(4.44,(i+1)*0.237+0.025,-0.87-i*0.34),Vector3(1.94,0.036,0.049),"e7b252")
	workshop(env)
	a.batch_boxes(env)

func workshop(env: Node3D) -> void:
	# Material racks, bundles and a hand trolley.
	for x in [-5.47,-4.42]:
		for z in [-2.43,-0.79]:
			a.box(env,Vector3(x,0.96,z),Vector3(0.075,1.92,0.075),BRASS)
	for j in 3:
		var y := 0.22+j*0.69
		a.box(env,Vector3(-4.94,y,-1.62),Vector3(1.22,0.08,1.79),DARK)
		for i in 2:
			for k in 5:
				a.box(env,Vector3(-4.94,y+0.09+k*0.064,-2.03+0.82*i),Vector3(0.85,0.058,0.63),"e5c89c" if k%2 else "fae8c2")
	for i in 3:
		a.round_part(env,Vector3(-5.36+0.42*i,0.31,0.17),0.193,0.61,["b98c58","718d83","a94e42"][i],"gloss")
		a.round_part(env,Vector3(-5.36+0.42*i,0.62,0.17),0.21,0.05,STEEL)
	# Upholstered bench and table with a thermos.
	for j in 3:
		a.box(env,Vector3(-4.87,0.635,1.8+j*0.69),Vector3(0.85,0.19,0.66),"28645d")
		a.box(env,Vector3(-5.31,0.94,1.8+j*0.69),Vector3(0.24,0.69,0.67),"245853")
	a.round_part(env,Vector3(-3.93,0.565,3.21),0.37,0.07,"925333")
	a.round_part(env,Vector3(-4.13,0.83,3.2),0.085,0.46,"ac4033")
	a.round_part(env,Vector3(-4.13,1.08,3.2),0.09,0.06,STEEL)
	for i in 2:
		for j in 2:
			a.round_part(env,Vector3(4.01+i*1.47,0.145,1.91+j*1.31),0.149,0.096,DARK).rotation.z=PI/2
	a.box(env,Vector3(4.74,0.34,2.57),Vector3(1.88,0.14,1.78),STEEL)
	for i in 2:
		for j in 2:
			for k in range(1+(i+j)%2):
				var x := 4.3+i*0.87
				var y := 0.69+0.57*k
				var z := 2.15+0.85*j
				a.box(env,Vector3(x,y,z),Vector3(0.81,0.54,0.78),"b48351" if i else "92643f")
				a.box(env,Vector3(x,y,z),Vector3(0.103,0.55,0.79),"e0b37a")
				a.box(env,Vector3(x+0.21,y,z+0.4),Vector3(0.21,0.14,0.017),"f6ddad")
	for z in [1.89,3.23]:
		a.round_part(env,Vector3(5.61,0.87,z),0.037,1.13,DARK)
	a.box(env,Vector3(5.61,1.42,2.56),Vector3(0.09,0.09,1.45),BRASS)
	a.sign_text(env,Vector3(4.75,1.92,2.6),"仓储  ·  17",0.21,a.CREAM,true)

func spin(dt: float) -> void:
	rotor.rotation.z-=dt*1.42
