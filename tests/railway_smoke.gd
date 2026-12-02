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
	player._board_train(train,0)
	check(player.ride_train==train,"Game ride must attach to stopped shuttle")
	clock.minutes = train.departure
	train._physics_process(0.1)
	check(not train.stopped and train.speed>0.0,"Scheduled departure must start movement")
	player._update_ride(0.1)
	check(player._ride_panel.visible,"Moving ride must show speed and load")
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
