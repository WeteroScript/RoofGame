extends SceneTree
func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	change_scene_to_file("res://menu.tscn")
	await scene_changed
	var menu = current_scene
	var start := Time.get_ticks_msec()
	menu._open()
	await process_frame
	menu.loader._snake()
	var advanced := false
	var last := 0.0
	var ticks := 0
	while current_scene == menu:
		if Time.get_ticks_msec()-start>60000 or menu.loader.bar.value<last:
			quit(1)
			return
		last = menu.loader.bar.value
		advanced = advanced or menu.loader.snake.body[0]!=Vector2i(7,6)
		ticks += 1
		await process_frame
	await process_frame
	var ok: bool = advanced and current_scene.has_node("Player") and not is_instance_valid(menu) and current_scene.can_process()
	print("LOADING: ",ok," ms=",Time.get_ticks_msec()-start," frames=",ticks)
	quit(0 if ok else 1)
