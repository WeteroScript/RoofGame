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
	check(is_equal_approx(train.TOP_SPEED*3.6,270.0),"Top speed must be 270 km/h")
	check(train.TOP_SPEED*train.TOP_SPEED/train.ACCEL<absf(train.END_X-train.STATION_X),"Game route must support reaching top speed and braking")
	check(train.prompt(player).is_empty(),"Train doors must not show any interaction prompt")
	# Use the station's fictional game ramp and a normal jump to the center connector.
	player.global_position = Vector3(-58.83,0.07,154.85)
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	Input.action_press("roof_right")
	for i in 610:
		await physics_frame
		if player.global_position.x >= -51.08:
			break
	Input.action_release("roof_right")
	check(player.global_position.y>3.45,"Player must be able to walk up the station game ramp, actual: %s"%[player.global_position])
	if failed:
		quit(1)
		return
	for i in 10:
		await physics_frame
	player.rotation.y = 0.0
	Input.action_press("roof_back")
	Input.action_press("roof_run")
	for i in 30:
		await physics_frame
		if player.global_position.z>155.85:
			break
	player.press_jump()
	for i in 68:
		await physics_frame
		if player.ride_train==train:
			break
	Input.action_release("roof_run")
	Input.action_release("roof_back")
	check(player.ride_train==train and player.is_on_floor(),"Connector is reachable with ordinary game input, actual: %s"%[player.global_position])
	if failed:
		quit(1)
		return
	# The recessed deck and short in-game ramps join two adjacent roofs.
	player.global_position = train.to_global(Vector3(0,train.CONNECTOR_TOP+0.03,0))
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	Input.action_press("roof_right")
	for i in 125:
		await physics_frame
		if train.to_local(player.global_position).x>1.55:
			break
	Input.action_release("roof_right")
	check(player.ride_train==train and train.is_on_roof(player.global_position),"Connector ramp must lead onto the adjacent roof")
	# Exercise locomotion and rope off the connector, on the ordinary roof.
	player.global_position = train.to_global(Vector3(-12,train.ROOF_TOP+0.02,0))
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	# Clear residual input velocity before measuring ordinary locomotion.
	for i in 12:
		await physics_frame
	var before: Vector3 = train.to_local(player.global_position)
	Input.action_press("roof_right")
	for i in 24:
		await physics_frame
	Input.action_release("roof_right")
	check(train.to_local(player.global_position).distance_to(before)>0.12,"Ordinary movement on train must not be locked")
	player.toggle_crawl()
	check(player.crawling and player._player_collider.shape.height<1.0,"Crawl lowers capsule")
	before = train.to_local(player.global_position)
	Input.action_press("roof_right")
	for i in 24:
		await physics_frame
	Input.action_release("roof_right")
	check(train.to_local(player.global_position).distance_to(before)>0.06,"Crawl must retain manual locomotion")
	player.toggle_crawl()
	check(not player.crawling,"Stand up with clear headroom")
	player.select_item("rope")
	player.train_interact(train)
	check(player._ride_rope,"Rope toggles only by interaction")
	player.train_interact(train)
	check(not player._ride_rope,"Rope can be removed")
	if failed:
		quit(1)
		return
	clock.minutes = train.departure
	train._physics_process(0.1)
	check(not train.stopped and train.speed>0.0,"Scheduled departure with rider must start movement")
	for i in 12:
		await physics_frame
	check(player.ride_train==train,"Moving platform retains actual rider")
	player._update_ride(0.1)
	check(player._ride_panel.visible,"Moving ride must show speed and load")
	player._ride_load = 60.0
	train.speed = 199.9/3.6
	player._update_ride(0.1)
	check(is_zero_approx(player._ride_load) and not is_instance_valid(player._ride_wind),"Roof has no air resistance or wind sound below 200 km/h")
	train.speed = 200.0/3.6
	player._update_ride(0.1)
	check(player._ride_load>0.0,"Air resistance begins at 200 km/h exactly")
	# Aim at an ordinary point of the unmarked roof, not a bespoke fixture.
	player._update_camera()
	var roof_point: Vector3 = player.global_position+Vector3(0,0,-0.5)
	player._camera.look_at(roof_point,Vector3.UP)
	player.press_hold()
	player._update_grip_input(true)
	check(player._holding and not player._connector_braced,"A normal point on the roof is grippable")
	player._update_ride(0.1)
	check(player._holding,"Grip remains latched without button input")
	player._update_gestures(0.1)
	check(player._gesture_view.visible,"First-person roof grip shows its own pose")
	player.press_hold()
	player._update_grip_input(true)
	check(not player._holding,"Second tap releases grip")

	# Physics test for a braced connector position and a fully sheltered gauge.
	train.set_physics_process(false)
	train.speed = train.TOP_SPEED
	player.global_position = train.to_global(Vector3(0,train.CONNECTOR_TOP+0.03,0))
	player.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	check(player.ride_train==train and train.is_in_connector(player.global_position),"Connector deck supports the player")
	var connector_grip: Node3D = train.game_grips[2]
	player._update_camera()
	player._camera.look_at(connector_grip.global_position,Vector3.UP)
	player.press_hold()
	player._update_grip_input(true)
	check(player._holding and player._connector_braced and player.crawling,"Connector grip enters a low braced pose")
	player._ride_load = 80.0
	player._update_ride(0.1)
	check(is_zero_approx(player._ride_load) and not is_instance_valid(player._ride_wind),"Connector has zero air resistance and wind sound at top speed")
	before = train.to_local(player.global_position)
	Input.action_press("roof_forward")
	for i in 12:
		await physics_frame
	Input.action_release("roof_forward")
	check(train.to_local(player.global_position).distance_to(before)<0.06,"Braced pose holds position")
	train.set_physics_process(true)
	for i in 8:
		await physics_frame
	train.set_physics_process(false)
	check(player._connector_braced and train.to_local(player.global_position).distance_to(before)<0.12,"Brace rides the moving deck at its top speed")
	player.press_hold()
	player._update_grip_input(true)
	check(not player._holding and not player._connector_braced,"Release exits the braced pose")
	train.set_physics_process(true)
	for i in 6:
		await physics_frame
	train.set_physics_process(false)
	check(player.ride_train==train and player.is_on_floor(),"Releasing the brace at speed keeps ordinary deck contact")
	check(player._arcade_load(80.0,true,false)==0.0,"Shelter fully removes arcade load")
	check(player._arcade_load(80.0,false,true)<80.0,"Crawling reduces roof load")

	player.global_position = train.to_global(Vector3(-12,train.ROOF_TOP+0.02,0))
	player.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	train.speed = train.TOP_SPEED
	player._ride_gust = 36.0
	player._ride_gust_target = 36.0
	player._ride_gust_timer = 5.0
	player._ride_load = 100.0
	player._fatigue = 0.34
	player._update_ride(0.02)
	check(player.ride_train==null and not player._ride_panel.visible,"Overload must end the ride and hide HUD")
	check(is_instance_valid(player._ragdoll),"Overload must create physical ragdoll")
	if is_instance_valid(player._ragdoll):
		check(is_instance_valid(player._ragdoll._rig),"Ragdoll must preserve imported skeleton")
		player._ragdoll.torso.linear_velocity = Vector3(3,0,0)
		check(not player._ragdoll.settled(1.0),"Moving body cannot recover")
	check(player._injury_level==3 and player._injury_left>=179.0,"Severe injury must last 180 seconds")
	await physics_frame
	player._update_status(181.0)
	check(player._injury_level==0,"Injuries must expire")
	print("RAILWAY TEST: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
