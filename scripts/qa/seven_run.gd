extends Node
# Exercise the same route in the source project and in the sealed Mac app.
var evidence: String
var game
var failed:=false
var frames:=0
func _ready() -> void:
	if OS.get_environment("GITHUB_ACTIONS")!="true":
		get_tree().quit(2)
		return
	game=get_parent()
	game.set_process(false)
	evidence="res://build/evidence"
	if not OS.has_feature("editor"):
		evidence=OS.get_environment("RUNNER_TEMP").path_join("soi17-seven")
		if not evidence.is_absolute_path() or DirAccess.make_dir_recursive_absolute(evidence)!=OK:
			get_tree().quit(2)
			return
	call_deferred("run")

func verify(ok:bool,why:String) -> void:
	if not ok:
		failed=true
		push_error("SEVEN "+why)

func shot(label:String) -> void:
	game.hud.duration=0
	game.present(0.0)
	for i in 34:
		game.stage.sync(game.town,game.sim.s,.1)
	# The editor also needs a layout pass for its reference screenshots.
	if OS.has_feature("editor"):
		await get_tree().process_frame
	await get_tree().process_frame
	game.present(0.0)
	await RenderingServer.frame_post_draw
	var window:=get_tree().root
	var texture:=window.get_texture()
	var img:=texture.get_image()
	if img==null or img.is_empty():
		verify(false,"empty framebuffer "+label)
		get_tree().quit(1)
		return
	var pixels:=img.get_size()
	# The macOS ViewportTexture reports points, not necessarily the backing pixel size.
	# Check the actual readback and its decoded JPEG, never the texture metadata.
	var fits:=pixels==window.size or pixels==window.size*2
	if OS.has_feature("editor"):
		fits=pixels==Vector2i(1280,720)
	if not fits or pixels.x<640 or pixels.y<360:
		verify(false,"frame "+label+" pixels="+str(pixels)+" window="+str(window.size))
		get_tree().quit(1)
		return
	if frames==0:
		print("SEVEN_CAPTURE window=",window.size," pixels=",pixels)
	var path:=evidence.path_join(str(pixels.x)+"-"+label+".jpg")
	var err:=img.save_jpg(path,.84 if not OS.has_feature("editor") else .78)
	if err!=OK:
		verify(false,path+" "+error_string(err))
		get_tree().quit(1)
		return
	var saved:=Image.new()
	var result:=saved.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))
	if result!=OK or saved.get_size()!=pixels:
		verify(false,"JPEG round trip "+label+" "+error_string(result))
		get_tree().quit(1)
		return
	frames+=1
	print("FRAME ",path," ",game.sim.s.chapter.get("phase","free")," ",game.sim.s.cash)

func pick(k:String) -> void:
	game.handle("n_"+k)
	if k in ["solo","crew","lian","khun","shut"]:
		print("SEVEN_END ",game.sim.s.chapter.ending)
		if OS.get_environment("GITHUB_ACTIONS")=="true":
			var snap:=preload("res://scripts/core/save_slot.gd").new()
			snap.path="user://handoff-"+k+".sav"
			verify(snap.write(game.sim,game.level,game.cam.capture(),game.lighting,game.town.section),"second fixture "+k)
	game.present(0.0)

func tick(n:int) -> void:
	for i in n:
		game.sim.step()
	game.town.actor.position=game.sim.position()
	game.present(0.0)

func run() -> void:
	print("SEVEN_DRIVER ",OS.get_name()," ",DisplayServer.get_name()," ",RenderingServer.get_video_adapter_name())
	await shot("84-street")
	game.handle("enter")
	await shot("85-bar")
	game.cam.step_index=3
	game.cam.aim=Vector2(4.41,2.03)
	await shot("86-cellar-door")
	game.handle("down")
	game.cam.reset_view()
	await shot("87-floor")
	game.handle("alley")
	game.cam.reset_view()
	await shot("88-lane")
	game.handle("return_room")
	game.handle("up")
	game.handle("exit")
	game.cam.reset_view()
	for key in ["enter","exit","down","up","alley","return_room","van"]:
		verify(game.hud.buttons[key].text in ["↑","↓","→","←"],"navigation "+key)
	pick("start")
	var g=game.sim
	g.s.seed=17
	var c:Dictionary=g.s.chapter
	await shot("51-lease")
	pick("open")
	game.choose("m1",false)
	game.handle("job1")
	tick(113)
	await shot("52-red")
	tick(150)
	await shot("53-call")
	pick("rush")
	tick(210)
	await shot("54-cake")
	verify(game.town.cast.cake.is_visible_in_tree() and game.town.cast.cake.name=="BakeryBox","sealed box")
	var review:=Camera3D.new()
	game.add_child(review)
	review.current=true
	game.hud.ui.hide()
	var at:Vector3=game.town.cast.cake.global_position
	review.position=at+Vector3(.66,.77,1.25)
	review.look_at(at+Vector3(0,.18,0))
	review.fov=42
	await shot("89-box")
	game.cam.current=true
	game.hud.ui.show()
	review.queue_free()
	pick("cancel")
	tick(57)
	await shot("55-meet")
	for n in range(1,8):
		if n>1:
			if n==6:
				game.frame(2,Vector2(7.05,-.71),3)
				await shot("90-lounge")
				for actor in ["Seat0","Seat5"]:
					verify(game.town.cast.people[actor].is_visible_in_tree(),"lounge "+actor)
				game.choose("clients",false)
				verify(game.hud.view=="market","click clients")
				await shot("91-partners")
				verify("每夜限选一份" in game.hud.card_body.text and "同时完成" not in game.hud.card_body.text,"one commission notice")
				game.close()
				game.cam.reset_view()
			tick(500)
			if n==2:
				verify(not g.s.pending.is_empty(),"ambient missing")
				game.handle("scene_event")
				await shot("56-ambient")
			if not g.s.pending.is_empty():
				g.respond(g.s.pending.id,true)
			tick(1100)
			match n:
				2:
					await shot("57-table")
					pick("keep")
					await shot("58-som")
				3:
					await shot("60-host")
					pick("street")
				4:
					await shot("61-power")
					pick("light")
					await shot("62-song")
				5:
					await shot("63-dorm")
					pick("post")
				6:
					await shot("64-audit")
					pick("prove")
				7:
					await shot("65-final")
					pick("look")
					await shot("70-key")
					pick("listen")
		verify(c.done and c.night==n,"objective "+str(n))
		if game.level==1:
			game.handle("down")
		for i in [1,0]:
			for attempt in 12:
				if g.campaign.count_batch(g.s,i)==3:
					break
				if g.s.fault[i]:
					g.repair(i)
				if g.s.fatigue>790:
					g.assign(-1)
					tick(440)
				g.assign(i)
				tick(410)
			verify(g.campaign.count_batch(g.s,i)==3,"quota "+str(i))
		pick("book")
		pick("review")
		pick("close")
		if n==2:
			pick("fan")
			await shot("59-fan")
		if n==4:
			pick("stage")
		verify(g.s.last_day==n,"close")
		var saved:Dictionary=game.slot.read_checked(game.slot.path,g)
		verify(not saved.is_empty() and saved.state==g.s,"round trip "+str(n))
		if n<7:
			pick("next")
	verify(g.s.cash>=30000 and c.rent==27000,"independent renewal possible")
	await shot("66-sign")
	for route in ["solo","lian","crew"]:
		pick(route)
		verify(game.sim.s.chapter.ending==route,route)
		await shot({"solo":"67-solo","lian":"68-lian","crew":"69-crew"}[route])
		pick("jumpfinal")
		verify(game.sim.s.chapter.phase=="sign","reopen")
	pick("crew")
	pick("replay")
	pick("jump3")
	for n in range(3,8):
		tick(1590)
		match n:
			3: pick("club")
			4: pick("light")
			5: pick("post")
			6: pick("prove")
			7:
				pick("look")
				pick("listen")
		for i in [0,1]:
			for attempt in 12:
				if g.campaign.count_batch(g.s,i)==3:
					break
				if g.s.fault[i]:
					g.repair(i)
				if g.s.fatigue>790:
					g.assign(-1)
					tick(440)
				g.assign(i)
				tick(410)
		pick("book")
		pick("review")
		pick("close")
		if n==4:
			pick("stage")
		if n<7:
			pick("next")
	pick("khun")
	verify(game.sim.s.chapter.ending=="khun","nightclub route")
	await shot("83-khun")
	pick("replay")
	pick("jump2")
	verify(game.sim.s.chapter.night==2 and game.sim.s.chapter.clues==0,"replay")
	# A second, deliberately poor run exercises the other blocking and rescue night.
	pick("book")
	pick("leave")
	pick("start")
	pick("open")
	game.handle("job1")
	tick(350)
	pick("rush")
	tick(200)
	pick("work")
	tick(300)
	verify(game.sim.s.chapter.extra=="won","work beats deadline")
	for n in range(1,9):
		if n>1:
			tick(1590)
			match n:
				2:
					pick("sell")
					await shot("71-sell")
				3:
					await shot("72-copy")
					pick("skipcopy")
					tick(560)
					pick("club")
				4:
					pick("press")
					tick(230)
				5:
					await shot("74-mend")
					pick("pledge")
					tick(560)
					pick("hide")
				6:
					await shot("75-lookup")
					pick("lookup")
				7:
					pick("look")
					await shot("76-empty")
					pick("listen")
				8:
					await shot("78-rescue")
					pick("rescue")
		pick("book")
		if n==1:
			await shot("80-book")
		pick("review")
		pick("close")
		if n==4:
			await shot("73-tape")
			pick("tape")
		if n in [2,4]:
			if n==2:
				await shot("81-upgrade")
			pick("bench")
			if n==2:
				await shot("82-bench")
		verify(game.sim.s.last_day==n,"short shift "+str(n))
		if n==7:
			await shot("77-short")
		if n<8:
			pick("next")
	pick("shut")
	verify(game.sim.s.chapter.ending=="shut","closure")
	await shot("79-closed")
	print("SEVEN_OK ",frames," failures ",failed)
	get_tree().quit(1 if failed else 0)
