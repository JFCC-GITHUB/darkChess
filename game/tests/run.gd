extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var failed := 0
	var checks := 0
	var dir := DirAccess.open("res://tests")
	if dir == null:
		printerr("no tests directory")
		quit(1)
		return
	var names: Array[String] = []
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.ends_with("_test.gd"):
			names.append(name)
		name = dir.get_next()
	dir.list_dir_end()
	names.sort()
	for file_name in names:
		var script: Script = load("res://tests/" + file_name)
		var inst = script.new()
		var result: Dictionary = inst.run()
		checks += int(result["checks"])
		failed += int(result["failed"])
		if int(result["failed"]) > 0:
			for line in result["errors"]:
				printerr("%s: %s" % [file_name, line])
	print("checks %d failed %d" % [checks, failed])
	var ai = load("res://engine/ai.gd")
	ai.clock = Callable()
	quit(0 if failed == 0 else 1)
