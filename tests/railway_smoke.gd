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
	check(train._doors.size()==2 and train._opening==1.0,"Doors open on arrival")
	check(train.hall_board.text==train.board.text and not train.board.text.is_empty(),"Station boards synchronized")
	check(train.stopped and is_equal_approx(train.global_position.x,-51.0),"Train must start at station")
	check(player.has_item("rope"),"Rope must be granted at spawn")
	clock.minutes = train.departure
	var previous_departure: float = train.departure
	train._physics_process(0.1)
	check(train.stopped and train.departure>previous_departure,"Empty train must postpone departure")
	check(get_nodes_in_group("train_access").is_empty(),"No boarding devices or predefined zones")
	# Test fixture beside the fictional mesh; access itself uses ordinary input.
	player.global_position = train.to_global(Vector3(-12,0.0,-1.99))
	player.rotation.y = PI
	player.velocity = Vector3.ZERO
	for i in 20:
		await physics_frame
	player._aim_sight()
	player._sight.force_raycast_update()
	var start: Vector3 = player.global_position
	player.press_hand(0)
	player._update_grip_input(true)
	check(player.hands==1,"First hand grabs wall")
	player.press_hand(1)
	player._update_surface_climb(0.016)
	check(player.hands==3,"Both hands on wall")
	check(player._surface_climb==train,"Manual game surface interaction begins")
	check(player.global_position.distance_to(start)<0.02,"Interaction must not teleport")
	if failed:
		quit(1)
		return
	Input.action_press("roof_forward")
	for i in 330:
		await physics_frame
		if player.ride_train==train:
			break
	Input.action_release("roof_forward")
	check(player.ride_train==train and player.is_on_floor(),"Manual input reaches supported game surface")
	if failed:
		quit(1)
		return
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
	check(train._opening==0.0,"Doors closed for departure")
	check(not train.stopped and train.speed>0.0,"Scheduled departure with rider must start movement")
	for i in 12:
		await physics_frame
	check(player.ride_train==train,"Moving platform retains actual rider")
	player._update_ride(0.1)
	check(player._ride_panel.visible,"Moving ride must show speed and load")
	check(train.TOP_SPEED*3.6>=220 and train.ACCEL*absf(train.END_X-train.STATION_X)>train.TOP_SPEED*train.TOP_SPEED,"Route reaches the arcade speed threshold")
	for kmh in [0.0,99.9,100.0,149.9,150.0,199.9,200.0,230.0]:
		check(player.wind_load(kmh,false,true,0)==0,"Connector always sheltered")
		check(player.wind_load(kmh,false,false,3)==0 and player.wind_load(kmh,true,false,3)==0,"Both hands")
		check((player.wind_load(kmh,false,false,0)>90)==(kmh>=100),"Standing threshold")
		check((player.wind_load(kmh,true,false,1)>0)==(kmh>=200),"Prone threshold")
	train.speed = train.TOP_SPEED
	player.global_position = train.to_global(Vector3(0,3.61,0.65))
	player._camera.rotation.x = -1.30
	player._aim_sight()
	player._sight.force_raycast_update()
	player._update_grip_input(true)
	check(is_instance_valid(train.preview) and train.preview.visible,"Green joint preview")
	player._update_ride(0.1)
	check(player._ride_load==0,"Physical joint shielding")
	player.press_hand(1)
	player._update_grip_input(true)
	check(player.hands==2 and player._joint==1,"Right hand locks joint pose")
	player.press_hand(0)
	player._update_grip_input(true)
	check(player.hands==3 and player._avatar.grip_mask==3,"Two hand pose")
	player.global_position = train.to_global(Vector3(5,3.61,0.3))
	player._update_ride(0.1)
	check(player._ride_load==0,"Both hands at speed")
	player.press_hand(1)
	player._update_grip_input(true)
	check(player.hands==1,"Independent hand release")
	player.press_hand(0)
	player._update_grip_input(true)
	check(player.hands==0,"Final release")
	player._set_crawling(false)
	player._fatigue = 0.69
	player._update_ride(0.02)
	check(player._death_time>0 and player.ride_train==null,"Fast fall causes death")
	player._respawn()
	check(player.global_position.is_equal_approx(player._spawn.origin),"Death respawn")
	train.speed = 120.0/3.6
	player.ride_train = train
	player._fatigue = 0.69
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
