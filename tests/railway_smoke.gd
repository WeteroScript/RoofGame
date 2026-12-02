extends SceneTree
# Headless integration smoke test: no device input or long real-time waits.
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("RAILWAY TEST: "+message)
		failed = true

func _run() -> void:
	var world = preload("res://world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	var clock = get_first_node_in_group("game_clock")
	var train = get_first_node_in_group("sapsan")
	var player = world.get_node("Player")
	check(clock!=null and train!=null and player!=null,"Missing clock, shuttle or player")
	if failed:
		quit(1)
		return
	check(clock.format_time(420.0)=="07:00","Clock formatting")
	check(clock.format_time(1440.0)=="00:00","Midnight wrap")
	check(train.stopped and is_equal_approx(train.global_position.x,-51.0),"Train must start at station")
	check(player.has_item("rope"),"Rope must be granted at spawn")
	clock.minutes = train.departure
	var previous_departure: float = train.departure
	train._physics_process(0.1)
	check(train.stopped and train.departure>previous_departure,"Empty train must postpone departure")
	var device: Node3D
	for node in get_nodes_in_group("train_access"):
		if node.available():
			device = node
			break
	check(is_instance_valid(device),"Missing local game ascent device")
	if failed:
		quit(1)
		return
	# Position the test fixture near the fictional game device.
	player.global_position = device.global_position+Vector3(0,0.1,-0.75)
	player.velocity = Vector3.ZERO
	await physics_frame
	var start: Vector3 = player.global_position
	player.begin_train_access(device)
	check(player.ride_train==null and player._climbing,"First action must animate ascent without attaching")
	check(player.global_position.distance_to(start)<0.05,"Ascent must not teleport")
	if failed:
		quit(1)
		return
	await create_timer(4.0).timeout
	check(player._access_stage==2 and player.ride_train==null,"Ascent waits for second action")
	if failed:
		quit(1)
		return
	player.press_use()
	await create_timer(3.0).timeout
	check(player.ride_train==train,"Second action must complete animated game access")
	if failed:
		quit(1)
		return
	clock.minutes = train.departure
	train._physics_process(0.1)
	check(not train.stopped and train.speed>0.0,"Scheduled departure with rider must start movement")
	player._update_ride(0.1)
	check(player._ride_panel.visible,"Moving ride must show speed and load")
	train.speed = train.TOP_SPEED
	player._ride_gust = 0.0
	player._ride_gust_target = 0.0
	player._ride_gust_timer = 5.0
	player._ride_load = 60.0
	Input.action_press("roof_hold")
	player._update_ride(1.0)
	var held_load: float = player._ride_load
	check(player._holding,"Holding input must activate")
	Input.action_release("roof_hold")
	player._update_ride(1.0)
	check(not player._holding and player._ride_load>held_load,"Releasing hold must increase fictional load")
	train.speed = train.TOP_SPEED
	player._ride_gust = 36.0
	player._ride_gust_target = 36.0
	player._ride_gust_timer = 5.0
	player._ride_load = 95.0
	player._update_ride(0.01)
	check(player.ride_train==null and not player._ride_panel.visible,"Overload must end the ride and hide HUD")
	check(is_instance_valid(player._ragdoll),"Overload must create physical ragdoll")
	check(player._injury_level==3 and player._injury_left>=179.0,"Severe injury must last 180 seconds")
	await physics_frame
	player._update_status(181.0)
	check(player._injury_level==0,"Injuries must expire")
	print("RAILWAY TEST: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
