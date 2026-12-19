extends Node3D

const Art = preload("res://scripts/art/studio.gd")
const Worker = preload("res://scripts/art/worker.gd")
const Machine = preload("res://scripts/art/machine.gd")
var a := Art.new()
var actor := Worker.new()
var levels: Array[Node3D] = []
var machines := []
var targets := {}
var panels := []
var facades: Array[Node3D] = []
var shop_pick: Area3D
var neons := []
var fan: Node3D
var pointer: Node3D
var sun := DirectionalLight3D.new()
var environment := Environment.new()
var active := 0
var section := true

func build(cfg: Dictionary) -> void:
	var env_node := WorldEnvironment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_node.environment = environment
	add_child(env_node)
	sun.rotation_degrees = Vector3(-52,-31,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42.0
	add_child(sun)
	for level_name in ["Soi17","Bar","Cellar"]:
		levels.append(a.group(self,Vector3.ZERO,level_name))
	street(levels[0])
	interior(levels[1],1)
	bar(levels[1])
	interior(levels[2],2)
	cellar(levels[2],cfg)
	pointer = a.ring(self,Vector3(0,0.035,0),0.54,0.04,a.GOLD)
	pointer.material_override = a.finish(a.GOLD,"neon")
	show_level(0)

func show_level(to: int) -> void:
	active = to
	for i in levels.size():
		levels[i].visible = i == to
	pointer.visible = false

func portal(p: Node3D, at: Vector3, id: String, text: String, floor_id: int) -> void:
	var root := a.group(p,at,id)
	targets[id] = root
	a.pick(root,id,Vector3(0,1.30,0.08),Vector3(2.08,2.70,1.30),floor_id)
	# Keep the street prompt below and in front of the striped canopy.
	var caption_at := Vector3(0,1.56,0.38) if id=="enter" else Vector3(0,2.38,0)
	a.sign_text(root,caption_at,text,0.268,a.CREAM,true)
	for i in 3:
		a.box(root,Vector3(0,0.036,0.38+i*0.14),Vector3(1.48-i*0.35,0.026,0.065),a.GOLD,"neon")

func street(p: Node3D) -> void:
	a.tiles(p,22,10,true)
	a.box(p,Vector3(0,-0.19,7.55),Vector3(22,0.22,5.0),"494559")
	for i in range(-5,6):
		a.box(p,Vector3(i*2,-0.063,7.4),Vector3(1.0,0.014,0.10),a.CREAM)
		a.box(p,Vector3(i*2,0.0,4.9),Vector3(0.99,0.19,0.2),a.RED)
		a.box(p,Vector3(i*2+1,0,4.9),Vector3(0.97,0.19,0.2),a.CREAM)
	for i in range(-1,2):
		var shop := a.group(p,Vector3(7.12*i,0,-2.25),"Shop"+str(i+1))
		facades.append(shop)
		var wall: String = ["f7b779","f5c999","7eb6a4"][i+1]
		a.box(shop,Vector3(0,2.78,0),Vector3(6.95,5.56,5.7),wall)
		a.box(shop,Vector3(0,5.64,0),Vector3(7.05,0.23,5.95),"9e524a")
		for x in [-2.25,0.0,2.25]:
			a.box(shop,Vector3(x,4.26,2.89),Vector3(1.56,1.52,0.13),a.TEAL)
			a.box(shop,Vector3(x,4.26,2.985),Vector3(1.29,1.28,0.08),"254551","gloss")
			a.box(shop,Vector3(x,4.26,3.04),Vector3(0.055,1.29,0.05),a.CREAM)
			a.box(shop,Vector3(x,3.52,3.06),Vector3(1.88,0.13,0.42),a.CREAM)
		for side in [-1,1]:
			a.box(shop,Vector3(side*2.23,1.29,2.94),Vector3(2.0,1.94,0.18),a.INK)
			a.box(shop,Vector3(side*2.23,1.35,3.04),Vector3(1.81,1.61,0.05),"316165","gloss")
			for k in 4:
				a.box(shop,Vector3(side*2.23,1.48+k*0.16,3.085),Vector3(1.89,0.06,0.08),a.TEAL)
			a.box(shop,Vector3(side*3.33,1.45,2.99),Vector3(0.23,2.9,0.28),a.TEAL)
		for j in 17:
			var stripe: String = a.CREAM if j%2 else [a.TEAL,a.RED,a.GOLD][i+1]
			a.box(shop,Vector3(j*0.4-3.2,2.83,3.55),Vector3(0.4,0.10,1.52),stripe).rotation.x = 0.214
			a.box(shop,Vector3(j*0.4-3.2,2.59,4.28),Vector3(0.4,0.23,0.07),stripe)
		a.box(shop,Vector3(0,1.15,2.96),Vector3(1.99,2.31,0.26),a.INK)
		a.box(shop,Vector3(0,1.16,3.10),Vector3(1.64,2.22,0.08),"675046" if i else "482539")
		a.box(shop,Vector3(0,3.25,4.22),Vector3(4.88,0.82,0.18),a.INK)
		a.sign_text(shop,Vector3(0,3.25,4.34),["MANGO  •  15","SOI   17    /    BAR","LOTUS   19"][i+1],0.43,a.PINK if i==0 else a.CREAM)
		if i == 0:
			shop_pick = a.pick(shop,"building",Vector3(0,3.20,2.75),Vector3(6.92,4.6,0.55),0)
			targets.building = shop
			neons.append(a.lamp(shop,Vector3(0,2.95,4.62),a.PINK,1.0,5.5))
			a.box(shop,Vector3(1.39,1.4,3.17),Vector3(0.98,0.47,0.035),a.CREAM).rotation.z = -0.08
			a.sign_text(shop,Vector3(1.39,1.40,3.21),"今日正常营业",0.14,a.GOLD).rotation.z = -0.08
	fan = a.group(p,Vector3(-2.35,2.19,1.63),"Fan")
	for k in 3:
		a.box(fan,Vector3.ZERO,Vector3(1.08,0.032,0.115),a.WOOD).rotation.y = PI*k/3
	a.round_part(p,Vector3(-2.35,2.43,1.63),0.061,0.51,a.INK)
	for x in [-6.5,-3.41,3.54,5.9]:
		a.plant(p,Vector3(x,0,1.61),1.27)
	for i in 3:
		a.round_part(p,Vector3(-4.55+i*0.48,0.30,3.54),0.19,0.6,a.RED)
		a.round_part(p,Vector3(-4.55+i*0.48,0.42,3.54),0.196,0.10,a.CREAM)
	portal(p,Vector3(0,0,1.55),"enter","▼   进入酒吧",0)

func interior(p: Node3D, index: int) -> void:
	a.tiles(p,12,8)
	for i in 4:
		var axis: Vector3 = [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT][i]
		var side := i%2 == 1
		var w := 8.15 if side else 12.15
		var at := axis*(6.0 if side else 4.0)
		var frame := a.group(p,at)
		frame.rotation.y = -i*PI*0.5
		a.box(frame,Vector3(0,0.135,0),Vector3(w,0.27,0.18),"674842")
		var wall := a.group(frame,Vector3.ZERO)
		panels.append([wall,axis,index])
		a.box(wall,Vector3(0,1.78,0),Vector3(w,3.1,0.15),"f3c996" if index == 1 else "a5b69c")
		a.box(wall,Vector3(0,0.65,0),Vector3(w,0.8,0.18),a.TEAL)
		for y in [1.05,3.29]:
			a.box(wall,Vector3(0,y,0),Vector3(w,0.095,0.26),a.WOOD)
		for x in [-w*0.36,w*0.36]:
			a.box(wall,Vector3(x,1.78,0),Vector3(0.17,3.1,0.22),"c58f6d")
	a.plant(p,Vector3(-5.18,0,-3.08),1.16)
	neons.append(a.lamp(p,Vector3(4.55,2.49,-2.34),a.PINK,1.0,4.6))

func bar(p: Node3D) -> void:
	a.box(p,Vector3(-1.58,0.51,-1.25),Vector3(5.97,1.02,1.0),a.TEAL)
	a.box(p,Vector3(-1.58,1.065,-1.25),Vector3(6.25,0.15,1.3),a.WOOD)
	for i in 4:
		var x := -3.92+i*1.46
		a.round_part(p,Vector3(x,0.34,0.21),0.09,0.68,a.INK)
		a.round_part(p,Vector3(x,0.68,0.21),0.35,0.16,a.RED,"gloss")
		a.round_part(p,Vector3(x,0.042,0.21),0.30,0.084,a.INK)
		a.lamp(p,Vector3(x,2.1,-1.43),a.LIGHT,0.7,2.75)
		a.round_part(p,Vector3(x,2.49,-1.43),0.25,0.19,a.LIGHT,"neon")
		a.round_part(p,Vector3(x,2.98,-1.43),0.025,0.88,a.INK)
	for y in [1.11,1.82]:
		a.box(p,Vector3(-1.47,y,-3.55),Vector3(6.04,0.11,0.54),a.WOOD)
		for j in 16:
			var bottle_color: String = ["8bb975","eea14b","287f79","d45d51"][j%4]
			var x := -4.1+j*0.35
			a.round_part(p,Vector3(x,y+0.23,-3.48),0.091,0.35,bottle_color,"gloss")
			a.round_part(p,Vector3(x,y+0.44,-3.48),0.049,0.11,bottle_color,"gloss")
	a.sign_text(p,Vector3(-1.4,2.83,-3.57),"SOI   17     /     AFTER   FIVE",0.34,a.PINK)
	for u in [2.9,4.72]:
		a.round_part(p,Vector3(u,0.38,1.87),0.095,0.75,a.INK)
		a.round_part(p,Vector3(u,0.79,1.87),0.65,0.12,a.WOOD)
		a.plant(p,Vector3(u,0.86,1.87),0.29)
	a.box(p,Vector3(4.44,0.024,-2.28),Vector3(2.13,0.046,2.82),a.INK)
	for i in 8:
		a.box(p,Vector3(4.44,0.06,-1.05-i*0.34),Vector3(1.75,0.046,0.22),"aa684a" if i<4 else "714542")
	rails(p,false)
	portal(p,Vector3(4.44,0,-1.18),"down","▼   地下工厂",1)
	portal(p,Vector3(0,0,3.05),"exit","↩   回街道",1)

func rails(p: Node3D, upstairs: bool) -> void:
	for side in [-1,1]:
		var x: float = 4.44 + float(side)*1.035
		for i in 4:
			var h := i*0.58 if upstairs else 0.0
			a.round_part(p,Vector3(x,0.49+h,-1.0-i*0.82),0.048,0.94,a.INK)
		var rail := a.box(p,Vector3(x,0.96+(0.87 if upstairs else 0.0),-2.23),Vector3(0.095,0.105,3.12 if upstairs else 2.62),a.BRASS)
		rail.rotation.x = 0.616 if upstairs else 0.0

func cellar(p: Node3D, cfg: Dictionary) -> void:
	for i in 2:
		var machine := Machine.new()
		p.add_child(machine)
		machine.build(a,i,cfg.machines[i])
		machines.append(machine)
		targets["m"+str(i)] = machine
		var x: float = cfg.machines[i].x
		a.lamp(p,Vector3(x,2.68,0.08),a.LIGHT,1.63,4.4)
		a.box(p,Vector3(x,2.97,-1.46),Vector3(1.52,0.09,0.31),a.LIGHT,"neon")
		a.box(p,Vector3(x,3.07,-1.46),Vector3(1.69,0.12,0.42),a.INK)
		a.ring(p,Vector3(x,0.038,-0.02),0.38,0.023,a.CREAM)
	var fittings := a.group(p,Vector3.ZERO,"CellarBackFittings")
	panels.append([fittings,Vector3.FORWARD,2])
	for y in [1.82,2.12,2.42]:
		a.round_part(fittings,Vector3(-1.1,y,-3.64),0.057,8.16,a.TEAL,"gloss").rotation.z = PI/2
	for j in 8:
		var h := (j+1)*0.237
		a.box(p,Vector3(4.44,h/2,-1.03-j*0.34),Vector3(1.99,h,0.345),"b76a46")
		a.box(p,Vector3(4.44,h,-1.0-j*0.34),Vector3(1.96,0.035,0.29),"eb9b66")
	rails(p,true)
	a.sign_text(fittings,Vector3(4.44,2.75,-3.68),"BAR    ↑",0.45,a.PINK)
	portal(p,Vector3(4.44,0,-0.76),"up","▲   回酒吧",2)
	a.box(p,Vector3(-4.85,0.29,2.48),Vector3(1.07,0.58,2.19),a.TEAL)
	a.box(p,Vector3(-5.32,0.76,2.48),Vector3(0.22,0.82,2.19),a.TEAL)
	a.round_part(p,Vector3(-3.93,0.30,3.21),0.28,0.6,a.RED)
	a.sign_text(p,Vector3(-4.91,1.56,2.52),"休息区",0.23,a.CREAM,true)
	for j in 3:
		a.box(p,Vector3(4.85,0.33+j*0.64,2.84),Vector3(1.33,0.62,1.09),"c49058")
		a.box(p,Vector3(4.85,0.33+j*0.64,2.84),Vector3(0.21,0.63,1.11),"f4d098")
	a.sign_text(p,Vector3(4.85,2.22,2.84),"仓储",0.21,a.CREAM,true)
	p.add_child(actor)
	actor.name = cfg.worker_id
	actor.build(a)
	targets.worker = actor

func update_view(cam, selected: String, night: float, dt: float) -> void:
	fan.rotation.y += dt*1.2
	var ray: Vector3 = (cam.position - cam.anchor).normalized()
	if active == 0:
		for shop in facades:
			# Clear foreground façades when looking from behind the row of shops.
			var local_start: Vector3 = shop.to_local(cam.position)
			var local_end: Vector3 = shop.to_local(cam.anchor + Vector3.BACK * 1.2)
			var bounds := AABB(Vector3(-3.5,0,-2.85),Vector3(7,5.8,5.71))
			shop.visible = bounds.intersects_segment(local_start,local_end) == null
		var mask := 1 if facades[1].visible else 0
		if shop_pick.collision_layer != mask:
			shop_pick.collision_layer = mask
	for panel in panels:
		if panel[2] == active:
			var normal: Vector3 = panel[1]
			panel[0].visible = normal.dot(ray) < (0.035 if section else -0.20)
	var track: bool = active == 2 and (selected == "worker" or is_instance_valid(cam.follow))
	for machine in machines:
		machine.clear_sightline(cam.global_position,actor.global_position + Vector3.UP*0.96,track)
	if selected in ["m0","m1","worker"] and active == 2:
		pointer.visible = true
		pointer.position = targets[selected].position + Vector3.UP*0.036
		pointer.scale = Vector3.ONE*(0.91 if selected == "worker" else 2.01)
	else:
		pointer.visible = false
	environment.background_color = Color("e7b489").lerp(Color("153a49"),night)
	environment.ambient_light_color = Color("fff0d9").lerp(Color("88b4cc"),night)
	environment.ambient_light_energy = lerpf(0.61,0.45,night)
	sun.light_color = Color("ffe1b5").lerp(Color("839ad0"),night)
	sun.light_energy = lerpf(1.06,0.33,night)*(0.46 if active==2 else 1.0)
	for light in neons:
		light.light_energy = 0.12 + night * 2.95
