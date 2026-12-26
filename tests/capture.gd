extends SceneTree
# Needs a real graphics backend. Do not count the creation of files as visual acceptance.
const Scene = preload("res://scenes/main.tscn")
var game
var failed := false

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Capture requires a graphical display")
		quit(2)
		return
	call_deferred("capture")

const SAILOM = ["01-street","92-night","93-entry","94-entry","02-bar","11-bar-night","95-music","96-music","97-stage","98-stage"]

func shot(label: String) -> void:
	game.present(0.0)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "res://build/evidence/"+str(root.size.x)+"-"+label+".png"
	if image == null or image.is_empty() or image.get_size()!=root.size or image.save_png(path)!=OK:
		failed = true
		push_error("Cannot capture "+path)
	else:
		if root.size.x==1280 and label in SAILOM:
			var preview:=image.duplicate() as Image
			preview.resize(960,540,Image.INTERPOLATE_LANCZOS)
			var quality:=.85
			var jpg:=preview.save_jpg_to_buffer(quality)
			while jpg.size()>93600 and quality>.36:
				quality-=.05
				jpg=preview.save_jpg_to_buffer(quality)
			var output:=FileAccess.open("res://build/evidence/sailom-"+label+".jpg",FileAccess.WRITE)
			if output==null or jpg.is_empty() or jpg.size()>93600:
				failed=true
				push_error("Missing comparison preview "+label)
			else:
				output.store_buffer(jpg)
				output.close()
		if label in ["03-cellar-day","04-cellar-night","13-portrait","14-on-duty","19-rear","20-dorm","21-detail","22-walking","23-wc","24-bunks","15-tools","17-logbook","25-night","26-bills","27-rain","28-van","29-market","30-line","31-market","32-family","33-fight","34-contact","35-service","36-may","37-reunion","38-chair","39-police","40-booth","02-bar","41-second","42-counter","43-eyes","44-reply","45-hands","46-glance","47-listen","48-cloth"] and root.size.x==1280:
			if image.save_jpg(path.replace(".png",".jpg"),0.88)!=OK:
				failed=true
		print(path,"   ",image.get_size(),"   ",game.cam.capture(),"   light=",game.lighting)

func capture() -> void:
	print(Engine.get_version_info(),"  ",OS.get_name(),"  ",RenderingServer.get_video_adapter_name())
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/evidence")) != OK:
		quit(1)
		return
	game = Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.duration = 0.0
	game.lighting = 0
	await shot("01-street")
	game.lighting=1
	await shot("92-night")
	game.cam.zoom(-3)
	game.cam.aim=Vector2(0,.45)
	game.lighting=0
	await shot("93-entry")
	game.lighting=1
	await shot("94-entry")
	game.cam.reset_view()
	game.lighting=0
	game.handle("enter")
	await shot("02-bar")
	game.lighting=1
	await shot("11-bar-night")
	game.cam.zoom(-2)
	game.cam.aim=Vector2(-1.12,2.7)
	game.cam.frame_map()
	await shot("12-bar-counter")
	game.cam.zoom(-1)
	game.cam.aim=Vector2(-1.12,3.68)
	game.lighting=0
	await shot("95-music")
	game.lighting=1
	await shot("96-music")
	game.cam.aim=Vector2(-6.64,3.11)
	game.lighting=0
	await shot("97-stage")
	game.lighting=1
	await shot("98-stage")
	game.cam.reset_view()
	game.lighting=0
	game.handle("down")
	await shot("03-cellar-day")
	game.handle("alley")
	await shot("19-rear")
	game.lighting=1
	await shot("27-rain")
	game.lighting=0
	game.handle("return_room")
	game.hud.toggle_menu()
	game.hud.slide.custom_step(0.25)
	await shot("09-menu")
	game.hud.toggle_menu()
	game.lighting = 1
	await shot("04-cellar-night")
	game.choose("worker",false)
	game.cam.point_at(game.town.actor,true)
	game.cam.zoom(-3)
	await shot("05-worker")
	game.cam.reset_view()
	await shot("06-worker-card")
	game.choose("m0",false)
	await shot("07-jade")
	game.lighting=0
	game.choose("m1",false)
	await shot("10-coral")
	game.close()
	game.cam.zoom(-1)
	game.cam.point_at(game.town.actor,true)
	await shot("08-follow")
	game.cam.reset_view()
	game.hud.ui.hide()
	var hints: Array[Label3D]=[]
	for node in game.town.levels[2].find_children("*","Label3D",true,false):
		if node.billboard!=BaseMaterial3D.BILLBOARD_DISABLED and node.visible:
			hints.append(node)
			node.hide()
	var review:=Camera3D.new()
	game.add_child(review)
	review.current=true
	review.fov=28
	var worker: Node3D=game.town.actor
	review.position=worker.position+Vector3(.56,1.65,2.11)
	review.look_at(worker.position+Vector3(0,1.29,0))
	await shot("13-portrait")
	review.fov=23
	review.position=worker.position+Vector3(-.366,1.667,1.226)
	review.look_at(worker.position+Vector3(0,1.54,0))
	await shot("21-detail")
	game.handle("job0")
	for i in 28:
		game._process(1.0/30.0)
	review.position=worker.position+Vector3(-2.71,1.381,1.75)
	review.look_at(worker.position+Vector3(0,.88,0))
	review.fov=36
	await shot("22-walking")
	for i in 117:
		game._process(1.0/30.0)
	if game.sim.s.state!="work":
		push_error("Chai did not arrive")
		failed=true
	review.fov=42
	review.position=worker.position+Vector3(2.08,2.04,1.61)
	review.look_at(worker.position+Vector3(0,1.055,-.46))
	await shot("14-on-duty")
	review.position=Vector3(-6.52,3.2,-.97)
	review.look_at(Vector3(-7.78,1.45,-4.69))
	await shot("15-tools")
	review.fov=43
	review.position=Vector3(-2.49,2.43,5.119)
	review.look_at(Vector3(-2.94,.862,3.66))
	await shot("16-supper")
	review.position=Vector3(8.38,2.87,3.77)
	review.look_at(Vector3(11.33,2.07,3.98))
	review.fov=48
	await shot("17-logbook")
	game.lighting=1
	review.position=Vector3(10.36,4.21,1.13)
	review.look_at(Vector3(7.43,1.19,-3.14))
	review.fov=51
	await shot("25-night")
	review.position=Vector3(.89,2.58,-1.47)
	review.look_at(Vector3(.83,2.17,-5.19))
	review.fov=39
	await shot("26-bills")
	game.lighting=0
	review.projection=Camera3D.PROJECTION_ORTHOGONAL
	review.size=5.97
	review.position=Vector3(-8.66,11.4,11.45)
	review.look_at(Vector3(-8.66,0.67,5.28))
	await shot("20-dorm")
	review.size=3.97
	review.position=Vector3(-8.98,6.8,4.42)
	review.look_at(Vector3(-10.55,.72,.95))
	await shot("23-wc")
	# Stand inside the aisle, leaving the south bunks entirely behind the lens.
	review.projection=Camera3D.PROJECTION_PERSPECTIVE
	review.fov=65
	review.position=Vector3(-9.78,1.32,6.01)
	review.look_at(Vector3(-10.3,1.016,3.69))
	await shot("24-bunks")
	review.position=Vector3(-.28,4.76,3.81)
	review.look_at(Vector3(0,1.34,-4.01))
	review.fov=38
	await shot("30-line")
	game.town.print_room.lane_view(true)
	review.position=Vector3(-3.91,1.85,14.26)
	review.look_at(Vector3(-8.22,1.07,10.21))
	review.fov=41
	await shot("28-van")
	game.lighting=1
	review.position=Vector3(-4.992,1.74,12.863)
	review.look_at(Vector3(-3.889,1.14,9.299))
	review.fov=43
	await shot("29-market")
	game.town.print_room.lane_view(false)
	game.lighting=0
	game.cam.current=true
	for hint in hints:
		hint.show()
	game.hud.ui.show()
	game.choose("meal",false)
	game.hud.duration=0
	await shot("18-break")
	game.hud.onsite_action.pressed.emit()
	for i in 120:
		game._process(1.0/30.0)
	if game.sim.s.state!="rest" or game.sim.s.task!=-1:
		push_error("Meal action did not send worker to break area")
		failed=true
	game.close()
	game.sim.s.seed=17
	game.handle("market")
	await shot("31-market")
	game.handle("deal1")
	game.close()
	game.handle("up")
	game.hud.ui.hide()
	for key in ["exit","down"]:
		for label in game.town.targets[key].find_children("*","Label3D",true,false):
			if label not in hints:
				hints.append(label)
	for hint in hints:
		hint.hide()
	review.current=true
	review.position=Vector3(-2.86,1.75,3.21)
	review.look_at(Vector3(-3.31,1.14,1.49))
	review.fov=39
	while game.sim.s.tick%200!=65:
		game.sim.step()
	await shot("35-service")
	review.position=Vector3(-3.43,1.76,5.87)
	review.look_at(Vector3(-3.29,1.16,3.46))
	review.fov=39
	await shot("40-booth")
	review.position=Vector3(3.48,1.68,5.96)
	review.look_at(Vector3(3.29,1.18,3.36))
	await shot("41-second")
	review.position=Vector3(-2.93,2.09,-2.43)
	review.look_at(Vector3(-2.95,1.45,-.94))
	review.fov=65
	await shot("42-counter")
	for t in 33:
		game.sim.step()
		game.present(0.1)
		for i in 6:
			var key: String="Seat"+str(i)
			var seated: Dictionary=game.town.cast.rig[key]
			for wrist in [seated.HandL,seated.HandR]:
				if wrist.global_position.y<seated.Pelvis.global_position.y+.14:
					push_error("Low seated wrist "+key)
					failed=true
	if game.town.cast.rig.May.morphs.is_empty():
		push_error("No portrait shape keys")
		failed=true
	game.cam.current=true
	game.hud.ui.show()
	for hint in hints:
		hint.show()
	for i in 4:
		while game.sim.s.pending.is_empty():
			game.sim.step()
		var e:Dictionary=game.sim.s.pending
		if e.kind=="may" or e.kind=="fight":
			game.hud.ui.hide()
			for hint in hints:
				hint.hide()
			review.current=true
			if e.kind=="fight":
				for t in 27:
					game.sim.step()
				review.position=Vector3(-.85,1.59,3.15)
				review.look_at(Vector3(-.54,1.06,.51))
				review.fov=41
				await shot("38-chair")
				for t in 54:
					game.sim.step()
				review.position=Vector3(-.68,1.73,-.53)
				review.look_at(Vector3(-.26,1.29,1.33))
				review.fov=35
				await shot("39-police")
				if not game.town.cast.people.Officer.visible or game.town.cast.stool.position.y>.7:
					failed=true
			else:
				for t in 78:
					game.sim.step()
					game.present(.1)
					if t==57:
						var mei:Node3D=game.town.cast.people.May
						review.position=mei.position+Vector3(.94,1.22,1.01)
						review.look_at(mei.position+Vector3(0,.94,0))
						review.fov=41
						await shot("48-cloth")
				review.position=Vector3(4.83,1.56,.39)
				review.look_at(Vector3(3.61,1.32,.44))
				review.fov=39
				await shot("36-may")
				review.position=Vector3(4.32,1.56,.36)
				review.look_at(Vector3(3.61,1.514,.46))
				review.fov=29
				await shot("43-eyes")
				var prop:Node3D=game.town.cast.cake
				review.position=prop.global_position+Vector3(.32,-.131,.515)
				review.look_at(prop.global_position+Vector3(0,-.028,0))
				review.fov=29
				await shot("45-hands")
			game.cam.current=true
			game.hud.ui.show()
			for hint in hints:
				hint.show()
			await shot("32-family" if e.kind=="may" else "33-fight")
		if not game.sim.respond(e.id,e.kind=="may"):
			failed=true
		if e.kind=="may":
			for t in 33:
				game.sim.step()
				game.present(.1)
			game.hud.ui.hide()
			for hint in hints:
				hint.hide()
			review.current=true
			review.position=Vector3(4.51,1.57,1.96)
			review.look_at(Vector3(4.1,1.25,.2))
			review.fov=35
			await shot("37-reunion")
			for t in 12:
				game.sim.step()
				game.present(.1)
			await shot("46-glance")
			for t in 19:
				game.sim.step()
				game.present(.1)
			review.position=Vector3(4.51,1.61,.54)
			review.look_at(Vector3(3.63,1.451,.451))
			review.fov=36
			await shot("44-reply")
			for t in 21:
				game.sim.step()
				game.present(.1)
			review.position=Vector3(3.91,1.58,1.86)
			review.look_at(Vector3(4.15,1.31,.23))
			review.fov=39
			await shot("47-listen")
			for cloth in game.town.cast.cloths:
				print("CLOTH ",cloth.steps," peak ",cloth.peak)
				if cloth.steps<60 or cloth.peak<.0001 or cloth.peak>.027:
					push_error("Garment motion out of bounds")
					failed=true
				for n in cloth.points.size():
					if not cloth.points[n].is_finite() or (n<cloth.cols and cloth.points[n]!=cloth.rest[n]):
						push_error("Unstable fabric or loose seam")
						failed=true
			for who in ["May","Chai"]:
				var eyes:=false
				for entry in game.town.cast.rig[who].morphs:
					if entry[2]=="LookDown":
						eyes=true
				if not eyes:
					push_error("Missing gaze controls "+who)
					failed=true
			if not game.town.cast.people.Chai.visible or game.town.actor.visible:
				failed=true
			game.cam.current=true
			game.hud.ui.show()
			for hint in hints:
				hint.show()
	game.handle("market")
	await shot("34-contact")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
