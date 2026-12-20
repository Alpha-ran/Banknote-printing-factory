extends Node3D

const Art = preload("res://scripts/art/studio.gd")
const Worker = preload("res://scripts/art/worker.gd")
const Machine = preload("res://scripts/art/machine.gd")
var print_room := preload("res://scripts/art/print_room.gd").new()
var a := Art.new()
var cast := preload("res://scripts/art/bar_cast.gd").new()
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
var rear_sign: Label3D
var return_sign: Label3D
var street_sign: Label3D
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
	bar(levels[1])
	cellar(levels[2],cfg)
	pointer = a.ring(self,Vector3(0,0.035,0),0.54,0.04,a.GOLD)
	pointer.material_override = a.finish(a.GOLD,"neon")
	show_level(0)

func show_level(to: int) -> void:
	active = to
	for i in levels.size():
		levels[i].visible = i == to or (to==3 and i==2)
	print_room.lane_view(to==3)
	rear_sign.visible=to==2
	return_sign.visible=to==3
	street_sign.visible=to==3
	pointer.visible = false

func portal(p: Node3D, at: Vector3, id: String, text: String, floor_id: int) -> void:
	var root := a.group(p,at,id)
	targets[id] = root
	a.pick(root,id,Vector3(0,1.30,0.08),Vector3(2.08,2.70,1.30),floor_id)
	# Keep the street prompt below and in front of the striped canopy.
	var caption_at := Vector3(0,1.20,0.49) if id=="enter" else Vector3(0,1.42,0.12)
	if id=="down":
		caption_at=Vector3(0,1.31,.31)
	var arrow:Label3D=a.sign_text(root,caption_at,text,.34 if id=="down" else .48,"ffd395" if id=="down" else "ffe8af",true)
	arrow.no_depth_test=true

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
		a.sign_text(shop,Vector3(0,3.25,4.36),["MANGO  •  15","SOI   17    /    BAR","LOTUS   19"][i+1],0.43,a.PINK if i==0 else a.CREAM)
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
	portal(p,Vector3(0,0,1.55),"enter","↑",0)

func bar(p: Node3D) -> void:
	var packed:=load("res://models/Bar.glb") as PackedScene
	if packed==null:
		push_error("Missing Blender bar")
		return
	var hall:=packed.instantiate()
	p.add_child(hall)
	p.add_child(cast)
	cast.build(a)
	for part in ["BarSides","Parquet","Taproom","BottleLibrary","Bandstand","Stairwell","Snooker","Booths","IndoorGarden"]:
		if hall.find_child(part,true,false)==null:
			push_error("Missing bar group "+part)
	panels.append([hall.find_child("BarSides",true,false),Vector3.RIGHT,1])
	a.sign_text(p,Vector3(-1.12,3.05,-4.72),"SOI 17   •   สายลม   /   AFTER FIVE",0.294,"ffb1c1")
	a.sign_text(p,Vector3(-7.28,0.92,-2.68),"17",0.30,"351c28")
	for x in [-3.71,-1.25,1.21]:
		a.lamp(p,Vector3(x,2.06,-2.68),"ffb368",1.62,3.32)
	for x in [-7.41,-3.29,3.29,7.41]:
		a.lamp(p,Vector3(x,1.62,3.59),"ffa766",1.38,2.88)
	a.lamp(p,Vector3(-7.32,2.77,-2.82),"ff4e79",2.66,4.18)
	a.lamp(p,Vector3(7.6,2.02,-1.78),"78ffdb",1.97,3.83)
	a.lamp(p,Vector3(4.44,1.98,-1.02),"ffc885",.62,2.25)
	neons.append(a.lamp(p,Vector3(-1.13,2.68,-4.16),"ff4476",1.0,4.18))
	portal(p,Vector3(4.44,0,-1.18),"down","↓",1)
	portal(p,Vector3(0,0,5.12),"exit","←",1)
	print("SOI17_BAR_LOADED ",hall.get_child_count())

func cellar(p: Node3D, cfg: Dictionary) -> void:
	p.add_child(print_room)
	print_room.build(a)
	var reception:=a.group(p,Vector3(7.05,0,1.86),"ClientTable")
	targets["clients"]=reception
	a.pick(reception,"clients",Vector3.UP*.66,Vector3(4.22,1.54,2.32),2)
	a.lamp(p,Vector3(7.06,2.66,1.68),"ffbd7a",1.74,4.01)
	targets.meal=a.group(p,Vector3(-2.94,0,3.66),"Meal")
	a.pick(targets.meal,"meal",Vector3.UP*.62,Vector3(1.98,1.24,.94),2)
	targets.logbook=a.group(p,Vector3(11.26,0,3.98),"Logbook")
	a.pick(targets.logbook,"logbook",Vector3.UP*1.55,Vector3(.98,3.1,2.84),2)
	for key in ["alley","return_room","van"]:
		var spot:=Vector3(-8.274,0,10.174) if key=="van" else Vector3(-8.83,0,7.74)
		var anchor: Node3D=a.group(p,spot,key)
		targets[key]=anchor
		a.pick(anchor,key,Vector3.UP*1.11,Vector3(4.42 if key=="van" else 1.55,2.22,2.05 if key=="van" else 1.22),2 if key=="alley" else 3)
	rear_sign=a.sign_text(p,Vector3(-8.83,.91,7.74),"↓",.45,"adffdc",true)
	return_sign=a.sign_text(p,Vector3(-8.83,.91,7.74),"↑",.45,"adffdc",true)
	rear_sign.no_depth_test=true
	return_sign.no_depth_test=true
	street_sign=a.sign_text(p,Vector3(-8.274,2.19,10.38),"→",.47,"ffe6ac",true)
	var sides := print_room.find_child("Sides",true,false)
	if sides!=null:
		panels.append([sides,Vector3.RIGHT,2])
	for i in 2:
		var machine := Machine.new()
		p.add_child(machine)
		machine.build(a,i,cfg.machines[i],print_room)
		machines.append(machine)
		targets["m"+str(i)] = machine
		var x: float = cfg.machines[i].x
		a.lamp(p,Vector3(x,2.95,-2.19),"ffca80" if i==0 else "91e3d3",1.26,4.1)
		a.ring(p,Vector3(x,0.038,-2.57),0.38,0.023,a.CREAM)
	portal(p,Vector3(10.65,0,-0.76),"up","↑",2)
	p.add_child(actor)
	actor.name = cfg.worker_id
	actor.build(a)
	targets.worker = actor

func update_view(_cam, selected: String, night: float, dt: float) -> void:
	fan.rotation.y += dt*1.2
	if active>=2:
		print_room.spin(dt)
	for panel in panels:
		if panel[2] == active or (active==3 and panel[2]==2):
			var normal: Vector3 = panel[1]
			panel[0].visible = normal.z<0.0 or (section and normal.z==0.0)
	if selected in ["m0","m1","worker"] and active == 2:
		pointer.visible = true
		pointer.position = targets[selected].position + Vector3.UP*0.036
		pointer.scale = Vector3.ONE*(0.91 if selected == "worker" else 2.01)
	else:
		pointer.visible = false
	environment.background_color = Color("25283b").lerp(Color("111526"),night)
	environment.ambient_light_color = Color("fff0d9").lerp(Color("88b4cc"),night)
	environment.ambient_light_energy = lerpf(0.61,0.45,night)
	sun.light_color = Color("ffe1b5").lerp(Color("839ad0"),night)
	if active==2:
		environment.ambient_light_color = Color("bfd9cf").lerp(Color("78a6b6"),night)
		environment.ambient_light_energy=lerpf(0.52,0.347,night)
	sun.light_energy = lerpf(1.06,0.33,night)*(0.39 if active==2 else 1.0)
	if active==1:
		environment.ambient_light_color=Color("ffdfc6").lerp(Color("b1a8d9"),night)
		environment.ambient_light_energy=lerpf(0.56,0.39,night)
		sun.light_energy=lerpf(0.64,0.22,night)
	for light in neons:
		light.light_energy = 0.12 + night * 2.95
