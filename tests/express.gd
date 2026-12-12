extends SceneTree

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world = preload("res://world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	var train = get_first_node_in_group("sapsan")
	var player = world.get_node("Player")
	player.position = train.to_global(Vector3(5,3.8,0))
	for i in 20:
		await physics_frame
	player.press_hand(0)
	player.press_hand(1)
	await physics_frame
	var peak := 0.0
	train.clock.minutes = train.departure
	for i in 4400:
		await physics_frame
		peak = maxf(peak,train.speed*3.6)
		if player.ride_train!=train or player.hands!=3 or player._ride_load!=0:
			push_error("Lost two-hand pose at frame %d, speed %.1f" % [i,train.speed*3.6])
			quit(1)
			return
		if train.stopped and peak>0:
			break
	var ok: bool = peak>229 and train.stopped and absf(train.position.x-train.END_X)<0.1
	print("EXPRESS: ",ok," peak=",peak," x=",train.position.x)
	quit(0 if ok else 1)
