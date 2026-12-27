extends SceneTree
const Scene = preload("res://scenes/main.tscn")
var failures := 0
var game

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ",label)
	else:
		failures += 1
		push_error("FAIL "+label)

func _initialize() -> void:
	call_deferred("run")

func wait_frames(count: int) -> void:
	for frame in count:
		await process_frame

func mouse(at: Vector2, button: int, twice := false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion,true)
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.position = at
		ev.global_position = at
		ev.button_index = button
		ev.pressed = down
		ev.double_click = twice and down
		root.push_input(ev,true)
	await physics_frame
	await physics_frame
	await wait_frames(2)

func world_click(key: String, height: float, twice := false) -> void:
	var node: Node3D = game.town.targets[key]
	var at: Vector2 = game.cam.unproject_position(node.global_position + Vector3.UP*height)
	check(root.get_visible_rect().has_point(at),"M1 visible target "+key)
	await mouse(at,MOUSE_BUTTON_LEFT,twice)

func escape() -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = down
		root.push_input(ev,true)
	await wait_frames(2)

func check_time(label: String) -> void:
	var start: int = game.sim.s.tick
	for frame in 30:
		await process_frame
		if game.sim.s.tick >= start+2:
			break
	check(game.sim.s.tick >= start+2,"M2-02 clock "+label)

func run() -> void:
	root.size = Vector2i(1280,720)
	game = Scene.instantiate()
	root.add_child(game)
	await wait_frames(4)
	var worker_id: int = game.town.actor.get_instance_id()
	var ids: Array = [game.town.machines[0].get_instance_id(),game.town.machines[1].get_instance_id()]
	check(game.level==0 and game.town.levels.size()==6,"M1-01 initial street")
	for key in ["HouseSign","ListeningRoom","StepThrough","Pavement","KerbWater"]:
		check(game.town.levels[0].find_child(key,true,false)!=null,"Sailom exterior "+key)
	for key in ["HouseSign","MusicArchive","Stairwell"]:
		check(game.town.levels[1].find_child(key,true,false)!=null,"Sailom interior "+key)
	await world_click("building",3.41,true)
	check(game.level==1,"Sailom double-click on sign")
	for leg in [["east",4],["cinema",5],["dock",3],["screen",5],["lounge",4],["west",1]]:
		await world_click(leg[0],1.42)
		check(game.level==leg[1],"expanded bar "+leg[0])
	game.handle("exit")
	await wait_frames(3)
	for cycle in 5:
		check(game.cam.projection==Camera3D.PROJECTION_ORTHOGONAL and game.cam.step_index==0,"parallel map")
		check(game.town.shop_pick.collision_layer==1,"M1-04 stable facade")
		await world_click("enter",1.20)
		check(game.level==1,"M1-03 street to bar")
		if game.level!=1:
			break
		await check_time("bar")
		await world_click("down",1.35)
		check(game.level==2,"M1-03 bar to cellar")
		if cycle==0 and game.level==2:
			await world_click("clients",.64)
			check(game.hud.view=="market","M1 lounge pick")
			game.close()
		if game.level!=2:
			break
		check(game.town.machines.size()==2 and game.town.actor.get_instance_id()==worker_id,"M1-05 one worker")
		for i in 2:
			var key := "m"+str(i)
			check(game.town.machines[i].get_instance_id()==ids[i],"M1-05 stable ID "+key)
			await world_click(key,1.22)
			check(game.hud.view==key,"M1-05 picked "+key)
			check(not game.hud.report.visible and game.hud.onsite.visible and game.hud.station==i,"inline machine action")
			var card: Rect2 = game.hud.onsite.get_global_rect()
			var dist: float = game.cam.size
			await mouse(card.get_center(),MOUSE_BUTTON_WHEEL_UP)
			check(absf(card.get_center().x-game.cam.unproject_position(game.town.targets[key].global_position).x)<3.0,"attached to "+key)
			check(game.hud.view==key and game.cam.size==dist,"M1-07 card consumes pointer")
			await escape()
			check(game.hud.view=="","M1-07 ESC closes card")
		await world_click("worker",0.91,true)
		check(game.hud.view=="worker" and game.cam.follow==game.town.actor,"M1-06 double click follow")
		await check_time("worker card")
		await escape()
		check(game.cam.follow==game.town.actor and game.hud.view=="","M1-07 ESC leaves follow active")
		await escape()
		check(game.cam.follow==null,"M1-06 ESC stops follow")
		var left: Vector2 = game.cam.unproject_position(Vector3(-2,0,-1))
		var right: Vector2 = game.cam.unproject_position(Vector3(2,0,-1))
		var front: Vector2 = game.cam.unproject_position(Vector3(2,0,2))
		var front_left: Vector2 = game.cam.unproject_position(Vector3(-2,0,2))
		check(is_equal_approx(right.x,front.x) and is_equal_approx(left.y,right.y) and front.y>right.y,"map axes")
		check(is_equal_approx(right.distance_to(left),front.distance_to(front_left)),"constant scale")
		var pose: Basis = game.cam.transform.basis
		game.cam.zoom(-100)
		game.cam.point_at(game.town.actor,true)
		var snapshot: Dictionary = game.cam.capture()
		check(game.cam.step_index==3 and absf(game.cam.center.x)<=6.01 and absf(game.cam.center.y)<=3.83,"edge clamps")
		game.cam.zoom(100)
		game.cam.restore(snapshot,game.town.actor)
		check(game.cam.step_index==3 and game.cam.follow==game.town.actor and game.cam.transform.basis.is_equal_approx(pose),"restore follow")
		game.cam.restore({"yaw":2.7,"pitch":0.25,"r":3.0,"x":0.1,"y":0.4,"z":1.2},game.town.actor)
		check(game.cam.step_index==0 and game.cam.transform.basis.is_equal_approx(pose),"legacy fixed map")
		game.handle("reset")
		game.handle("cut")
		game.handle("light")
		if cycle == 0:
			await world_click("alley",1.25)
			check(game.level==3,"back door enters loading lane")
			await world_click("return_room",1.25)
			check(game.level==2,"lane returns to dorm")
			await world_click("meal",.82)
			check(game.hud.view=="meal" and game.hud.onsite.visible,"meal action on table")
			await escape()
			await world_click("logbook",2.0)
			check(game.hud.view=="ledger","wall ledger")
			await check_time("ledger")
			await escape()
		await wait_frames(3)
		await world_click("up",1.20)
		check(game.level==1,"M1-03 cellar to bar")
		await world_click("exit",1.35)
		check(game.level==0 and not game.town.actor.is_visible_in_tree() and game.hud.view=="","M1-03 return and clear")
		if game.level!=0:
			break
		game.handle("reset")
		await check_time("street")
	game.handle("enter")
	game.handle("down")
	await wait_frames(3)
	await world_click("alley",1.25)
	await world_click("van",1.0)
	check(game.level==0,"van takes street shortcut")
	game.handle("ledger")
	var first_event: int = game.sim.s.next_event if game.sim.s.pending.is_empty() else game.sim.s.pending.start
	var results: int = game.sim.s.history.size()
	game.handle("rate4")
	for f in 15000:
		if game.sim.s.tick >= first_event+600:
			break
		await process_frame
	check(game.sim.s.tick>=first_event+600 and game.sim.s.history.size()>results and game.sim.s.pending.is_empty(),"M2-02/05 timeout behind ledger")
	game.queue_free()
	await process_frame
	print("Route failures ",failures)
	quit(1 if failures else 0)
