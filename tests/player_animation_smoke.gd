extends SceneTree
# Exercise real input and the imported avatar without needing the full city.
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("PLAYER ANIMATION TEST: "+message)
		failed = true

func _run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	current_scene = scene
	var floor := StaticBody3D.new()
	floor.position.y = -0.5
	scene.add_child(floor)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(30,1,30)
	collider.shape = shape
	floor.add_child(collider)
	var player = preload("res://player.gd").new()
	scene.add_child(player)
	for i in 12:
		await physics_frame
	player.toggle_camera()
	var avatar = player._avatar
	check(is_instance_valid(avatar._anim) and is_instance_valid(avatar._skeleton),"Imported avatar is required for gait regression")
	if failed:
		quit(1)
		return

	var start: Vector3 = player.global_position
	Input.action_press("roof_forward")
	for i in 16:
		await physics_frame
	check(player.global_position.z < start.z-0.15,"Forward input moves toward camera-forward")
	check((-avatar.global_transform.basis.z).dot(Vector3.FORWARD) > 0.9,"Avatar faces forward while pressing forward")
	check(avatar._active == "Walk" and avatar._anim.get_playing_speed() < 0.0,"Imported walk must reverse the backward-authored foot cycle")
	var animation: AnimationPlayer = avatar._anim
	var skeleton: Skeleton3D = avatar._skeleton
	var foot := skeleton.find_bone("Foot_L")
	animation.seek(animation.current_animation_length * 0.68,true)
	var stance_start := skeleton.to_global(skeleton.get_bone_global_pose(foot).origin)
	animation.advance(animation.current_animation_length*0.1/absf(animation.get_playing_speed()))
	var stance_end := skeleton.to_global(skeleton.get_bone_global_pose(foot).origin)
	check(stance_end.z > stance_start.z+0.12,"Planted foot sweeps rearward relative to forward travel")
	Input.action_press("roof_run")
	for i in 16:
		await physics_frame
	check(avatar._active == "Run" and avatar._anim.get_playing_speed() < 0.0,"Imported run must use the same gait correction")
	Input.action_release("roof_run")
	Input.action_release("roof_forward")
	for i in 16:
		await physics_frame
	check(avatar._active == "Idle" and avatar._anim.get_playing_speed() > 0.0,"Idle playback stays normal")

	player.toggle_camera()
	player.toggle_crawl()
	check(player.crawling and not player._third_person,"Enter first-person crawl")
	player._update_gestures(0.02)
	check(player._gesture_view.visible,"First-person crawl shows arms")
	var rest: Vector3 = player._gesture_arms[0].position
	check(rest.y < -0.30,"Crawl hands rest low, not in the ladder reach position")
	var climb_phase: float = player._climb_visual_phase
	Input.action_press("roof_forward")
	var max_reach := 0.0
	for i in 30:
		await physics_frame
		player._update_gestures(1.0/60.0)
		var left: Vector3 = player._gesture_arms[0].position
		var right: Vector3 = player._gesture_arms[1].position
		max_reach = maxf(max_reach,absf(left.z-right.z))
		check(left.y < -0.25 and right.y < -0.25,"Crawl arms stay distinct from high ladder reach")
	check(max_reach > 0.12,"Crawl arms alternate their forward reach during movement")
	check(is_equal_approx(climb_phase,player._climb_visual_phase),"Crawling must not drive the ladder cycle")
	Input.action_release("roof_forward")
	for i in 20:
		await physics_frame
		player._update_gestures(1.0/60.0)
	check(player._gesture_arms[0].position.distance_to(Vector3(-0.24,-0.34,-0.56)) < 0.01,"Crawl arms settle when movement stops")

	player.toggle_crawl()
	player._climbing = true
	player._update_gestures(0.09)
	check(player._gesture_view.visible and not is_equal_approx(climb_phase,player._climb_visual_phase),"Actual ladder still drives the original arm gesture")
	print("PLAYER ANIMATION TEST: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
