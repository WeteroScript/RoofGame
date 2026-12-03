extends SceneTree

const TouchControls = preload("res://touch_controls.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("CONNECTOR EXIT TEST: "+message)
		failed = true

func _run() -> void:
	var world := preload("res://world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	var clock := get_first_node_in_group("game_clock")
	var train := get_first_node_in_group("sapsan") as Node3D
	var player := world.get_node("Player") as CharacterBody3D
	player.global_position = train.to_global(Vector3(0,train.CONNECTOR_TOP+0.03,0))
	player.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	check(player.ride_train==train and player.is_on_floor(),"Fixture must be supported by connector")
	check(not player._roof_exit_button.is_visible_in_tree(),"No exit button while stopped")
	player.press_roof_exit()
	await physics_frame
	check(not is_instance_valid(player._roof_exit_train),"Stopped train ignores exit")

	clock.minutes = train.departure
	for i in 10:
		await physics_frame
	check(not train.stopped and player._roof_exit_button.is_visible_in_tree(),"Moving connector exposes its exit button")
	if failed:
		quit(1)
		return

	var grip: Node3D = train.game_grips[2]
	player._update_camera()
	player._camera.look_at(grip.global_position,Vector3.UP)
	player.press_hold()
	player._update_grip_input(true)
	check(player._connector_braced,"Exit must also be available from a held brace")
	train.speed = train.TOP_SPEED
	var starting_local := train.to_local(player.global_position)

	# Deliver the same screen tap handler used by Android without enabling
	# touch locomotion for the rest of the headless test.
	var touch := TouchControls.new()
	touch.player = player
	root.add_child(touch)
	touch.size = root.get_visible_rect().size
	touch.set_process_input(false)
	await process_frame
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.pressed = true
	event.position = player._roof_exit_button.get_global_rect().get_center()
	touch._input(event)
	check(player._roof_exit_queued and touch._look_finger==-1,"Mobile tap queues exit without starting a look drag")
	for i in 5:
		await physics_frame
	check(is_instance_valid(player._roof_exit_train) and not player._holding,"Exit releases brace and starts the animated move")
	check(not player._roof_exit_button.is_visible_in_tree(),"Button hides during transfer")
	check(train.to_local(player.global_position).distance_to(starting_local)<0.55,"Transfer does not teleport")
	for i in 52:
		await physics_frame
	check(not is_instance_valid(player._roof_exit_train),"Finished the climb")
	check(train.is_on_roof(player.global_position) and player.ride_train==train and player.is_on_floor(),"Player lands on the moving roof and remains a rider")
	check(not player._roof_exit_button.is_visible_in_tree(),"No exit button on the roof")
	check(player._ride_load>0.0,"Ordinary roof wind resumes after the move")
	# The exit is not gated on holding: test ordinary deck contact and PC input
	# after another smooth departure, without a synthetic velocity reversal.
	train.set_physics_process(false)
	train.speed = 0.0
	for i in 4:
		await physics_frame
	player.global_position = train.to_global(Vector3(-24,train.CONNECTOR_TOP+0.03,0))
	player.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	train.direction = 1.0
	train.set_physics_process(true)
	for i in 25:
		await physics_frame
	check(player._roof_exit_button.is_visible_in_tree() and not player._holding,
		"Unbraced connector also shows exit: %s"%[train.to_local(player.global_position)])
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	player._unhandled_input(key)
	for i in 5:
		await physics_frame
	check(is_instance_valid(player._roof_exit_train),"Keyboard exit starts transfer")
	for i in 48:
		await physics_frame
	check(train.is_on_roof(player.global_position) and player.ride_train==train,"Keyboard exit also reaches the roof")
	print("CONNECTOR EXIT TEST: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
