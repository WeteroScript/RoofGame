extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("TRAIN FALL TEST: "+message)
		failed = true

func _run() -> void:
	var world := preload("res://world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	var clock := get_first_node_in_group("game_clock")
	var train := get_first_node_in_group("sapsan") as Node3D
	var player := world.get_node("Player") as CharacterBody3D
	player.global_position = train.to_global(Vector3(-12,train.ROOF_TOP+0.02,0))
	player.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	check(player.ride_train==train and player.is_on_floor(),"Fixture starts supported by the roof")
	clock.minutes = train.departure
	for i in 12:
		await physics_frame
	check(not train.stopped and player.ride_train==train,"Train takes the rider with it")
	train.speed = train.TOP_SPEED
	for i in 6:
		await physics_frame

	# A normal jump on the same roof at top speed must stay controllable.
	player.press_jump()
	var saw_air := false
	for i in 65:
		await physics_frame
		saw_air = saw_air or not player.is_on_floor()
		if is_instance_valid(player._ragdoll):
			break
	check(saw_air and not is_instance_valid(player._ragdoll) and player.ride_train==train,
		"Roof jump rejoins the moving train without ragdoll")
	if failed:
		quit(1)
		return

	# Move continuously off the side with regular player input.
	Input.action_press("roof_back")
	var fell_from_roof := false
	for i in 140:
		await physics_frame
		if is_instance_valid(player._ragdoll):
			fell_from_roof = true
			break
	Input.action_release("roof_back")
	check(fell_from_roof,"Losing the roof puts the player into ragdoll")
	if fell_from_roof:
		check(player.global_position.y>1.5,"Ragdoll starts in the air, before touching the ground")
		check(not is_instance_valid(player.ride_train),"Falling player is no longer a rider")
		check(player._ragdoll.torso.angular_velocity.length()>0.2,"Physical body rotates rather than sliding upright")
		check(player._injury_level==3,"Full speed fall keeps severe injury")
		for i in 10:
			await physics_frame
		check(is_instance_valid(player._ragdoll) and player._player_collider.disabled,
			"Regular standing collider stays disabled while ragdoll is active")
	print("TRAIN FALL TEST: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
