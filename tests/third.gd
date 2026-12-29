extends SceneTree

var game
var j
var count:=0
var failed:=false

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,why:String)->void:
	if not ok and not failed:
		failed=true
		push_error("THIRD_FAIL "+why+" "+str(j.tour.s))
		quit(1)

func play(keys:String)->void:
	for input in keys.split(" ",false):
		if failed:return
		var k:=input.trim_prefix("+")
		if not j.rooms.dots.has(k):
			check(false,"absent "+k)
			return
		var marker:Dictionary=j.rooms.dots[k]
		var click:Vector2=game.cam.unproject_position(marker.at)
		j.point(click,input.begins_with("+"))
		var n:=0
		while not j.intent.is_empty() and n<700:
			j.move_step(.05,Vector2.ZERO,true)
			n+=1
		check(n<700 and j.tour.line!="靠近一点再试。" and j.tour.line!="前面被挡住了。","walk "+k)
		if marker.dest>=0:check(j.tour.s.room==marker.dest,"gate "+k)
		check(not j.dirty,"disk "+k)
		count+=1

func proof(id:String)->void:
	if failed:return
	j._process(.05)
	await process_frame
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	check(frame.save_jpg("res://build/penang/"+id+".jpg",.944)==OK,"capture")
	frame.resize(800,450,Image.INTERPOLATE_LANCZOS)
	var preview:=Marshalls.raw_to_base64(frame.save_jpg_to_buffer(.792))
	for offset in range(0,preview.length(),3500):
		print("PGPROOF ",id," ",preview.substr(offset,3500))
	print("THIRD_FRAME ",id," ",j.tour.s.room," ",j.tour.s.night)

func run()->void:
	game=preload("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	j=game.journey
	game.roam.floor_click(Vector3(3,4,4.88),Vector3.DOWN)
	for i in 25:game.roam._process(.05)
	check(game.roam.loc.x>2.4,"street movement")
	game.roam.reset()
	game.roam.enabled=false
	j.start({"cash":2600,"chapter":{"ending":"solo","act2":{"transfer":{"route":"father","debts":200}}}})
	j.tour.path="user://tour-screen.sav"
	check(j.active,"start")
	var start:Vector2=j.tour.s.hero
	j.move_step(.05,Vector2.RIGHT,true)
	check(j.tour.s.hero.x>start.x,"step")
	play("dao cup0 +cup0 to2 press0 press1")
	await proof("02-factory")
	play("+press0 to0 box")
	await proof("01-supper")
	play("may to1 blue")
	await proof("03-lane")
	play("truck yellow truck red truck to0 may to1 work +unload to0 box to1 bus")
	check(j.tour.s.night==4,"arrive")
	play("contact roti coffee")
	await proof("04-kakilima")
	play("to6 net")
	await proof("05-jetty")
	play("to3 haul to4")
	await proof("06-stage")
	play("stage to3 haul to4 stage to5 robe")
	await proof("07-wings")
	play("doll drum to7 photo to5 witness to4 stage to3 to6 pier to3 to4 to5 paper to7 front back to3 to6 elder to3 to7 needle")
	await proof("08-mending")
	play("father to5 to4 public extra to5 to7 rent")
	check(j.tour.s.handover and j.tour.s.delivered,"side quests")
	play("to3 home")
	check(j.tour.s.done and j.tour.s.ringgit==90 and j.tour.s.reserve==0,"final")
	j.leave()
	if not failed:
		print("THIRD_OK ",count," actions 8 frames")
		quit()
