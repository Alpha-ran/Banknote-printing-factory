extends Node
# Invoked only by the cloud QA launch. Never open a player's save.
var game
var out: String
var failed := false
var root: Window
var native := OS.get_name()=="macOS"

func _ready() -> void:
	game = get_parent()
	root = get_tree().root
	game.set_process(false)
	out = OS.get_environment("RUNNER_TEMP").path_join("soi17-qa")
	if not out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(out)!=OK:
		get_tree().quit(2)
		return
	game.slot.path = out.path_join("isolated-test.sav")
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if ok:
		print("SHIFT PASS ",message)
	else:
		failed = true
		push_error("SHIFT FAIL "+message)

func settle() -> void:
	game.present(0.0)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw

func photo(label: String) -> void:
	if native and label not in ["01-board","03-ledger","04-next-day"]:
		return
	await settle()
	var frame := root.get_texture().get_image()
	check(frame != null and not frame.is_empty() and frame.save_png(out.path_join(label+".png"))==OK,label)

func press_button(label: String) -> void:
	await settle()
	for node in game.hud.ui.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and node.text==label:
			var pos: Vector2 = node.get_global_rect().get_center()
			check(root.get_visible_rect().has_point(pos),"visible "+label)
			var move := InputEventMouseMotion.new()
			move.position = pos
			move.global_position = pos
			root.push_input(move,true)
			for down in [true,false]:
				var ev := InputEventMouseButton.new()
				ev.position = pos
				ev.global_position = pos
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = down
				root.push_input(ev,true)
			await settle()
			return
	check(false,"button missing "+label)

func pick_station(i: int) -> void:
	await settle()
	var at: Vector2=game.cam.unproject_position(game.town.machines[i].global_position+Vector3.UP*1.22)
	for down in [true,false]:
		var ev:=InputEventMouseButton.new()
		ev.position=at
		ev.global_position=at
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=down
		root.push_input(ev,true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await settle()
	check(game.hud.station==i and game.hud.onsite.visible and not game.hud.report.visible,"world station "+str(i))
	await press_button("派阿猜值守")

func run() -> void:
	print("QA_DRIVER ",DisplayServer.get_name()," ",RenderingServer.get_video_adapter_name()," ",root.size)
	await press_button("进酒吧 →")
	check(game.level==1,"bar")
	await press_button("下楼去工厂 ↓")
	check(game.level==2,"factory")
	await press_button("今日加单")
	await photo("01-board")
	await press_button("双店联单")
	await press_button("关闭")
	await pick_station(0)
	check(game.sim.s.order.get("status")=="active" and game.sim.s.task==0,"dispatch")
	if failed:
		get_tree().quit(1)
		return
	await press_button("管理")
	await press_button("阿猜")
	await press_button("跟随")
	check(game.cam.follow==game.town.actor,"follow")
	game.handle("close")
	game.cam.zoom(-2)
	for f in 90:
		if native:
			game._process(1.0/30.0)
			if f==45:
				await settle()
			continue
		await get_tree().process_frame
		game._process(1.0/30.0)
		await RenderingServer.frame_post_draw
		if f%3!=0:
			continue
		var img := root.get_texture().get_image()
		if img==null or img.save_png(out.path_join("walk-%03d.png"%int(f/3)))!=OK:
			check(false,"walk frames")
			break
	check(game.sim.s.state=="work","arrival")
	game.cam.zoom(2)
	game._process(37.0)
	check(game.sim.s.cash==3240 and game.sim.s.paid==[1,0],"jade paid")
	await press_button("管理")
	await press_button("存档")
	check(FileAccess.file_exists(game.slot.path),"save")
	await pick_station(1)
	game._process(22.0)
	check(game.sim.s.cash==3540 and game.sim.s.order.get("status")=="won","switch and bonus")
	await photo("02-delivery")
	await press_button("管理")
	await press_button("读档")
	await press_button("确认读取")
	check(game.sim.s.cash==3240 and game.sim.s.paid==[1,0] and game.sim.s.order.get("status")=="active","reload")
	await pick_station(1)
	game._process(22.0)
	check(game.sim.s.cash==3540 and game.sim.s.ledger.size()==3,"replay once")
	await press_button("婉拒")
	await press_button("休息")
	await press_button("管理")
	await press_button("账本")
	await photo("03-ledger")
	check(game.hud.view=="ledger" and game.sim.s.history.size()==1 and game.sim.s.task==-1,"ledger and rest")
	game.handle("close")
	game.handle("reset")
	game.handle("worker")
	game.handle("follow")
	game.handle("close")
	# The 5.71 m return route needs 43 fixed steps. Check arrival, with a bounded timeout.
	for n in 180:
		if not native or n%30==0:
			await get_tree().process_frame
		if n==0:
			game.cam.zoom(-3)
		game._process(1.0/30.0)
		if n in [10,50,95]:
			await photo("turn-%03d"%n)
		if game.sim.s.state=="rest":
			print("SHIFT rest after ",n+1," frames")
			await photo("turn-rest")
			break
	check(game.sim.s.state=="rest" and game.cam.follow==game.town.actor,"rest and fixed follow")
	game.handle("reset")
	game.handle("up")
	await photo("return-bar")
	game.handle("exit")
	await photo("return-street")
	check(game.level==0 and game.cam.follow==null,"exit and release camera")
	game.handle("rate4")
	await settle()
	var start_tick: int = game.sim.s.tick
	var nodes0 := get_tree().get_node_count()
	var objects0 := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var memory0 := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	var times: Array[int] = []
	# Keep one-second simulation inputs, sampling the rendered frame every six inputs.
	var renders := 12 if native else 120
	for n in renders:
		await get_tree().process_frame
		var start := Time.get_ticks_usec()
		for sample in int(720/renders):
			game._process(1.0)
		await RenderingServer.frame_post_draw
		times.append(Time.get_ticks_usec()-start)
	times.sort()
	print("SHIFT DAY frames=",renders," steps=720 p50_us=",times[int(renders/2)]," p95_us=",times[int(renders*0.95)]," nodes=",nodes0,"->",get_tree().get_node_count()," objects=",objects0,"->",int(Performance.get_monitor(Performance.OBJECT_COUNT))," static_bytes=",memory0,"->",int(Performance.get_monitor(Performance.MEMORY_STATIC)))
	check(game.sim.s.tick-start_tick==28800 and game.sim.s.last_day==1 and game.sim.s.cash==3095,"24h close")
	await photo("04-next-day")
	if not failed:
		print("SOI17_SHIFT_OK")
	get_tree().quit(1 if failed else 0)
