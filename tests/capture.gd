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
	game.handle("enter")
	await shot("02-bar")
	game.handle("down")
	await shot("03-cellar-day")
	game.lighting = 1
	await shot("04-cellar-night")
	game.choose("worker",false)
	game.cam.point_at(game.town.actor)
	game.cam.radius = 2.35
	game.cam.elevation = 0.21
	game.cam.place(1.0)
	await shot("05-worker")
	game.cam.reset_view()
	await shot("06-worker-card")
	game.choose("m0",false)
	await shot("07-machine-card")
	game.close()
	game.cam.azimuth = PI
	game.cam.place(1.0)
	await shot("08-rear")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
