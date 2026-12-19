extends Node3D
# Pivots at feet, hips, shoulders and neck. One skeleton substitute for the greybox.
var body: Node3D
var head: Node3D
var brow: Node3D
var limbs: Array[Node3D] = []
var drink: Node3D
var shelf: Node3D
var stride := 0.0
var timer := 0.0

func build(a) -> void:
	body = a.group(self, Vector3(0,0.68,0), "Hips")
	a.ball(body,Vector3(0,0.30,0),Vector3(0.51,0.65,0.35),a.GOLD,"toon")
	a.box(body,Vector3(0,0.20,0.16),Vector3(0.38,0.48,0.06),a.TEAL,"toon")
	a.box(body,Vector3(0,0.10,0.198),Vector3(0.21,0.13,0.02),"175452","toon")
	a.box(body,Vector3(0,0.23,0.20),Vector3(0.13,0.05,0.02),a.CREAM)
	for s in [-1,1]:
		a.box(body,Vector3(s*0.13,0.47,0.105),Vector3(0.044,0.25,0.047),a.TEAL,"toon")
		var leg: Node3D = a.group(body,Vector3(s*0.112,0.03,0))
		limbs.append(leg)
		a.round_part(leg,Vector3(0,-0.30,0),0.092,0.56,"37324a","toon")
		a.ball(leg,Vector3(0,-0.623,0.045),Vector3(0.205,0.17,0.32),a.INK,"toon")
		var arm: Node3D = a.group(body,Vector3(s*0.264,0.51,0))
		limbs.append(arm)
		a.round_part(arm,Vector3(0,-0.10,0),0.095,0.21,a.GOLD,"toon")
		a.round_part(arm,Vector3(0,-0.30,0),0.064,0.21,"d98555","toon")
		a.ball(arm,Vector3(0,-0.415,0.02),Vector3(0.17,0.18,0.17),"f3ad70","toon")
	head = a.group(body,Vector3(0,0.59,0),"Head")
	a.ball(head,Vector3(0,0.18,0.02),Vector3(0.415,0.44,0.39),"e89b60","toon")
	a.ball(head,Vector3(0,0.255,-0.05),Vector3(0.46,0.38,0.42),a.INK,"toon")
	for i in 6:
		a.ball(head,Vector3(-0.16+i*0.064,0.336+sin(i*3.1)*0.025,0.105),Vector3(0.15,0.16,0.17),a.INK,"toon")
	for s in [-1,1]:
		a.ball(head,Vector3(s*0.199,0.165,0.0),Vector3(0.097,0.124,0.08),"dd8859","toon")
		a.ball(head,Vector3(s*0.077,0.184,0.195),Vector3(0.084,0.084,0.043),a.CREAM,"toon")
		a.ball(head,Vector3(s*0.073,0.182,0.214),Vector3(0.037,0.056,0.021),a.INK,"toon")
		brow = a.box(head,Vector3(s*0.083,0.244,0.194),Vector3(0.105,0.028,0.032),a.INK,"toon")
		brow.rotation.z = s*0.18
	a.ball(head,Vector3(0,0.142,0.214),Vector3(0.066,0.055,0.05),"c97251","toon")
	a.box(head,Vector3(0,0.084,0.188),Vector3(0.094,0.016,0.025),a.INK,"toon").rotation.z = -0.065
	drink = a.group(self, Vector3(0.28,0.99,0.41),"Tea")
	a.round_part(drink,Vector3.ZERO,0.07,0.20,"df7a34","gloss")
	a.round_part(drink,Vector3.UP*0.1,0.079,0.026,a.CREAM)
	a.round_part(drink,Vector3.UP*0.18,0.01,0.18,a.RED).rotation.z = -0.18
	shelf = drink.duplicate() as Node3D
	get_parent().add_child(shelf)
	shelf.position = Vector3(-3.93,0.70,3.21)
	shelf.visible = false
	a.pick(self,"worker",Vector3.UP*0.85,Vector3(0.70,1.75,0.54),2)

func pose(at: Vector3, motion: Vector3, state: String, dt: float, speed: int) -> void:
	timer += dt
	position = at
	var walking := state == "walk"
	var working := state == "work"
	var tea := state == "rest" or state == "idle"
	drink.visible = tea
	shelf.visible = not tea
	var heading := 0.0
	if walking and motion.length_squared() > 0.0000001:
		heading = atan2(motion.x,motion.z)
	elif working:
		heading = PI
	elif walking:
		heading = rotation.y
	rotation.y = lerp_angle(rotation.y,heading,1.0-exp(-11.0*dt*speed))
	stride += minf(motion.length(),0.36) * 5.75
	var swing := sin(stride)*0.45 if walking else 0.0
	body.position.y = 0.68 + absf(swing)*0.06 + sin(timer*3.0)*0.005
	limbs[0].rotation.x = swing
	limbs[2].rotation.x = -swing
	limbs[1].rotation.x = -swing
	limbs[3].rotation.x = -1.15 if tea else swing
	if working:
		limbs[1].rotation.x = -1.0 + sin(timer*6.0)*0.21
		limbs[3].rotation.x = -1.15 - sin(timer*6.0)*0.2
	head.rotation.y = sin(timer*1.8)*0.56 if tea else 0.0
	head.rotation.x = -0.36 + maxf(0.0,sin(timer*0.96))*0.32 if tea else -0.14
	brow.position.y = 0.244 + pow(maxf(0.0,sin(timer*2.3)),6.0)*0.034
