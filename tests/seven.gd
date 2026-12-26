extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if OS.get_environment("GITHUB_ACTIONS")!="true":
		push_error("Requires isolated runner saves")
		quit(2)
		return
	var scene:=preload("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	scene.add_child(preload("res://scripts/qa/seven_run.gd").new())
