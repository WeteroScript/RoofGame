extends CharacterBody3D

const WALK_SPEED := 1.65
const RUN_SPEED := 3.6
const GRAVITY := 9.81
const JUMP_HEIGHT := 0.43
const EYE_HEIGHT := 1.64
const MOUSE_SENSITIVITY := 0.0021
const REACH := 2.65
const STEP_HEIGHT := 0.42
const TouchControls = preload("res://touch_controls.gd")
const InventoryHud = preload("res://inventory_hud.gd")
const GameAudio = preload("res://game_audio.gd")
const Materials = preload("res://surface_materials.gd")
const PlayerAvatar = preload("res://player_avatar.gd")
const ImpactRagdoll = preload("res://impact_ragdoll.gd")
var ride_train: Node3D
var _airborne_train: Node3D
var _train_jump_carry := Vector3.ZERO
var _train_speed_at_leave := 0.0
var crawling := false
const CRAWL_HEIGHT := 0.68
const CRAWL_SPEED := 0.72
const ROOF_WIND_START := 200.0 / 3.6
const ROOF_EXIT_TIME := 0.65
var _ride_rope := false
var _ride_load := 0.0
var _ride_wind: AudioStreamPlayer
var _ride_phase := 0.0
var _ride_gust := 0.0
var _ride_gust_target := 0.0
var _ride_gust_timer := 0.0
var _injury_phase := 0.0
var _holding := false
var _grip_target: Node3D
var _connector_braced := false
var _brace_local_position := Vector3.ZERO
var _roof_exit_train: Node3D
var _roof_exit_from := Vector3.ZERO
var _roof_exit_to := Vector3.ZERO
var _roof_exit_elapsed := 0.0
var _roof_exit_queued := false
var _roof_exit_button := Button.new()
var _crawled_before_brace := false
var _hold_queued := false
var _sheltered := false
var _fatigue := 0.0
var _clock_label := Label.new()
var _ride_panel := VBoxContainer.new()
var _speed_label := Label.new()
var _load_label := Label.new()
var _load_bar := ProgressBar.new()
var _load_fill := StyleBoxFlat.new()
var _injury_label := Label.new()
var _injury_tint := ColorRect.new()
var _injury_left := 0.0
var _injury_level := 0
var _ragdoll: Node3D
var _ragdoll_time := 0.0
var _player_collider: CollisionShape3D
const THIRD_DISTANCE := 3.2
var _third_person := false
var _avatar := PlayerAvatar.new()
var _camera_probe := SphereShape3D.new()
var _clearance_probe := CapsuleShape3D.new()
var _last_clear_position := Vector3.ZERO
var _has_clear_position := false
var _stuck_time := 0.0
var _camera_button: Button
var _step_distance := 0.0
var _climb_sound_timer := 0.0
var _climb_facing := Vector3.FORWARD
var _reach_motion := 0.0
var _jump_visual := 0.0

var _camera := Camera3D.new()
var _sight := RayCast3D.new()
var _reticle := ColorRect.new()
var _touch_controls
var _inventory_hud: Control
var _tool_view := Node3D.new()
var _gesture_view := Node3D.new()
var _gesture_arms: Array[Node3D] = []
var _climb_visual_phase := 0.0
var _crawl_visual_phase := 0.0
var _crawl_visual_amount := 0.0
var _equip_progress := 1.0
var _items := {}
var _inventory_open := false
var _lock_game: Control
var _climbing := false
var _fps := Label.new()
var _hint := Label.new()
var _fps_interval := 0.0
const LockTools = preload("res://lock_tools.gd")
var selected_item := ""
var _pitch := 0.0
var _spawn: Transform3D
var _stride := 0.0
var _bob := 0.0
var _jump_queued := false
var _use_queued := false
var _looking := true


func _ready() -> void:
	add_to_group("player")
	_spawn = global_transform
	for item in LockTools.item_ids():
		_items[item] = true
	if not OS.has_feature("mobile"):
		_bind("roof_left", [KEY_A, KEY_LEFT])
		_bind("roof_right", [KEY_D, KEY_RIGHT])
		_bind("roof_forward", [KEY_W, KEY_UP])
		_bind("roof_back", [KEY_S, KEY_DOWN])
		_bind("roof_run", [KEY_SHIFT])
		_bind("roof_jump", [KEY_SPACE])
		_bind("roof_use", [KEY_E])
		_bind("roof_hold", [KEY_F])
		_bind("roof_crawl", [KEY_C])
		_bind("roof_exit_connector", [KEY_R])

	var capsule := CapsuleShape3D.new()
	capsule.height = 1.78
	capsule.radius = 0.31
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	_player_collider = collider

	_clearance_probe.height = 1.58
	_clearance_probe.radius = 0.27
	safe_margin = 0.006
	max_slides = 8
	floor_snap_length = 0.26
	floor_constant_speed = true
	floor_max_angle = deg_to_rad(48.0)
	_camera.position.y = EYE_HEIGHT
	_camera.current = true
	_camera.fov = 76.0
	_camera.near = 0.11
	_camera.far = 1400.0
	add_child(_camera)
	_sight.target_position = Vector3.FORWARD * REACH
	_sight.add_exception(self)
	add_child(_sight)
	_sight.position.y = EYE_HEIGHT
	_camera_probe.radius = 0.26
	add_child(_avatar)
	_avatar.hide()
	_camera.add_child(_tool_view)
	_tool_view.position = Vector3(0.42, -0.45, -0.76)
	_tool_view.rotation_degrees = Vector3(-12, -16, -18)
	_tool_view.visible = false
	_camera.add_child(_gesture_view)
	for side in [-1,1]:
		var arm := Node3D.new()
		_gesture_view.add_child(arm)
		_gesture_arms.append(arm)
		_hand_box(Vector3(0.13,0.13,0.31),Vector3(0,0,0.10),Color("#343e47"),arm)
		_hand_box(Vector3(0.11,0.085,0.14),Vector3(0,0,-0.10),Color("#b48b69"),arm)
	_gesture_view.hide()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.has_feature("mobile") else Input.MOUSE_MODE_CAPTURED


func _bind(action: StringName, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for code in keys:
		var event := InputEventKey.new()
		event.physical_keycode = code
		InputMap.action_add_event(action, event)


func rotate_view(screen_delta: Vector2) -> void:
	var sensitivity := 0.0030 if OS.has_feature("mobile") else MOUSE_SENSITIVITY
	var turn := -screen_delta.x * sensitivity
	rotate_y(turn)
	# Orbit independently of the visible character while standing still.
	if _third_person and not is_instance_valid(_ragdoll):
		_avatar.rotation.y = wrapf(_avatar.rotation.y-turn,-PI,PI)
	_pitch = clampf(_pitch - screen_delta.y * sensitivity, -1.48, 1.48)
	_camera.rotation.x = _pitch


func toggle_camera() -> void:
	if _inventory_open or _lock_game != null or _climbing or is_instance_valid(_ragdoll):
		return
	_third_person = not _third_person
	_avatar.rotation.y = 0.0
	_avatar.visible = _third_person
	_tool_view.visible = not _third_person and not selected_item.is_empty() and not crawling
	_camera_button.text = "КАМЕРА · 3 ЛИЦО" if _third_person else "КАМЕРА · 1 ЛИЦО"
	GameAudio.play_ui(self, "click")


func _update_camera() -> void:
	var pivot := Vector3(0,_eye_height()+sin(_stride)*_bob,0)
	_camera.rotation.x = _pitch + (sin(_injury_phase*2.7)*0.012 if _injury_level==3 else 0.0)
	if not _third_person:
		_camera.position = pivot
		_avatar.hide()
		return
	# Sweep a sphere back from the eye to keep the camera out of walls.
	var offset := Basis(Vector3.RIGHT,_pitch)*Vector3(0.65,0,THIRD_DISTANCE)
	var start := to_global(pivot)
	var motion := global_transform.basis*offset
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _camera_probe
	query.transform = Transform3D(Basis.IDENTITY,start)
	query.motion = motion
	query.exclude = [get_rid()]
	var fractions := space.cast_motion(query)
	var fraction := fractions[0] if not fractions.is_empty() else 1.0
	# A ray also handles cases where the sphere starts partially inside a wall.
	var ray := PhysicsRayQueryParameters3D.create(start,start+motion)
	ray.exclude = [get_rid()]
	var hit := space.intersect_ray(ray)
	if not hit.is_empty():
		fraction = minf(fraction,maxf(0.0,(start.distance_to(hit["position"])-0.20)/motion.length()))
	# Cast motion ignores an initial overlap. Validate the final position too,
	# so a camera beside a parapet cannot end inside the bridge wall.
	query.motion = Vector3.ZERO
	for i in 5:
		query.transform = Transform3D(Basis.IDENTITY,start+motion*fraction)
		if space.intersect_shape(query,1).is_empty():
			break
		fraction *= 0.5
	_camera.position = pivot+offset*fraction
	_avatar.visible = offset.length()*fraction > 0.85


func _aim_sight() -> void:
	var eye := to_global(Vector3(0,_eye_height(),0))
	var forward := -_camera.global_transform.basis.z
	var end := eye + forward*REACH
	if _third_person:
		# Aim at the crosshair, but validate interaction from the player's eye.
		var camera_origin := _camera.global_position
		var aim := PhysicsRayQueryParameters3D.create(camera_origin,camera_origin+forward*(REACH+THIRD_DISTANCE+1.0))
		aim.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(aim)
		var aim_point: Vector3 = hit["position"] if not hit.is_empty() else aim.to
		if eye.distance_to(aim_point) > 0.02 and (aim_point-eye).dot(forward) > 0.0:
			end = eye+(aim_point-eye).normalized()*minf(REACH,eye.distance_to(aim_point)+0.05)
	_sight.position = to_local(eye)
	_sight.target_position = _sight.to_local(end)


func press_jump() -> void:
	_jump_queued = true


func press_use() -> void:
	_use_queued = true

func press_hold() -> void:
	_hold_queued = true


func _input(event: InputEvent) -> void:
	if OS.has_feature("mobile") or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.is_action_pressed("roof_crawl"):
		toggle_crawl()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_V:
		toggle_camera()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_I or (event.keycode == KEY_ESCAPE and _inventory_open):
		toggle_inventory()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _inventory_open or _lock_game != null or _climbing or is_instance_valid(_ragdoll) or OS.has_feature("mobile"):
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_looking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_jump_queued = false
		_use_queued = false
		return
	if not _looking:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_looking = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventMouseMotion:
		rotate_view(event.relative)
	elif event.is_action_pressed("roof_jump"):
		press_jump()
	elif event.is_action_pressed("roof_use"):
		press_use()
	elif event.is_action_pressed("roof_hold"):
		press_hold()
	elif event.is_action_pressed("roof_exit_connector"):
		press_roof_exit()


func _physics_process(delta: float) -> void:
	_update_status(delta)
	_camera_button.visible = not _inventory_open and _lock_game == null and not _climbing and not is_instance_valid(_ragdoll)
	if is_instance_valid(_ragdoll):
		_update_ragdoll(delta)
		return
	if _climbing:
		_avatar.rotation.y = atan2(-_climb_facing.x,-_climb_facing.z)-rotation.y
		_avatar.update_motion(delta,0.0,false,false,true)
		_update_camera()
		return
	var captured := _looking and _lock_game == null and not _inventory_open
	if is_instance_valid(_roof_exit_train):
		_advance_roof_exit(delta)
		return
	if _connector_braced:
		if is_instance_valid(ride_train) and is_instance_valid(_grip_target):
			# The arcade brace is a fixed pose in the moving connector, independent
			# of floor-snap at high platform speeds.
			global_position = ride_train.to_global(_brace_local_position)
			velocity = Vector3.ZERO
			_jump_queued = false
			_avatar.update_motion(delta,0.0,false,true,false,0.0,true)
			_update_ride(delta)
			_update_camera()
			_aim_sight()
			if _handle_roof_exit_request(captured):
				return
			_update_grip_input(captured)
			_update_interaction(captured)
			return
		_clear_ride()
	var stick := Vector2.ZERO
	if captured:
		stick = _touch_controls.movement if _touch_controls != null else Input.get_vector("roof_left", "roof_right", "roof_forward", "roof_back")
	var running: bool = not crawling and (_touch_controls.running if _touch_controls != null else Input.is_action_pressed("roof_run"))
	var speed := (CRAWL_SPEED if crawling else (RUN_SPEED if running else WALK_SPEED))*float([1.0,0.84,0.66,0.48][_injury_level])
	var target := transform.basis * Vector3(stick.x, 0.0, stick.y) * speed
	var carry := _train_jump_carry if is_instance_valid(_airborne_train) else Vector3.ZERO
	var planar := Vector2(velocity.x-carry.x,velocity.z-carry.z)
	var acceleration := 11.0 if is_on_floor() else 2.0
	# Preserve take-off momentum when the player releases the keys mid-jump.
	if is_on_floor() or not stick.is_zero_approx():
		planar = planar.move_toward(Vector2(target.x, target.z), acceleration * delta)
	velocity.x = planar.x+carry.x
	velocity.z = planar.y+carry.z
	if captured and _jump_queued and is_on_floor() and not crawling:
		GameAudio.play_ui(self, "jump", -13.0, randf_range(0.94,1.08))
		velocity.y = sqrt(2.0 * GRAVITY * JUMP_HEIGHT)
		_jump_visual = 0.30
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	_jump_queued = false
	var grounded := is_on_floor()
	var horizontal_motion := Vector3(velocity.x, 0, velocity.z) * delta
	var fall_speed := velocity.y
	var position_before := global_position
	var previous_train := ride_train
	var airborne_train := _airborne_train
	var platform_before := get_platform_velocity()
	move_and_slide()
	_sync_ride_contact()
	if is_instance_valid(airborne_train) and ride_train==airborne_train:
		# Godot adds platform momentum on takeoff. Once grounded, it carries
		# the character itself, so the velocity becomes platform-relative again.
		velocity.x -= carry.x
		velocity.z -= carry.z
	if _detect_train_fall(previous_train,fall_speed,platform_before):
		return
	if not grounded and is_on_floor() and fall_speed < -1.6:
		GameAudio.play_ui(self, "land", clampf(-17.0-fall_speed*0.8,-16.0,-5.0))
		_avatar.play_action("Land",0.25)
		_jump_visual = -0.25
		if fall_speed < -7.0:
			_apply_impact(-fall_speed)
			if is_instance_valid(_ragdoll):
				return
	if grounded and is_on_wall() and horizontal_motion.length_squared() > 0.0001 and velocity.y <= 0.0:
		_try_step_up(horizontal_motion)
	if not is_instance_valid(ride_train):
		_recover_overlap(delta,position_before,not stick.is_zero_approx())
	else:
		_has_clear_position = false

	var walking := is_on_floor() and not stick.is_zero_approx()
	var pace := Vector2(velocity.x, velocity.z).length()
	if walking:
		_stride = fmod(_stride + delta * pace * 7.0, TAU)
	var moved := get_position_delta()
	if is_instance_valid(ride_train):
		moved -= get_platform_velocity()*delta
	var horizontal_distance := Vector2(moved.x,moved.z).length()
	if captured and walking and horizontal_distance > 0.001:
		_step_distance += horizontal_distance
		var spacing := 0.50 if crawling else (1.03 if running else 0.72)
		if _step_distance >= spacing:
			_step_distance = fmod(_step_distance,spacing)
			GameAudio.play_ui(self, "run" if running else "walk", -10.0 if running else -15.0, randf_range(0.88,1.14))
	else:
		_step_distance = 0.0
	_bob = lerpf(_bob, 0.012 if walking else 0.0, minf(1.0, delta * 10.0))
	var actual_pace := horizontal_distance / maxf(delta,0.001) if walking else 0.0
	# Face the intended camera-relative movement, not the displacement left
	# after collisions, floor snapping or a moving platform.
	if _third_person and stick.length_squared() > 0.01:
		var heading := atan2(-stick.x,-stick.y)
		_avatar.rotation.y = lerp_angle(_avatar.rotation.y,heading,1.0-exp(-delta*18.0))
	_avatar.update_motion(delta,actual_pace,running,is_on_floor(),false,velocity.y,crawling)
	if is_instance_valid(ride_train):
		_update_ride(delta)
		if is_instance_valid(_ragdoll):
			return
	if global_position.y < -12.0:
		_clear_ride()
		global_transform = _spawn
		_apply_injury(3)
		_has_clear_position = false
		_stuck_time = 0.0
		velocity = Vector3.ZERO
		_pitch = 0.0
		_camera.rotation.x = 0.0
	_update_camera()
	_aim_sight()
	if _handle_roof_exit_request(captured):
		return
	_update_grip_input(captured)
	_update_interaction(captured)


func _try_step_up(horizontal_motion: Vector3) -> void:
	# Test all three segments with the real capsule before committing a step.
	# In particular, never teleport vertically when the forward path is blocked.
	var direction := horizontal_motion.normalized()
	var ahead := global_position+direction*0.36
	var query := PhysicsRayQueryParameters3D.create(ahead+Vector3.UP*(STEP_HEIGHT+0.12),ahead-Vector3.UP*0.10)
	query.exclude = [get_rid()]
	query.collision_mask = collision_mask
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var surface: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var rise := surface.y-global_position.y
	if rise < 0.07 or rise > STEP_HEIGHT or normal.dot(Vector3.UP)<cos(floor_max_angle):
		return
	var up := Vector3.UP*(rise+0.045)
	var raised := global_transform.translated(up)
	if test_move(global_transform,up) or test_move(raised,horizontal_motion):
		return
	var forward_pose := raised.translated(horizontal_motion)
	var down := Vector3.DOWN*(rise+0.055)
	var contact := KinematicCollision3D.new()
	if not test_move(forward_pose,down,contact):
		return
	if contact.get_normal().dot(Vector3.UP)<cos(floor_max_angle):
		return
	global_transform = forward_pose.translated(contact.get_travel())
	apply_floor_snap()


func _inside_solid(at: Vector3) -> bool:
	# Use a slightly smaller capsule lifted above the foot contact to ignore
	# normal floor/stair contacts while detecting genuine body penetration.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _clearance_probe
	query.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*(0.39 if crawling else 0.94))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()


func _recover_overlap(delta: float, previous: Vector3, wants_move: bool) -> void:
	# Keep the latest clear grounded position. Never recover merely because
	# the player presses against an ordinary wall.
	var travelled := Vector2(global_position.x-previous.x,global_position.z-previous.z).length()
	if wants_move and travelled < 0.004:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	if _stuck_time < 0.25:
		if is_on_floor() and (not _has_clear_position or global_position.distance_to(_last_clear_position)>0.12):
			if not _inside_solid(global_position):
				_last_clear_position = global_position
				_has_clear_position = true
		return
	if not _inside_solid(global_position):
		_stuck_time = 0.0
		return
	# Recover only to a recently visited clear pose nearby, not across the map.
	if _has_clear_position and global_position.distance_to(_last_clear_position)<1.25 and not _inside_solid(_last_clear_position):
		global_position = _last_clear_position
		velocity = Vector3.ZERO
		apply_floor_snap()
	_stuck_time = 0.0


func _update_interaction(captured: bool) -> void:
	_sight.force_raycast_update()
	var hit := _sight.get_collider() as Node
	_hint.text = ""
	var usable := false
	if captured and hit != null and hit.has_method("interact") and hit.has_method("prompt"):
		_hint.text = str(hit.call("prompt", self))
		usable = not _hint.text.is_empty()
		if usable and _use_queued:
			var toward := to_local(_sight.get_collision_point())
			if Vector2(toward.x,toward.z).length() > 0.1:
				_avatar.rotation.y = atan2(-toward.x,-toward.z)
			_avatar.play_action("Reach",0.48)
			_reach_motion = 0.48
			hit.call("interact", self)
	var hold_available := false
	if captured and is_instance_valid(ride_train):
		hold_available = _holding or ride_train.has_game_grip(_camera.global_position,-_camera.global_transform.basis.z,_grip_origin())
		if _holding:
			_hint.text = "Упор · нажмите ещё раз, чтобы отпустить" if _connector_braced else "Удержание · нажмите ещё раз, чтобы отпустить"
		elif hold_available and not usable:
			_hint.text = "Принять упор · ДЕРЖАТЬСЯ" if ride_train.is_in_connector(global_position) else "ДЕРЖАТЬСЯ"
	_use_queued = false
	if _touch_controls != null:
		_touch_controls.set_action_available(usable)
		_touch_controls.set_hold_available(hold_available)
	else:
		_reticle.visible = captured
		_reticle.color = Color("#a5e5c7") if usable else Color("#fffdf0b8")


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_inventory_hud = InventoryHud.new()
	_inventory_hud.player = self
	layer.add_child(_fps)
	_fps.position = Vector2(15, 12)
	_fps.add_theme_constant_override("outline_size", 4)
	layer.add_child(_clock_label)
	_clock_label.position = Vector2(15,42)
	_clock_label.add_theme_font_size_override("font_size",22)
	_clock_label.add_theme_constant_override("outline_size",4)
	layer.add_child(_injury_tint)
	_injury_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_injury_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_injury_tint.color = Color(0.42,0.02,0.03,0)
	_injury_tint.hide()
	layer.add_child(_injury_label)
	_injury_label.position = Vector2(15,78)
	_injury_label.add_theme_constant_override("outline_size",4)
	_injury_label.modulate = Color("#ffc5b5")
	_injury_label.hide()
	layer.add_child(_ride_panel)
	_ride_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_ride_panel.offset_left = -158
	_ride_panel.offset_right = 158
	_ride_panel.offset_top = 18
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_label.add_theme_font_size_override("font_size",30)
	_speed_label.add_theme_constant_override("outline_size",5)
	_ride_panel.add_child(_speed_label)
	_load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_load_label.add_theme_constant_override("outline_size",4)
	_ride_panel.add_child(_load_label)
	_load_bar.custom_minimum_size = Vector2(316,20)
	_load_bar.show_percentage = false
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#35434b")
	_load_bar.add_theme_stylebox_override("background",track)
	_load_fill.bg_color = Color("#6de1b0")
	_load_bar.add_theme_stylebox_override("fill",_load_fill)
	_ride_panel.add_child(_load_bar)
	_roof_exit_button.text = "НА КРЫШУ" if OS.has_feature("mobile") else "НА КРЫШУ · R"
	_roof_exit_button.custom_minimum_size = Vector2(188,52)
	_roof_exit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_roof_exit_button.focus_mode = Control.FOCUS_NONE
	_roof_exit_button.add_theme_font_size_override("font_size",22)
	_roof_exit_button.pressed.connect(press_roof_exit)
	_ride_panel.add_child(_roof_exit_button)
	_roof_exit_button.hide()
	_ride_panel.hide()
	layer.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_hint.offset_left = -235
	_hint.offset_right = 235
	_hint.offset_top = 18
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override("outline_size", 4)
	layer.add_child(_inventory_hud)
	_inventory_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_camera_button = Button.new()
	layer.add_child(_camera_button)
	_camera_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_camera_button.offset_left = -192
	_camera_button.offset_right = -12
	_camera_button.offset_top = 88
	_camera_button.offset_bottom = 144
	_camera_button.text = "КАМЕРА · 1 ЛИЦО"
	_camera_button.add_theme_font_size_override("font_size",16)
	_camera_button.pressed.connect(toggle_camera)
	if OS.has_feature("mobile"):
		_camera_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_roof_exit_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_touch_controls = TouchControls.new()
		_touch_controls.player = self
		layer.add_child(_touch_controls)
		_touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	var overlay := Control.new()
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_reticle)
	_reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_reticle.offset_left = -3
	_reticle.offset_top = -3
	_reticle.offset_right = 3
	_reticle.offset_bottom = 3
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE


func has_item(item_id: String) -> bool:
	return _items.has(item_id)


func acquire_item(item_id: String) -> void:
	if LockTools.stage_for(item_id) < 0 and item_id != "rope":
		return
	_items[item_id] = true
	if selected_item != item_id:
		select_item(item_id)


func toggle_inventory() -> void:
	if _lock_game != null or _climbing or is_instance_valid(_roof_exit_train) or is_instance_valid(_ragdoll) or not is_instance_valid(_inventory_hud):
		return
	_inventory_open = not _inventory_open
	GameAudio.play_ui(self, "click")
	_inventory_hud.call("set_open", _inventory_open)
	_jump_queued = false
	_use_queued = false
	if _touch_controls != null:
		_touch_controls.reset_controls()
		_touch_controls.set_process_input(not _inventory_open)
		_touch_controls.visible = not _inventory_open
	else:
		_looking = not _inventory_open
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _inventory_open else Input.MOUSE_MODE_CAPTURED


func select_item(item_id: String) -> void:
	if not has_item(item_id):
		return
	selected_item = "" if selected_item == item_id else item_id
	GameAudio.play_ui(self, "equip", -14.0)
	_rebuild_hand_item()
	_avatar.equip_item(selected_item)
	_avatar.play_action("Equip",0.42)
	if is_instance_valid(_inventory_hud):
		_inventory_hud.call("refresh")


func _hand_box(size: Vector3, at: Vector3, tint: Color, parent: Node3D = null) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var family := "metal"
	if tint == Color("#b48b69"):
		family = "plain"
	elif tint == Color("#343e47"):
		family = "fabric"
	elif tint in [Color("#d28a3e"),Color("#536875")]:
		family = "rubber"
	var mat := Materials.surface(family,tint,false)
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = mat
	piece.position = at
	(parent if parent != null else _tool_view).add_child(piece)


func _rebuild_hand_item() -> void:
	for piece in _tool_view.get_children():
		piece.queue_free()
	_tool_view.visible = not _third_person and not selected_item.is_empty()
	_equip_progress = 0.0
	if selected_item.is_empty():
		return
	if selected_item == "rope":
		var coil := TorusMesh.new()
		coil.inner_radius = 0.09
		coil.outer_radius = 0.17
		var loop := MeshInstance3D.new()
		loop.mesh = coil
		loop.material_override = Materials.surface("fabric",Color("#beae8e"),false)
		_tool_view.add_child(loop)
		return
	# First-person hand remains attached to the camera during movement.
	_hand_box(Vector3(0.17, 0.22, 0.16), Vector3(0, -0.35, 0.07), Color("#b48b69"))
	if LockTools.stage_for(selected_item) == 0:
		_hand_box(Vector3(0.13, 0.29, 0.13), Vector3(0, -0.16, 0), Color("#d28a3e"))
		_hand_box(Vector3(0.035, 0.42, 0.035), Vector3(0, 0.19, 0), Color("#c8d4d7"))
		_hand_box(Vector3(0.053, 0.045, 0.053), Vector3(0, 0.41, 0), Color("#f0eee3"))
	else:
		_hand_box(Vector3(0.11, 0.24, 0.10), Vector3(0, -0.18, 0), Color("#536875"))
		_hand_box(Vector3(0.024, 0.48, 0.024), Vector3(0, 0.17, 0), Color("#c4d2d3"))
		_hand_box(Vector3(0.024, 0.025, 0.15), Vector3(0, 0.42, -0.065), Color("#c4d2d3"))


func _process(delta: float) -> void:
	_reach_motion = maxf(0.0,_reach_motion-delta)
	_jump_visual = move_toward(_jump_visual,0.0,delta)
	_update_gestures(delta)
	if _climbing:
		_climb_sound_timer -= delta
		if _climb_sound_timer <= 0.0:
			_climb_sound_timer = 0.36
			GameAudio.play_ui(self, "metal_drop", -20.0, randf_range(1.15,1.4))
	_fps_interval -= delta
	if _fps_interval <= 0:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
		_fps_interval = 0.5
	if _tool_view.visible:
		_equip_progress = minf(1.0, _equip_progress + delta * 4.0)
		var reach := sin(PI*_reach_motion/0.48)
		_tool_view.position.y = -0.45 - (1.0 - _equip_progress) * 0.46 + reach*0.12 - absf(_jump_visual)*0.20
		_tool_view.position.z = -0.76 - reach*0.25
		if crawling or _holding:
			_tool_view.hide()

func _update_gestures(delta: float) -> void:
	if is_instance_valid(_ragdoll):
		_gesture_view.hide()
		return
	var on_climb := _climbing or is_instance_valid(_roof_exit_train)
	var gripping := _holding and is_instance_valid(_grip_target)
	_gesture_view.visible = not _third_person and (on_climb or gripping or crawling or (_reach_motion > 0.0 and selected_item.is_empty()))
	if not _gesture_view.visible:
		return
	if on_climb:
		_climb_visual_phase += delta*TAU/0.72
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var wave := sin(_climb_visual_phase+i*PI)
			_gesture_arms[i].show()
			_gesture_arms[i].position = Vector3(side*0.28,-0.18+wave*0.23,-0.65)
			_gesture_arms[i].rotation.x = -0.75-wave*0.25
	elif gripping:
		# Separate first-person brace silhouette; do not loop ladder or crawl gestures.
		var bias := clampf(_camera.to_local(_grip_target.global_position).x*0.2,-0.13,0.13)
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			_gesture_arms[i].show()
			_gesture_arms[i].position = Vector3(side*0.23+bias,-0.30,-0.71)
			_gesture_arms[i].rotation.x = -0.22
	elif crawling:
		var crawl_pace := Vector2(velocity.x,velocity.z).length() if is_on_floor() else 0.0
		_crawl_visual_amount = move_toward(_crawl_visual_amount,clampf(crawl_pace/CRAWL_SPEED,0.0,1.0),delta*7.0)
		_crawl_visual_phase = fposmod(_crawl_visual_phase+delta*TAU*crawl_pace/0.86,TAU)
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var phase := _crawl_visual_phase+i*PI
			# Palms stay low: each arm reaches forward, plants, then retracts.
			var swing := sin(phase)*_crawl_visual_amount
			var lift := maxf(0.0,cos(phase))*_crawl_visual_amount
			_gesture_arms[i].show()
			_gesture_arms[i].position = Vector3(side*0.24,-0.34+lift*0.07,-0.56-swing*0.20)
			_gesture_arms[i].rotation.x = -0.12-lift*0.20
	else:
		_gesture_arms[0].hide()
		_gesture_arms[1].show()
		var reach := sin(PI*_reach_motion/0.48)
		_gesture_arms[1].position = Vector3(0.31,-0.45+reach*0.26,-0.65-reach*0.30)
		_gesture_arms[1].rotation.x = -0.15


func play_lock(stage: int, complete: Callable) -> void:
	if _lock_game != null or _inventory_open or is_instance_valid(ride_train):
		return
	var game := preload("res://lock_game.gd").new()
	game.stage = stage
	game.tool = selected_item
	_lock_game = game
	_inventory_hud.hide()
	if _touch_controls != null:
		_touch_controls.reset_controls()
		_touch_controls.set_process_input(false)
		_touch_controls.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_inventory_hud.get_parent().add_child(game)
	game.finished.connect(func(won: bool):
		game.queue_free()
		_lock_game = null
		_inventory_hud.show()
		if _touch_controls != null:
			_touch_controls.set_process_input(true)
			_touch_controls.show()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if won:
			complete.call()
	, CONNECT_ONE_SHOT)

func climb(points: Array[Vector3], facing := Vector3.FORWARD, complete := Callable()) -> void:
	if _climbing:
		return
	_climbing = true
	_has_clear_position = false
	_stuck_time = 0.0
	_climb_facing = facing
	_climb_visual_phase = 0.0
	_tool_view.hide()
	_climb_sound_timer = 0.0
	GameAudio.play_ui(self, "equip", -12.0)
	velocity = Vector3.ZERO
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var previous := global_position
	for point in points:
		tween.tween_property(self, "global_position", point, previous.distance_to(point) / 1.6)
		previous = point
	tween.tween_callback(func():
		_jump_queued = false
		_use_queued = false
		_climbing = false
		_tool_view.visible = not _third_person and not selected_item.is_empty()
		if complete.is_valid():
			complete.call())


func _eye_height() -> float:
	return 0.48 if crawling else EYE_HEIGHT

func toggle_crawl() -> void:
	if _inventory_open or _lock_game!=null or _climbing or _connector_braced or is_instance_valid(_roof_exit_train) or is_instance_valid(_ragdoll):
		return
	if not crawling and not is_on_floor():
		return
	if crawling:
		var standing := CapsuleShape3D.new()
		standing.radius = 0.31
		standing.height = 1.78
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = standing
		query.transform = Transform3D(Basis.IDENTITY,global_position+Vector3.UP*0.93)
		query.exclude = [get_rid()]
		query.collision_mask = collision_mask
		if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
			return
	_set_crawling(not crawling)

func _set_crawling(value: bool) -> void:
	crawling = value
	var capsule := _player_collider.shape as CapsuleShape3D
	capsule.height = CRAWL_HEIGHT if crawling else 1.78
	_player_collider.position.y = capsule.height*0.5
	_clearance_probe.height = 0.60 if crawling else 1.58
	_has_clear_position = false
	_jump_queued = false
	if _touch_controls!=null:
		_touch_controls.queue_redraw()
	_tool_view.visible = not _third_person and not selected_item.is_empty() and not crawling

func _sync_ride_contact() -> void:
	var train: Node3D
	if is_on_floor():
		# Use the actual supporting body, not a zone or saved player offset.
		for i in get_slide_collision_count():
			var contact := get_slide_collision(i)
			var body := contact.get_collider() as Node3D
			if body!=null and body.is_in_group("sapsan") and contact.get_normal().dot(Vector3.UP)>0.7:
				train = body
				break
		if train==null:
			var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.12,global_position-Vector3.UP*0.18)
			ray.exclude = [get_rid()]
			ray.collision_mask = collision_mask
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty() and hit["collider"].is_in_group("sapsan"):
				train = hit["collider"] as Node3D
	if train==ride_train:
		return
	_clear_ride()
	ride_train = train
	if train!=null:
		_ride_phase = 0.0
		_ride_gust = 0.0
		_ride_gust_target = 0.0
		_ride_gust_timer = 0.0

func _detect_train_fall(previous_train: Node3D, vertical_speed: float, platform_before: Vector3) -> bool:
	if is_instance_valid(ride_train):
		_airborne_train = null
		return false
	if is_instance_valid(previous_train) and not previous_train.stopped:
		_airborne_train = previous_train
		_train_jump_carry = platform_before
		_train_speed_at_leave = float(previous_train.speed)
	if not is_instance_valid(_airborne_train):
		return false
	# Loss of floor contact alone is also how normal roof jumps begin. Wait
	# while the avatar is still over the playable deck, unless it hit elsewhere.
	if not is_on_floor() and _airborne_train.can_land_back_on_deck(global_position):
		return false
	var movement := get_real_velocity()
	var horizontal := Vector2(movement.x,movement.z).limit_length(24.0)
	var launch := Vector3(horizontal.x,clampf(vertical_speed,-20.0,5.0),horizontal.y)
	var injury := 3 if _train_speed_at_leave>=40.0 else (2 if _train_speed_at_leave>=15.0 else 1)
	_apply_injury(injury)
	_start_ragdoll(global_position,launch)
	# Give the physical torso an initial roll rather than leaving a rigid
	# upright pose until the first collision.
	if is_instance_valid(_ragdoll):
		_ragdoll.torso.angular_velocity = Vector3(1.65,0.25,-0.80)
	return true

func _clear_ride() -> void:
	ride_train = null
	_airborne_train = null
	_train_jump_carry = Vector3.ZERO
	_train_speed_at_leave = 0.0
	_roof_exit_train = null
	_roof_exit_queued = false
	_roof_exit_button.hide()
	_ride_rope = false
	_ride_load = 0.0
	_release_grip()
	_hold_queued = false
	_sheltered = false
	_fatigue = 0.0
	_ride_panel.hide()
	_stop_ride_wind()
	if _touch_controls!=null:
		_touch_controls.set_hold_available(false)

func train_prompt(train: Node3D) -> String:
	if ride_train==train and selected_item=="rope":
		return "Верёвка: снять" if _ride_rope else "Верёвка: использовать"
	return ""

func train_interact(train: Node3D) -> void:
	if ride_train==train and selected_item=="rope":
		_ride_rope = not _ride_rope
		_avatar.play_action("Reach",0.48)
		GameAudio.play_ui(self,"equip")

func _can_exit_connector() -> bool:
	return (is_instance_valid(ride_train) and not ride_train.stopped and ride_train.speed > 0.1
		and (_connector_braced or is_on_floor()) and ride_train.is_in_connector(global_position)
		and not _inventory_open and _lock_game == null and not _climbing and _looking
		and not is_instance_valid(_ragdoll) and not is_instance_valid(_roof_exit_train))

func press_roof_exit() -> void:
	_roof_exit_queued = true

func press_roof_exit_at(point: Vector2) -> bool:
	if not _roof_exit_button.is_visible_in_tree() or not _roof_exit_button.get_global_rect().has_point(point):
		return false
	press_roof_exit()
	return true

func _handle_roof_exit_request(captured: bool) -> bool:
	var requested := _roof_exit_queued
	_roof_exit_queued = false
	# Validate after the platform has carried the player for this physics tick.
	if not requested or not captured or not _can_exit_connector():
		return false
	_begin_roof_exit()
	return true

func _begin_roof_exit() -> void:
	var start: Vector3 = ride_train.to_local(global_position)
	var center := start.x
	for x: float in ride_train.CONNECTOR_X:
		if absf(start.x-x)<0.90:
			center = x
			break
	# A short animated move between two positions on the fictional game mesh.
	var forward: Vector3 = ride_train.global_transform.basis.inverse()*(-_camera.global_transform.basis.z)
	var side := signf(forward.x) if absf(forward.x)>0.25 else (-1.0 if start.x<center else 1.0)
	_roof_exit_train = ride_train
	_roof_exit_from = start
	_roof_exit_to = Vector3(center+side*2.15,float(ride_train.ROOF_TOP)+0.025,0.0)
	_roof_exit_elapsed = 0.0
	_release_grip()
	_hold_queued = false
	_jump_queued = false
	_use_queued = false
	_roof_exit_button.hide()
	_tool_view.hide()
	velocity = Vector3.ZERO
	_climb_visual_phase = 0.0
	var facing := to_local(_roof_exit_train.to_global(_roof_exit_to))
	_avatar.rotation.y = atan2(-facing.x,-facing.z)
	GameAudio.play_ui(self,"equip",-15.0)

func _advance_roof_exit(delta: float) -> void:
	_roof_exit_elapsed += delta
	var progress := clampf(_roof_exit_elapsed/ROOF_EXIT_TIME,0.0,1.0)
	var pos := _roof_exit_from.lerp(_roof_exit_to,smoothstep(0.22,0.95,progress))
	# Raise the capsule first, then move toward the roof without crossing the model.
	pos.y = lerpf(_roof_exit_from.y,_roof_exit_to.y,smoothstep(0.0,0.39,progress))
	pos.y += 0.14*smoothstep(0.08,0.40,progress)*(1.0-smoothstep(0.72,1.0,progress))
	global_position = _roof_exit_train.to_global(pos)
	velocity = Vector3.ZERO
	_jump_queued = false
	_hold_queued = false
	_roof_exit_queued = false
	_avatar.update_motion(delta,0.0,false,false,true)
	_update_ride(delta)
	_update_camera()
	_aim_sight()
	_update_interaction(false)
	if progress>=1.0:
		_roof_exit_train = null
		_tool_view.visible = not _third_person and not selected_item.is_empty() and not crawling

func _grip_origin() -> Vector3:
	return global_position+Vector3.UP*_eye_height()*0.55

func _release_grip() -> void:
	_holding = false
	_grip_target = null
	_avatar.set_grip_target(null)
	_tool_view.visible = not _third_person and not selected_item.is_empty() and not crawling
	if _connector_braced:
		_connector_braced = false
		if not _crawled_before_brace and crawling and is_on_floor():
			toggle_crawl()
		_crawled_before_brace = false
	if _touch_controls!=null:
		_touch_controls.queue_redraw()

func _update_grip_input(captured: bool) -> void:
	var requested := _hold_queued
	_hold_queued = false
	if not requested or not captured or not is_instance_valid(ride_train):
		return
	if _holding:
		_release_grip()
		return
	var target: Node3D = ride_train.find_game_grip(_camera.global_position,-_camera.global_transform.basis.z,_grip_origin())
	if not is_instance_valid(target):
		return
	_grip_target = target
	_holding = true
	_connector_braced = ride_train.is_connector_grip(target)
	if _connector_braced:
		_crawled_before_brace = crawling
		_brace_local_position = ride_train.to_local(global_position)
		_set_crawling(true)
		velocity = Vector3.ZERO
		var facing := to_local(target.global_position)
		if Vector2(facing.x,facing.z).length() > 0.05:
			_avatar.rotation.y = atan2(-facing.x,-facing.z)
	_avatar.set_grip_target(target)
	_tool_view.hide()
	GameAudio.play_ui(self,"equip",-15.0)
	if _touch_controls!=null:
		_touch_controls.queue_redraw()

func _arcade_load(base: float, cover: bool, prone: bool) -> float:
	if cover:
		return 0.0
	return clampf(base*(0.50 if prone else 1.0),0.0,100.0)

func _update_ride(delta: float) -> void:
	_ride_phase += delta
	var moving: bool = not ride_train.stopped
	if _holding and (not is_instance_valid(_grip_target) or _grip_target.global_position.distance_to(_grip_origin())>1.28):
		_release_grip()
	_sheltered = ride_train.is_in_connector(global_position)
	var airflow: bool = moving and not _sheltered and not is_instance_valid(_roof_exit_train) and ride_train.speed >= ROOF_WIND_START
	if airflow:
		# Arcade balance curve; no wind below the game's speed threshold.
		_ride_gust_timer -= delta
		if _ride_gust_timer<=0.0:
			_ride_gust_timer = randf_range(5.0,10.0)
			_ride_gust_target = randf_range(19.0,36.0) if randf()<0.22 else randf_range(0.0,11.0)
		_ride_gust = move_toward(_ride_gust,_ride_gust_target,delta*8.0)
		var progress := clampf(inverse_lerp(ROOF_WIND_START,float(ride_train.TOP_SPEED),float(ride_train.speed)),0.0,1.0)
		var demand := lerpf(8.0,71.0+_ride_gust+sin(_ride_phase*1.7)*3.0,progress)
		if not _holding:
			demand += 14.0*progress
		if _ride_rope:
			demand = maxf(2.0,demand-9.0)
		_ride_load = move_toward(_ride_load,_arcade_load(demand,false,crawling),delta*34.0)
	else:
		# Sheltered players never retain stale load or exhaustion from the roof.
		_ride_load = 0.0
		_fatigue = 0.0
		_ride_gust = 0.0
		_ride_gust_target = 0.0
		_ride_gust_timer = 0.0
	_ride_panel.visible = moving and not _inventory_open
	_roof_exit_button.visible = _can_exit_connector()
	_update_ride_wind(airflow,float(ride_train.speed))
	_speed_label.text = "%d км/ч" % roundi(ride_train.speed*3.6)
	var state := "Упор" if _connector_braced else ("Удержание" if _holding else "Свободно")
	if crawling:
		state += " · лёжа"
	if _sheltered:
		state += " · укрытие"
	if _ride_rope:
		state += " · верёвка"
	_load_label.text = "Сопротивление воздуха: %d %%\n%s" % [roundi(_ride_load),state]
	_load_bar.value = _ride_load
	_load_fill.bg_color = Color("#e45c56") if _ride_load>85.0 else (Color("#e6b96b") if _ride_load>70.0 else Color("#6de1b0"))
	# Brief exhaustion cue, then let the relaxed physical body inherit motion.
	if _ride_load>90.0:
		_fatigue += delta
		_avatar.play_action("Exhausted",0.25)
		if _fatigue<0.35:
			return
		var motion := get_platform_velocity()*0.32+Vector3(velocity.x,0,velocity.z)
		var origin := global_position
		_clear_ride()
		_apply_injury(3)
		_start_ragdoll(origin,motion)
	else:
		_fatigue = maxf(0.0,_fatigue-delta*2.0)

func _apply_injury(level: int) -> void:
	_injury_level = maxi(_injury_level,level)
	_injury_left = maxf(_injury_left,float([0,30,90,180][_injury_level]))
	GameAudio.play_ui(self,"land",-7.0)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(90)

func _apply_impact(speed: float) -> void:
	var level := 1 if speed<11.0 else (2 if speed<16.0 else 3)
	_apply_injury(level)
	_blood_mark(global_position)
	if level>=2:
		_start_ragdoll(global_position,Vector3(velocity.x,0,velocity.z))

func _start_ragdoll(at: Vector3, motion: Vector3) -> void:
	if is_instance_valid(_ragdoll):
		return
	if _inventory_open:
		toggle_inventory()
	_clear_ride()
	_ragdoll = ImpactRagdoll.new()
	get_tree().current_scene.add_child(_ragdoll)
	_ragdoll.build(at,rotation.y+_avatar.rotation.y,motion,_avatar)
	if crawling:
		_set_crawling(false)
	_ragdoll_time = 0.0
	_player_collider.set_deferred("disabled",true)
	_avatar.hide()
	_tool_view.hide()
	_gesture_view.hide()
	_hint.text = ""
	if _touch_controls != null:
		_touch_controls.reset_controls()
		_touch_controls.set_action_available(false)
		_touch_controls.set_hold_available(false)
	velocity = Vector3.ZERO

func _update_ragdoll(delta: float) -> void:
	_ragdoll_time += delta
	var body: RigidBody3D = _ragdoll.torso
	global_position = body.global_position-Vector3.UP*0.75
	_camera.position = Vector3(0,1.8,3.0) if _third_person else Vector3(0,1.0,0)
	_avatar.hide()
	_hint.text = "Восстановление равновесия…"
	if body.global_position.y < -25.0:
		global_transform = _spawn
		_finish_ragdoll()
		return
	if _ragdoll_time<1.0 or not _ragdoll.settled(delta):
		return
	var ray_start := body.global_position+Vector3.UP*0.4
	var ray := PhysicsRayQueryParameters3D.create(ray_start,ray_start-Vector3.UP*2.0)
	ray.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit["collider"].is_in_group("sapsan"):
		hit = {}
	if hit.is_empty():
		return
	var landing: Vector3 = hit["position"]
	var standing := landing+Vector3.UP*0.08
	if _inside_solid(standing):
		return
	global_position = standing
	_blood_mark(landing)
	_finish_ragdoll()

func _finish_ragdoll() -> void:
	_hint.text = ""
	_ragdoll.queue_free()
	_ragdoll = null
	_player_collider.set_deferred("disabled",false)
	_has_clear_position = false
	_stuck_time = 0.0
	_tool_view.visible = not _third_person and not selected_item.is_empty()
	velocity = Vector3.ZERO

func _update_status(delta: float) -> void:
	var clock := get_tree().get_first_node_in_group("game_clock")
	if clock!=null:
		_clock_label.text = clock.format_time(clock.minutes)
	_clock_label.visible = _lock_game == null and not _inventory_open
	_injury_left = maxf(0.0,_injury_left-delta)
	if _injury_left<=0.0:
		_injury_level = 0
	_injury_label.visible = _injury_level>0 and _lock_game == null and not _inventory_open
	_injury_tint.visible = _injury_label.visible
	_injury_tint.color.a = 0.045*_injury_level
	_injury_phase += delta
	if _injury_level>0:
		var labels := ["","Ушиб","Травма","Тяжёлая травма · сотрясение"]
		_injury_label.text = "%s · %d:%02d" % [labels[_injury_level],ceili(_injury_left)/60,ceili(_injury_left)%60]


func _update_ride_wind(moving: bool, speed: float) -> void:
	if not moving:
		_stop_ride_wind()
		return
	if not is_instance_valid(_ride_wind):
		_ride_wind = AudioStreamPlayer.new()
		_ride_wind.stream = GameAudio.stream("wind_loop")
		add_child(_ride_wind)
		_ride_wind.play()
	var progress := clampf(inverse_lerp(ROOF_WIND_START,float(ride_train.TOP_SPEED),speed),0.0,1.0)
	_ride_wind.volume_db = lerpf(-35.0,-11.0,progress)

func _stop_ride_wind() -> void:
	if is_instance_valid(_ride_wind):
		_ride_wind.queue_free()
		_ride_wind = null


func _blood_mark(at: Vector3) -> void:
	# Small non-graphic stylized impact marks, automatically cleared.
	var mark := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	mesh.radial_segments = 8
	mesh.rings = 4
	mark.mesh = mesh
	mark.material_override = Materials.surface("plain",Color("#772e34"),false)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(mark)
	mark.global_position = at+Vector3.UP*0.025
	mark.scale = Vector3(1.0+_injury_level*0.35,0.05,0.8)
	get_tree().create_timer(maxf(1.0,_injury_left)).timeout.connect(mark.queue_free)
