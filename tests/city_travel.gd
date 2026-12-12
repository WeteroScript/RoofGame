extends SceneTree

var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world = preload("res://world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	var player = world.get_node("Player")
	var count := 0
	for terminal in world.get_children():
		if terminal.get_script()!=preload("res://district_interaction.gd") or not terminal.caption.begins_with("Поехать"):
			continue
		count += 1
		terminal.interact(player)
		for frame in 20:
			await physics_frame
		check(player.is_on_floor() and not player._inside_solid(player.global_position),"Arrival blocked "+terminal.caption)
	check(count==5,"Transport destinations")
	# Enter the station through its open central aisle.
	player.global_position = Vector3(-51,0.12,115)
	player.rotation.y = PI
	Input.action_press("roof_forward")
	Input.action_press("roof_run")
	for i in 560:
		await physics_frame
		if player.global_position.z>142:
			break
	check(player.global_position.z>142,"Concourse blocked")
	var nearest: Node3D
	for child in world.get_children():
		if child.get_script()==preload("res://station_gate.gd") and absf(child.position.x+51.57)<0.05:
			nearest = child
	if nearest!=null:
		nearest.interact(player)
		for i in 150:
			await physics_frame
			if player.global_position.z>150:
				break
	check(player.global_position.z>149 and player.global_position.y>0.20,"Gate or platform blocked")
	Input.action_release("roof_forward")
	Input.action_release("roof_run")
	player.global_position = Vector3(0,27,33)
	player.velocity = Vector3.ZERO
	for frame in 215:
		await physics_frame
		if player._death_time>0:
			break
	check(player._death_time>0,"High fall was not fatal")
	for i in 140:
		await physics_frame
	check(player._death_time<=0 and player.global_position.distance_to(player._spawn.origin)<0.4,"Respawn failed")
	# Simulate losing a moving floor, then landing below it.
	var train = get_first_node_in_group("sapsan")
	train.set_physics_process(false)
	for speed in [149.0,150.0]:
		train.speed = speed/3.6
		player.ride_train = train
		player.global_position = Vector3(0,3.8,33)
		player.velocity = Vector3.ZERO
		for i in 80:
			await physics_frame
			if player._death_time>0:
				break
		check((player._death_time>0)==(speed>=150),"Threshold on landing at %s" % speed)
	print("CITY: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
