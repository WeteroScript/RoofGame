extends SceneTree

const Progress = preload("res://progress.gd")
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world = preload("res://world.tscn").instantiate()
	var path := "user://test_lights_%d.cfg" % Time.get_ticks_usec()
	var city = world.city_lights
	city.profile = Progress.new(path)
	root.add_child(world)
	current_scene = world
	await physics_frame
	check(city.signals.size()==3,"Missing roof objectives")
	city._pause()
	check(paused and city.panel.visible,"Pause didn't open")
	city._choose(1)
	check(not paused and city.target==1,"Route selection failed")
	for i in [1,0,2]:
		city.player.global_position = city.signals[i].global_position+Vector3.UP*0.15
		city.player.velocity = Vector3.ZERO
		city.player._has_clear_position = false
		for j in 35:
			await physics_frame
		check(not city.signals[i].visible,"Unreachable beacon %d" % i)
	var saved := Progress.new(path)
	check(saved.count()==3 and saved.trail==3,"Missing saved rewards")
	check(city.target==-1,"Target after completion")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.5).timeout
	print("BEACONS: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
