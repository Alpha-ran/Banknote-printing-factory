extends Node
var root:Window
var evidence:String

var game
var g
var c:Dictionary
var d:Dictionary
var checks:=0
var shots:=0
var failed:=false
var route:String

func _ready()->void:
	if OS.get_environment("GITHUB_ACTIONS")!="true":
		get_tree().quit(2)
		return
	game=get_parent()
	game.set_process(false)
	root=get_tree().root
	evidence="res://build/second"
	if not OS.has_feature("editor"):
		evidence=OS.get_environment("RUNNER_TEMP").path_join("soi17-second")
		if not evidence.is_absolute_path() or DirAccess.make_dir_recursive_absolute(evidence)!=OK:
			get_tree().quit(2)
			return
	call_deferred("run")

func test(ok:bool,why:String)->void:
	checks+=1
	if not ok and not failed:
		failed=true
		push_error("SECOND_FAIL "+route+" "+why+" "+str(d))
		get_tree().quit(1)

func shot(id:String)->void:
	game.hud.duration=0
	game.present(.1)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty():
		test(false,"no frame "+id)
		return
	var pixels:=image.get_size()
	var fits:=pixels==root.size or pixels==root.size*2
	if OS.has_feature("editor"):
		fits=pixels==Vector2i(1280,720)
	test(fits and pixels.x>=640 and pixels.y>=360,"pixels "+id)
	var path:=evidence.path_join(id+".jpg")
	test(image.save_jpg(path,.86)==OK,"jpeg "+id)
	var saved:=Image.new()
	test(saved.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))==OK and saved.get_size()==pixels,"JPEG readback "+id)
	if shots==0:
		print("SECOND_CAPTURE window=",root.size," pixels=",pixels)
	# Small review frames are also readable through the private workflow log.
	image.resize(640,360,Image.INTERPOLATE_LANCZOS)
	var preview:=Marshalls.raw_to_base64(image.save_jpg_to_buffer(.67))
	print("::group::Scene proof ",id)
	for offset in range(0,preview.length(),4000):
		print("PROOF ",id," ",preview.substr(offset,4000))
	print("::endgroup::")
	shots+=1
	print("SECOND_FRAME ",id)

func choose(k:String)->void:
	if failed:
		return
	if k!="book":
		test(g.campaign.allowed(g,k),"menu "+k+" "+c.phase)
	else:
		test(c.phase=="","open plan "+c.phase)
	game.handle("n_"+k)
	game.present(.05)
	if k!="leave":
		test(g.campaign.valid(g.s),"schema after "+k)
		test(game.slot.read_checked(game.slot.path,g).get("state",{})==g.s,"disk "+k)

func visit(k:String)->void:
	var dest:int=g.campaign.second.venue(c,k)
	for i in 6:
		if game.level==dest:
			break
		var paths:Array=[["","enter","enter","enter","enter","enter"],["exit","","down","down","east","east"],["up","up","","alley","up","up"],["van","return_room","return_room","","screen","screen"],["west","west","west","cinema","","cinema"],["lounge","lounge","dock","dock","lounge",""]]
		game.handle(("outside" if dest==3 else "van") if route=="shut" else paths[game.level][dest])
		game.present(.05)
	test(game.level==dest,"reach "+k)
	test(game.town.targets["spot_"+k].is_visible_in_tree(),"marker "+k)

func click_marker(k:String)->void:
	await get_tree().process_frame
	await get_tree().physics_frame
	var point:Vector2=game.cam.unproject_position(game.town.targets["spot_"+k].global_position)
	test(root.get_visible_rect().has_point(point),"screen "+k)
	for down in [true,false]:
		var mouse:=InputEventMouseButton.new()
		mouse.position=point
		mouse.global_position=point
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.pressed=down
		root.push_input(mouse,true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	test(c.phase=="ii_here" and d.spot==k,"mouse "+k)
	print("SECOND_MOUSE ",route," ",k," ",point)

func spot(k:String,action:String)->void:
	if failed:
		return
	visit(k)
	if route in ["solo","shut"] and k in ["album","desk","return_photo","show","pay","van2","photo","invite","left","stall","lamp","mail","bowl","mic"]:
		await click_marker(k)
	else:
		game.choose("spot_"+k,false)
	game.present(.05)
	test(c.phase=="ii_here" and d.spot==k,"pick "+k)
	choose(action)

func run()->void:
	print("SECOND_DRIVER ",OS.get_name()," ",DisplayServer.get_name()," ",RenderingServer.get_video_adapter_name())
	await get_tree().process_frame
	for ending in ["solo","crew","lian","khun","shut"]:
		route=ending
		var snap:=preload("res://scripts/core/save_slot.gd").new()
		snap.path="user://handoff-"+route+".sav"
		g=preload("res://scripts/core/simulation.gd").new()
		var restored:=snap.restore(g)
		test(not restored.is_empty(),"first ending fixture")
		if failed:
			return
		game.sim=g
		game.slot=preload("res://scripts/core/save_slot.gd").new()
		game.slot.path="user://seven.sav"
		c=g.s.chapter
		test(c.ending==route and c.phase=="end","handoff")
		var cash:int=g.s.cash
		var old:int=c.night
		choose("second")
		d=c.act2
		test(g.s.cash==cash+(350 if c.tool=="stage" and route!="shut" else 0) and c.night==old+1,"no duplicate contribution")
		var demo:bool=route=="solo"
		var trained:bool=route in ["crew","lian"]
		for n in range(1,8):
			test(d.night==n and c.phase=="ii_open","night "+str(n))
			choose("ii_back")
			if failed:
				return
			match n:
				1:
					if demo:
						await shot("01-main")
						visit("phone")
						await shot("02-supper")
						await get_tree().physics_frame
						await get_tree().physics_frame
						var at:Vector2=game.cam.unproject_position(game.town.targets.spot_phone.global_position)
						for down in [true,false]:
							var mouse:=InputEventMouseButton.new()
							mouse.position=at
							mouse.global_position=at
							mouse.button_index=MOUSE_BUTTON_LEFT
							mouse.pressed=down
							root.push_input(mouse,true)
						await get_tree().physics_frame
						await get_tree().physics_frame
						test(c.phase=="ii_here","phone mouse")
						await shot("03-answer")
						choose("hear")
					else:
						if route=="shut":
							game.handle("enter")
							test(game.level==0,"locked")
							await shot("11-stall")
						await spot("phone","hear")
					await spot("long","names")
				2:
					visit("show")
					if demo or route=="shut":
						await shot("04-cinema" if demo else "12-screen")
					await spot("show","project")
					await spot("right","fade")
					await spot("left","same")
					test(d.mismatch and d.mix==2 and c.phase=="ii_here","misaligned tape")
					choose("later")
					test(d.mix==3,"both channels")
					await spot("file","archive")
				3:
					if trained:
						await spot("chairs","street2")
						await spot("lead","aunt")
						await spot("duet","dao")
					else:
						await spot("invite","club2")
					test(d.helper==trained,"rehearsal")
				4:
					if route=="khun":
						test(g.market_block(0)!="","exclusive")
					if g.s.cash>=1000:
						choose("book")
						choose("reserve")
						choose("release")
						choose("reserve")
						choose("ii_back")
					g.s.speed=4
					choose("book")
					choose("fast")
					test(c.phase=="ii_storm" and g.s.tick%28800==23400 and g.s.speed==1,"forced rain")
					choose("ii_back")
					visit("pay")
					if demo:
						await shot("05-rain")
					var count:int=mini(3,int(maxi(0,g.s.cash+d.reserved)/1000)) if route!="khun" else 0
					await spot("pay","cash"+str(count))
					test(d.paid==(1<<count)-1,"envelopes")
					choose("book")
					var frozen:int=g.s.tick
					g.advance(3.4)
					test(g.s.tick==frozen,"pause")
					choose("leave")
					game.chapter_action("continue2")
					g=game.sim
					c=g.s.chapter
					d=c.act2
					test(g.s.tick==frozen and d.paid==(1<<count)-1,"reopen rain")
					choose("ii_back")
					if demo or route=="shut":
						visit("van2")
						if demo:
							await shot("06-alley")
						await spot("van2","fetch")
						visit("sign")
						if demo:
							await shot("07-cellar")
						await click_marker("sign")
						test(not g.campaign.allowed(g,"yes"),"third blocked")
						choose("ii_back")
					else:
						await spot("sign","no" if route=="lian" else "yes")
					choose("book")
					choose("fast")
					test(c.phase=="ii_result" and g.s.tick%28800==23920 and (d.met=="miss")== (demo or route=="shut"),"deadline")
					choose("ii_back")
				5:
					visit("bowl")
					if demo:
						await shot("08-noodles")
					await spot("bowl","sup")
				6:
					await spot("mic","voice2")
					await spot("curtain","light2")
					if demo:
						await shot("09-receipt")
					await spot("mic","voice2")
					await spot("mic","voice2")
					if not d.tape:
						await spot("file","recover")
						choose("audit2")
					else:
						await spot("file","audit2")
					if d.step=="advance":
						if route=="khun":
							choose("offer2")
							choose("grant")
							test(d.grant==3000 and d.source=="坤哥","sponsor")
						else:
							choose("independent")
				7:
					await spot("mail","letter")
					visit("long")
					if demo:
						await shot("10-puppet")
					await spot("long","bow")
					if route in ["lian","shut"]:
						await spot("dial","self2")
						choose("badge" if route=="lian" else "silent")
					else:
						await spot("dial","father" if demo else "partner2")
					test(c.phase=="ii_end" and d.transfer.city=="槟城","handoff abroad")
			if failed:
				return
			if d.side=="lamp":
				if route=="khun":
					var seats:int=g.s.cash
					await spot("lamp","decline")
					test(g.s.cash==seats+80 and not d.lamp,"walk-in table")
				else:
					await spot("lamp","lend")
					await spot("desk","carry")
					visit("stall")
					var trust:int=g.s.story.rep[3]
					await spot("stall","lightdesk")
					test(d.lamp and d.side=="" and g.s.story.rep[3]==mini(100,trust+4),"homework light")
					test(not g.campaign.choose(g,"spot_stall"),"no repeat favour")
					if demo:
						await shot("13-homework")
			if d.side=="photo":
				if route=="crew":
					await spot("photo","number")
					test(d.photo=="number","callback")
				else:
					await spot("photo","picture")
					await spot("album","matinee")
					test(d.side=="album","wrong show")
					if demo:
						await shot("14-tickets")
					await spot("album","evening")
					await spot("return_photo","keep_copy")
					test(d.photo=="picture" and d.found,"photo returned")
			if n!=7:
				choose("book")
				choose("close2")
				test(c.phase=="ii_night","closing")
				if route=="shut":
					test(g.s.days.back().income>=440,"field pay")
				choose("next2")
		var transfer:Dictionary=d.transfer.duplicate(true)
		choose("leave")
		game.chapter_action("continue2")
		g=game.sim
		c=g.s.chapter
		d=c.act2
		test(c.phase=="ii_end" and d.transfer==transfer,"final resume "+route)
		var next_slot:=FileAccess.open("user://end2-"+route+".sav",FileAccess.WRITE)
		next_slot.store_var(g.s)
		next_slot.close()
		print("SECOND_END ",route," ",d.transfer)
		choose("leave")
	test(shots==14,"frame count")
	if not failed:
		print("SECOND_OK 5 routes ",checks," checks ",shots," frames")
		get_tree().quit()
