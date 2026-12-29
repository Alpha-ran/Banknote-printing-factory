extends Node3D

const Simulation = preload("res://scripts/core/simulation.gd")
const SaveSlot = preload("res://scripts/core/save_slot.gd")
const District = preload("res://scripts/art/district.gd")
const MapCamera = preload("res://scripts/camera/orbit.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const EXITS := [{"enter":1,"outside":3},{"exit":0,"down":2,"east":4},{"up":1,"alley":3},{"return_room":2,"van":0,"screen":5},{"west":1,"cinema":5},{"lounge":4,"dock":3}]
var sim := Simulation.new()
var slot := SaveSlot.new()
var town := District.new()
var cam := MapCamera.new()
var hud := Hud.new()
var level := 0
var selected := ""
var lighting := -1
var request := {}
var last_change := -1000
var last_click := Vector2(-10000,-10000)
var stage := preload("res://scripts/art/chapter_stage.gd").new()
var wings:=preload("res://scripts/art/second_stage.gd").new()
var sandbox
var last_phase:="~"
var roam:=preload("res://scripts/art/roam.gd").new()
var journey:=preload("res://scripts/art/journey.gd").new()
var preview_only := false

func _ready() -> void:
	if sim.s.is_empty():
		get_tree().quit(1)
		return
	sim.s.seed=randi_range(1,100000000)
	preview_only = "--m1" in OS.get_cmdline_user_args()
	add_child(town)
	town.build(sim.cfg)
	stage.build(town)
	wings.build(town)
	town.actor.position = sim.position()
	add_child(cam)
	add_child(hud)
	hud.build(town.a.font)
	hud.command.connect(handle)
	add_child(journey)
	add_child(roam)
	if preview_only:
		hud.tip.text = "巡视预览"
		hud.set_preview()
		lighting = 0
	hud.toast("巷尾十七号  ·  固定酒吧开局")
	present(0.0)
	if "--verify-second" in OS.get_cmdline_user_args() and OS.get_environment("GITHUB_ACTIONS")=="true":
		add_child(preload("res://scripts/qa/second_run.gd").new())
		return
	if "--verify-seven" in OS.get_cmdline_user_args() and OS.get_environment("GITHUB_ACTIONS")=="true":
		add_child(preload("res://scripts/qa/seven_run.gd").new())
		return
	if "--verify-shift" in OS.get_cmdline_user_args() and OS.get_environment("GITHUB_ACTIONS")=="true":
		add_child(preload("res://scripts/verify_shift.gd").new())
		return
	if "--check-pack" in OS.get_cmdline_user_args():
		if town.machines.size() != 2 or not town.actor.is_inside_tree() or sim.cfg.machines.size()!=2:
			get_tree().quit(1)
			return
		print("SOI17_PACK_OK ",ProjectSettings.get_setting("application/config/version"))
		get_tree().quit()

func _process(delta: float) -> void:
	if journey.active:return
	if preview_only:
		sim.remainder += delta*10.0
		while sim.remainder >= 1.0:
			sim.remainder -= 1.0
			sim.preview_step()
	else:
		sim.advance(delta)
	present(delta)

func present(dt: float) -> void:
	direct()
	var old := town.actor.position
	var point := old.lerp(sim.position(),1.0-exp(-17.0*dt*int(sim.s.speed)))
	town.actor.pose(point,point-old,"idle" if sim.s.tick<sim.s.story.pause_until else sim.s.state,dt,int(sim.s.speed))
	var upstairs:bool=town.cast.update(sim,dt)
	town.actor.visible=not upstairs
	if level==2 and sim.s.pending.get("kind","")=="tea":
		town.actor.joints.IcedTea.visible=true
		town.actor.shelf.visible=false
		town.actor.joints.ArmL.rotation.x=-.31
		town.actor.joints.ForearmL.rotation.x=-1.47-.27*sin(town.cast.clock*2)
	cam.advance(dt)
	for i in 2:
		town.machines[i].animate(town.a,sim.status(i),dt*int(sim.s.speed))
	var night := sim.night() if lighting == -1 else float(lighting)
	town.update_view(cam,selected,night,dt)
	if stage.sync(town,sim.s,dt):
		town.actor.visible=false
	wings.sync(town,sim,dt)
	if level in [2,3]:
		town.print_room.shift(sim)
	if not sim.message.is_empty():
		hud.toast(sim.message)
		sim.message = ""
	var anchor := Vector2(-1,-1)
	if town.targets.has(selected):
		var at: Vector3 = town.targets[selected].global_position
		if not cam.is_position_behind(at):
			if selected in ["m0","m1"]:
				at.z+=1.15
			anchor = cam.unproject_position(at)
	hud.refresh(sim,cam,level,lighting,town.section,dt,anchor)
	hud.chapter_refresh(sim,level)

func travel(key: String) -> void:
	var locked:bool=sim.s.chapter.has("act2") and sim.s.chapter.get("ending")=="shut"
	if (locked and key not in ["outside","van"]) or (not locked and key=="outside"):
		return
	if not EXITS[level].has(key):
		return
	request.clear()
	last_change = Time.get_ticks_msec()
	close()
	if level==2 and sim.s.chapter.has("act2") and sim.s.chapter.resigned:
		sim.assign(-1)
	level = EXITS[level][key]
	town.show_level(level)
	cam.go(level)
	if level==2 and key!="return_room":
		cam.point_at(town.actor,true)
	if key=="van":
		hud.toast("曼谷   /   2010")

func close() -> void:
	hud.show_view("")
	selected = ""

func choose(key: String, twice: bool) -> void:
	if sim.campaign.held(sim.s):
		if key=="lease" and sim.s.chapter.phase=="lease":
			handle("n_open")
		return
	if key.begins_with("spot_") and sim.s.chapter.has("act2") and wings.valid_click(town,key):
		chapter_action(key)
	elif EXITS[level].has(key):
		travel(key)
	elif key == "building" and level == 0:
		if twice:
			travel("enter")
		else:
			selected = key
			hud.toast("↑")
	elif level==2 and key=="clients" and not preview_only:
		if hud.view=="market":
			close()
		else:
			handle("market")
	elif level==2 and key=="logbook":
		if preview_only:
			hud.toast(sim.time_text()+"  ·  交班记录")
		else:
			handle("ledger")
	elif level==2 and key=="meal":
		if selected=="meal":
			close()
			return
		selected=key
		cam.follow=null
		hud.show_view(key)
		hud.toast("阿猜：「打抛饭加煎蛋，辣椒我自己放。」")
	elif level == 2 and key in ["worker","m0","m1"]:
		if key=="worker":
			cam.point_at(town.actor,twice or cam.follow==town.actor)
		else:
			cam.follow=null
			if selected==key:
				close()
				return
		selected = key
		hud.show_view(key)
	else:
		close()

func handle(key: String) -> void:
	if journey.active:return
	if key in ["n_third","n_preview3"] and not preview_only:
		request.clear()
		journey.start(sim.s if key=="n_third" else {})
		return
	if key.begins_with("n_"):
		if not preview_only:
			chapter_action(key.substr(2))
		return
	if sim.campaign.held(sim.s) and key not in ["reset","closer","wider","save","load","read_load","read_backup","confirm_backup","close"]:
		return
	if EXITS[level].has(key):
		travel(key)
		return
	if preview_only and key in ["job0","job1","fix0","fix1","rest","tea","skip","ledger","load","save","rate1","rate2","rate4","orders","accept0","accept1","market","deal0","deal1"]:
		return
	match key:
		"scene_event":
			if sim.s.pending.is_empty():
				return
			if level==5:
				travel("lounge")
			if level==4:
				travel("west")
			if level==3:
				travel("return_room")
			if level==0:
				travel("enter")
			if level==2 and sim.s.pending.kind!="tea":
				travel("up")
			elif level==1 and sim.s.pending.kind=="tea":
				travel("down")
			close()
			cam.reset_view()
		"worker","m0","m1":
			choose(key,false)
		"close":
			close()
		"accept0","accept1":
			if hud.view=="orders" and sim.take_order(int(key.right(1))):
				hud.show_view("orders")
		"deal0","deal1":
			if hud.view=="market" and sim.sign_deal(int(key.right(1))):
				hud.show_view("market")
		"ledger","load","orders","market":
			selected = ""
			hud.show_view(key)
		"confirm_backup":
			hud.show_view("backup")
		"save":
			var ok := slot.write(sim,level,cam.capture(),lighting,town.section)
			hud.toast("已保存当前班次" if ok else "保存失败，请检查可用空间")
		"read_load","read_backup":
			var restored := slot.restore(sim,key=="read_backup")
			if restored.is_empty():
				hud.toast("存档缺失或校验失败，已保留当前进度")
				return
			request.clear()
			close()
			level = restored.level
			town.show_level(level)
			town.section = restored.cut
			town.actor.position = sim.position()
			cam.go(level)
			cam.restore(restored.camera,town.actor)
			lighting = restored.light
			last_phase="~"
			hud.toast("已恢复班次")
		"follow":
			if level == 2:
				cam.point_at(town.actor,true)
		"focus":
			if town.targets.has(selected):
				cam.focus_subject(town.targets["enter" if selected=="building" else selected])
		"reset":
			cam.reset_view()
		"closer":
			cam.zoom(-1)
		"wider":
			cam.zoom(1)
		"cut":
			town.section = not town.section
		"light":
			lighting = (lighting+1)%2 if preview_only else ((lighting+2)%3)-1
		"meal_break":
			if level==2 and selected=="meal" and not preview_only:
				sim.assign(-1)
				close()
				hud.toast("阿猜去休息区用餐，到达后恢复体力。")
				sim.message=""
		"job0","job1","rest":
			sim.assign(-1 if key=="rest" else int(key.right(1)))
		"fix0","fix1":
			sim.repair(int(key.right(1)))
		"rate1","rate2","rate4":
			sim.s.speed = int(key.right(1))
		"tea","skip":
			sim.respond(hud.shown_offer,key=="tea")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if journey.active:journey.persist()
		request.clear()

func _unhandled_input(event: InputEvent) -> void:
	if journey.active:return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.double_click and Time.get_ticks_msec()-last_change < 450 and last_click.distance_to(event.position) < 10.0:
					return
				last_click = event.position
				var origin := cam.project_ray_origin(event.position)
				request = {"ray":cam.project_ray_normal(event.position),"origin":origin,
					"level":level,"position":event.position,"double":event.double_click}
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				cam.zoom(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_E:
			roam.use()
		elif event.keycode==KEY_TAB or (event.keycode==KEY_ESCAPE and hud.drawer):
			hud.toggle_menu()
		elif event.is_action_pressed("focus_target"):
			handle("focus")
		elif event.is_action_pressed("reset_view"):
			handle("reset")
		elif event.is_action_pressed("toggle_light"):
			handle("light")
		elif event.is_action_pressed("toggle_cut"):
			handle("cut")
		elif event.keycode == KEY_ESCAPE:
			if not hud.view.is_empty():
				close()
			elif is_instance_valid(cam.follow):
				cam.follow = null
			else:
				close()

func _physics_process(_delta: float) -> void:
	if journey.active:return
	if request.is_empty():
		return
	var click := request
	request = {}
	if click.level != level:
		return
	# A task marker may share a surface with a permanent interaction (the client table).
	# Test the visible screen-space ring first, including its floating diamond.
	if sim.s.chapter.has("act2") and click.has("position"):
		var hit_key:=""
		var nearest:=INF
		for key in wings.marks:
			var mark:Node3D=wings.marks[key][0]
			if not mark.is_visible_in_tree():
				continue
			var point:Vector2=click.position
			var base:=cam.unproject_position(mark.global_position)
			var top:=cam.unproject_position(wings.marks[key][2].global_position)
			var distance:=point.distance_to(Geometry2D.get_closest_point_to_segment(point,base,top))
			if distance<nearest and distance<=maxf(19.0,cam.unproject_position(mark.global_position+Vector3.RIGHT*.53).distance_to(base)):
				nearest=distance
				hit_key="spot_"+key
		if not hit_key.is_empty():
			choose(hit_key,click.double)
			return
	var ray := PhysicsRayQueryParameters3D.create(click.origin,click.origin+click.ray*90.0,1 << level)
	ray.collide_with_areas = true
	ray.collide_with_bodies = false
	var space := get_world_3d().direct_space_state
	var hidden: Array[RID] = []
	# Visibility may update a frame ahead of physics.
	for i in town.targets.size()+1:
		ray.exclude = hidden
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			break
		if hit.collider.is_visible_in_tree():
			choose(hit.collider.get_meta("key",""),click.double)
			return
		hidden.append(hit.rid)
	close()
	roam.floor_click(click.origin,click.ray)

func frame(to:int,at:Vector2,zoom:int) -> void:
	request.clear()
	close()
	level=to
	town.show_level(level)
	cam.go(level)
	cam.step_index=zoom
	cam.aim=at if zoom!=0 else cam.home()
	cam.frame_map()

func store_chapter() -> bool:
	var success:=slot.write(sim,level,cam.capture(),lighting,town.section)
	if success and sim.campaign.checkpoint!="":
		var snap:=SaveSlot.new()
		snap.path="user://seven-"+sim.campaign.checkpoint+".sav"
		success=snap.write(sim,level,cam.capture(),lighting,town.section)
	if not success:
		hud.toast("七夜存档失败，请检查存储空间")
		if OS.get_environment("GITHUB_ACTIONS")=="true":
			print("SEVEN_SAVE_FAILED ",sim.s.chapter.phase," ",cam.capture()," valid chapter=",sim.campaign.valid(sim.s)," worker=",slot.valid_worker(sim.s,sim)," events=",slot.valid_events(sim.s,sim)," accounts=",slot.valid_accounts(sim.s,sim)," orders=",slot.valid_order(sim.s,sim))
	else:
		sim.campaign.checkpoint=""
	sim.campaign.dirty=false
	return success

func chapter_action(key:String) -> void:
	if key in ["start","resume","continue2"]:
		if not sim.s.chapter.is_empty() or level!=0:
			return
		var fresh:=Simulation.new()
		var campaign_slot:=SaveSlot.new()
		campaign_slot.path="user://sailom.sav" if key=="continue2" else "user://seven.sav"
		if key!="start":
			var old:=campaign_slot.restore(fresh)
			if old.is_empty():
				old=campaign_slot.restore(fresh,true)
			if old.is_empty() or fresh.s.chapter.is_empty():
				hud.toast("找不到有效的七夜存档")
				return
			frame(old.level,Vector2.ZERO,0)
			cam.restore(old.camera,town.actor)
			lighting=old.light
			town.section=old.cut
		else:
			fresh.s.seed=randi_range(1,100000000)
			fresh.campaign.start(fresh)
		sandbox=sim
		sim=fresh
		slot=campaign_slot
		town.actor.position=sim.position()
		last_phase="~"
		direct()
		return
	if sim.s.chapter.is_empty():
		return
	if key=="leave" and sim.campaign.allowed(sim,key):
		if not store_chapter():
			return
		sim=sandbox if sandbox!=null else Simulation.new()
		sandbox=null
		slot=SaveSlot.new()
		last_phase="~"
		frame(0,Vector2.ZERO,0)
		town.actor.position=sim.position()
		return
	if key.begins_with("jump") and sim.campaign.allowed(sim,key):
		var snap:=SaveSlot.new()
		snap.path="user://seven-"+key.substr(4)+".sav"
		var restored:=snap.restore(sim)
		if restored.is_empty():
			hud.toast("此夜存档缺失或校验失败")
			return
		last_phase="~"
		frame(restored.level,Vector2.ZERO,0)
		town.actor.position=sim.position()
		sim.campaign.dirty=true
		direct()
		return
	if not sim.campaign.choose(sim,key):
		return
	if sim.s.chapter.has("act2"):
		if key=="second":
			slot.path="user://sailom.sav"
		if key in ["second","next2"]:
			frame(0 if sim.s.chapter.ending=="shut" or sim.s.chapter.act2.night==7 else 1,Vector2.ZERO,0)
		direct()
		return
	if key in ["open","rush","next","listen","rescue"]:
		frame(2,Vector2.ZERO,0)
	elif key=="wait":
		frame(1,Vector2(2,.83),1)
	elif key=="work":
		frame(2,Vector2.ZERO,0)
	elif key in ["bench","fan","stage"]:
		if key=="stage":
			frame(1,Vector2(-5.3,2.33),2)
		else:
			frame(2,Vector2(-8.7,-2.73) if key=="fan" else Vector2(4.8,2.7),2)
	direct()

func direct() -> void:
	if sim.s.chapter.is_empty():
		return
	var c:Dictionary=sim.s.chapter
	if c.has("act2"):
		if c.phase!="" and last_phase!=c.phase:
			close()
			hud.drawer=false
			hud.nav.hide()
			request.clear()
		last_phase=c.phase
		if sim.campaign.dirty:
			store_chapter()
		return
	if last_phase!=c.phase:
		last_phase=c.phase
		if c.phase!="":
			close()
			hud.drawer=false
			hud.nav.hide()
			request.clear()
		match c.phase:
			"power","tape","song":
				frame(1,Vector2(-5.3,1.66),2)
			"dorm","repair_trust":
				frame(2,Vector2(-8.7,-2.55),3)
			"cake":
				frame(1,Vector2(2.1,.6),3)
			"lease","call","table","copy","host","audit","sign","end","replay","key":
				frame(1,Vector2(2.13,-1.53),3)
			"rescue":
				frame(3,Vector2(-4.5,-6.88),2)
			"upgrade":
				frame(1,Vector2.ZERO,0)
	if sim.campaign.dirty:
		store_chapter()
