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
var rain := ShaderMaterial.new()
var windows := []
var shop_pick: Area3D
var neons := []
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
	for level_name in ["Soi17","Bar","Cellar","LaneDoors","Supper","Cinema"]:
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
	# Keep the street prompt clear of the hanging lamps and the shop sign.
	var caption_at := Vector3(0,1.20,0.49) if id=="enter" else Vector3(0,1.42,0.12)
	if id=="down":
		caption_at=Vector3(0,1.31,.31)
	var arrow:Label3D=a.sign_text(root,caption_at,text,.34 if id=="down" else .48,"ffd395" if id=="down" else "ffe8af",true)
	arrow.no_depth_test=true

func lettering(p: Node3D, at: Vector3, words: String, size: float, tint: String, tilt:=0.0) -> void:
	var letters: Label3D=a.sign_text(p,at,words,size,tint)
	letters.rotation.x=-tilt
	letters.outline_size=0
	letters.font_size=84
	letters.pixel_size=size/84.0
	letters.double_sided=false

func house_title(p: Node3D, anchor: Vector3, unit: float) -> void:
	# The raised Thai lettering occupies the right panel of the brass frame.
	lettering(p,anchor+Vector3(1.95,.094,.232)*unit,"สายลม",.295*unit,"ffe1ae",.38)

func street(p: Node3D) -> void:
	var packed:=load("res://models/Frontage.glb") as PackedScene
	if packed==null:
		push_error("Missing Blender street")
		return
	var front:=packed.instantiate()
	p.add_child(front)
	for part in ["Shophouses","Balcony","ServiceDetails","ListeningRoom","HouseSign","Pavement","StepThrough","ListeningPost","Neighbours"]:
		if front.find_child(part,true,false)==null:
			push_error("Missing shop group "+part)
	var shop:=a.group(p,Vector3(0,0,.68),"Facade")
	shop_pick=a.pick(shop,"building",Vector3(0,3.1,0),Vector3(6.92,5.95,.57),0)
	targets.building=shop
	house_title(p,Vector3(0,3.204,1.706),1.07)
	lettering(p,Vector3(-7.12,3.15,.899),"มะม่วง   •   MANGO   15",.365,"edd19f")
	lettering(p,Vector3(7.12,3.15,.899),"ขายยา    LOTUS   19",.36,"d1e7c9")
	lettering(p,Vector3(-3.278,2.003,.903),"17",.172,"ffe1b4")
	lettering(p,Vector3(-2.034,.85,2.535),"LIVE",.18,"ffe1b4",.32)
	lettering(p,Vector3(-2.034,.653,2.61),"AFTER FIVE",.096,"b3dfc5",.32)
	lettering(p,Vector3(-2.034,.434,2.68),"17:00",.123,"ffc879",.32)
	for side in [-1,1]:
		windows.append(a.lamp(p,Vector3(side*1.132,1.83,1.23),"ffab60",.7,2.95))
		windows.append(a.lamp(p,Vector3(side*2.171,1.52,1.062),"ff9544",.6,2.12))
	for x in [-7.13,-5.45,5.41]:
		windows.append(a.lamp(p,Vector3(x,1.64,1.97),"f8be79",.48,3.28))
	windows.append(a.lamp(p,Vector3(2.063,1.11,2.713),"ff9650",.32,1.61))
	neons.append(a.lamp(p,Vector3(-.27,3.29,2.278),"fb5968",.7,2.11))
	neons.append(a.lamp(p,Vector3(3.37,2.88,2.474),"68e1cb",.6,2.27))
	var water:=MeshInstance3D.new()
	var film:=PlaneMesh.new()
	film.size=Vector2(24,2.0)
	water.mesh=film
	water.name="KerbWater"
	water.position=Vector3(0,-.127,6.3)
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.shader=preload("res://scripts/art/pavement.gdshader")
	water.material_override=rain
	p.add_child(water)
	portal(p,Vector3(0,0,1.55),"enter","↑",0)
	print("SOI17_FRONTAGE_LOADED ",front.get_child_count())

func bar(p: Node3D) -> void:
	var packed:=load("res://models/Bar.glb") as PackedScene
	if packed==null:
		push_error("Missing Blender bar")
		return
	var hall:=packed.instantiate()
	p.add_child(hall)
	p.add_child(cast)
	cast.build(a)
	for part in ["BarSides","Parquet","Taproom","BottleLibrary","Bandstand","Stairwell","Snooker","Booths","IndoorGarden","HouseSign","MusicArchive"]:
		if hall.find_child(part,true,false)==null:
			push_error("Missing bar group "+part)
	panels.append([hall.find_child("BarSides",true,false),Vector3.RIGHT,1])
	house_title(p,Vector3(-1.12,3.128,-4.842),.94)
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
	portal(p,Vector3(8.85,0,.97),"east","→",1)
	for i in [4,5]:
		var wing:Node3D=levels[i]
		hall.find_child("EastHall" if i==4 else "SoundRoom",true,false).reparent(wing,false)
		for x in [-6.7,0,6.7]:
			a.lamp(wing,Vector3(x,2.23,-2.41),"ffbc77" if i==4 else "fab071",1.65,4.7)
			a.lamp(wing,Vector3(x,2.13,3.04),"ffad65" if i==4 else "83dacc",1.37,4.28)
		neons.append(a.lamp(wing,Vector3(-3.72,2.56,-4.29),"ff4978",1.17,4.8))
		neons.append(a.lamp(wing,Vector3(5.71,2.73,-3.75),"55ffe1",1.67,4.6))
		portal(wing,Vector3(-8.85,0,.97),"west" if i==4 else "lounge","←",i)
	portal(levels[4],Vector3(8.85,0,.97),"cinema","→",4)
	portal(levels[5],Vector3(6.44,0,5.07),"dock","↓",5)
	portal(levels[3],Vector3(-2.35,0,7.78),"screen","↑",3)
	portal(levels[0],Vector3(-5.76,0,3.85),"outside","↓",0)
	targets.outside.hide()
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
	if active==0:
		rain.set_shader_parameter("night",night)
		rain.set_shader_parameter("map_height",_cam.size)
		rain.set_shader_parameter("tilt_sin",_cam.basis_up.z * -1.0)
		for light in windows:
			light.light_energy=lerpf(.48,1.94,night)
	if active in [2,3]:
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
	if active==0:
		environment.ambient_light_color=Color("e5e3dd").lerp(Color("9fb7d6"),night)
		environment.ambient_light_energy=lerpf(.54,.31,night)
		sun.light_energy=lerpf(.88,.29,night)
	if active in [1,4,5]:
		environment.ambient_light_color=Color("ffdfc6").lerp(Color("b1a8d9"),night)
		environment.ambient_light_energy=lerpf(0.56,0.39,night)
		sun.light_energy=lerpf(0.64,0.22,night)
	for light in neons:
		light.light_specular=.06
		light.light_energy=.14+night*1.78
