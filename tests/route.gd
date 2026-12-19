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
	check(game.level==0 and game.town.levels.size()==3,"M1-01 initial street")
	for cycle in 5:
		if cycle == 1:
			game.cam.azimuth = PI
			game.cam.place(1.0)
			await wait_frames(3)
			check(game.town.shop_pick.collision_layer==0,"M1-04 hidden facade")
		await world_click("enter",2.38)
		check(game.level==1,"M1-03 street to bar")
		if game.level!=1:
			break
		await check_time("bar")
		await world_click("down",1.35)
		check(game.level==2,"M1-03 bar to cellar")
		if game.level!=2:
			break
		check(game.town.machines.size()==2 and game.town.actor.get_instance_id()==worker_id,"M1-05 one worker")
		for i in 2:
			var key := "m"+str(i)
			check(game.town.machines[i].get_instance_id()==ids[i],"M1-05 stable ID "+key)
			await world_click(key,1.22)
			check(game.hud.view==key,"M1-05 picked "+key)
			var card: Rect2 = game.hud.report.get_global_rect()
			var dist: float = game.cam.radius
			await mouse(card.get_center(),MOUSE_BUTTON_WHEEL_UP)
			await mouse(card.get_center(),MOUSE_BUTTON_LEFT)
			check(game.hud.view==key and game.cam.radius==dist,"M1-07 card consumes pointer")
			await escape()
			check(game.hud.view=="","M1-07 ESC closes card")
		await world_click("worker",0.91,true)
		check(game.hud.view=="worker" and game.cam.follow==game.town.actor,"M1-06 double click follow")
		await check_time("worker card")
		await escape()
		check(game.cam.follow==game.town.actor and game.hud.view=="","M1-07 ESC leaves follow active")
		await escape()
		check(game.cam.follow==null,"M1-06 ESC stops follow")
		game.cam.zoom(-100.0)
		game.cam.mouse_drag(Vector2(450,950),true)
		check(game.cam.elevation<=1.34 and game.cam.radius==2.0,"M1-02 orbit limits")
		game.handle("reset")
		game.handle("cut")
		game.handle("light")
		if cycle == 0:
			game.handle("ledger")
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
