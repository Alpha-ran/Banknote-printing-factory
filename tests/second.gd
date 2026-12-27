extends SceneTree

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var scene:=preload("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	scene.add_child(preload("res://scripts/qa/second_run.gd").new())
