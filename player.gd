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
var _surface_climb: Node3D
var _climb_normal := Vector3.ZERO
var crawling := false
const CRAWL_HEIGHT := 0.68
const CRAWL_SPEED := 0.72
var _ride_rope := false
var _ride_load := 0.0
var _ride_wind: AudioStreamPlayer
var _injury_phase := 0.0
var hands := 0
var _hand_queue := 0
var _joint := -1
var _grip_yaw := 0.0
var _aimed_train: Node3D
var _departure_speed := 0.0
var _death_time := 0.0
var _death_screen := ColorRect.new()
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
		_bind("roof_left_hand", [KEY_1])
		_bind("roof_hold", [KEY_F,KEY_2])
		_bind("roof_crawl", [KEY_C])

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
	if _death_time>0 or _inventory_open or _lock_game != null or _climbing or is_instance_valid(_ragdoll):
		return
	_third_person = not _third_person
	_avatar.rotation.y = 0.0
	_avatar.visible = _third_person
	_tool_view.visible = not _third_person and not selected_item.is_empty() and not crawling and not is_instance_valid(_surface_climb)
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

func press_hand(index: int) -> void:
	if _death_time<=0 and index in [0,1]:
		_hand_queue ^= 1<<index


func _input(event: InputEvent) -> void:
	if _death_time>0:
		return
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
	if _death_time>0 or _inventory_open or _lock_game != null or _climbing or is_instance_valid(_ragdoll) or OS.has_feature("mobile"):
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
		press_hand(1)
	elif event.is_action_pressed("roof_left_hand"):
		press_hand(0)


func _physics_process(delta: float) -> void:
	if _death_time>0:
		_death_time -= delta
		if _death_time<=0:
			_respawn()
		return
	_update_status(delta)
	_camera_button.visible = not _inventory_open and _lock_game == null and not _climbing and not is_instance_valid(_ragdoll)
	if is_instance_valid(_ragdoll):
		_update_ragdoll(delta)
		return
	if is_instance_valid(_surface_climb):
		_update_surface_climb(delta)
		return
	if _climbing:
		_avatar.rotation.y = atan2(-_climb_facing.x,-_climb_facing.z)-rotation.y
		_avatar.update_motion(delta,0.0,false,false,true)
		_update_camera()
		return
	var captured := _looking and _lock_game == null and not _inventory_open
	var stick := Vector2.ZERO
	if captured:
		stick = _touch_controls.movement if _touch_controls != null else Input.get_vector("roof_left", "roof_right", "roof_forward", "roof_back")
	if hands and is_instance_valid(ride_train):
		stick = Vector2.ZERO
		_jump_queued = false
	var running: bool = not crawling and (_touch_controls.running if _touch_controls != null else Input.is_action_pressed("roof_run"))
	var speed := (CRAWL_SPEED if crawling else (RUN_SPEED if running else WALK_SPEED))*float([1.0,0.84,0.66,0.48][_injury_level])
	var target := transform.basis * Vector3(stick.x, 0.0, stick.y) * speed
	if hands and is_instance_valid(ride_train):
		# Slide into the highlighted game pose in train-local coordinates.
		if _joint>=0:
			var p := ride_train.to_local(global_position)
			var correction := Vector3(ride_train.JOINTS[_joint]-p.x,0,-p.z)
			target = (correction/maxf(delta,0.001)).limit_length(4.0)
		velocity = target
		_avatar.rotation.y = _grip_yaw-rotation.y
	var planar := Vector2(velocity.x, velocity.z)
	var acceleration := 11.0 if is_on_floor() else 2.0
	# Preserve take-off momentum when the player releases the keys mid-jump.
	if is_on_floor() or not stick.is_zero_approx():
		planar = planar.move_toward(Vector2(target.x, target.z), acceleration * delta)
	velocity.x = planar.x
	velocity.z = planar.y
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
	move_and_slide()
	_sync_ride_contact()
	if is_on_floor():
		if not is_instance_valid(ride_train) and (_departure_speed>=150.0 or fall_speed<=-12.5):
			_die()
			return
		_departure_speed = 0.0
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
	if global_position.y < -12.0:
		_die()
		return
	_update_camera()
	_aim_sight()
	_sight.force_raycast_update()
	_update_grip_input(captured)
	if is_instance_valid(ride_train):
		_update_ride(delta)
		if is_instance_valid(_ragdoll) or _death_time>0:
			return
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
	if captured and (is_instance_valid(ride_train) or is_instance_valid(_aimed_train)):
		if not usable:
			_hint.text = "Руки: 1 / 2" if _touch_controls==null else ""
			if _aimed_train and not ride_train and not _surface_climb and not _can_surface_climb(_aimed_train):
				_hint.text = "Подойдите ближе к вагону"
		if hands:
			_hint.text = "Удержание  %d/2  ·  Повторите нажатие, чтобы отпустить" % (2 if hands==3 else 1)
	_use_queued = false
	if _touch_controls != null:
		_touch_controls.set_action_available(usable)
	else:
		_reticle.visible = captured
		_reticle.color = Color("#a5e5c7") if usable else Color("#fffdf0b8")


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_inventory_hud = InventoryHud.new()
	_inventory_hud.player = self
	var overlay_death := CanvasLayer.new()
	overlay_death.layer = 20
	add_child(overlay_death)
	overlay_death.add_child(_death_screen)
	_death_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_death_screen.color = Color("#120f1bed")
	var death_text := preload("res://roof_ui.gd").label(_death_screen,"ВЫ ПОГИБЛИ",46,Color("#ff856d"))
	death_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_death_screen.hide()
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
	if _lock_game != null or _climbing or is_instance_valid(_surface_climb) or is_instance_valid(_ragdoll) or not is_instance_valid(_inventory_hud):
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
	if _climbing or (is_instance_valid(_surface_climb) and velocity.length()>0.2):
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
		if crawling or is_instance_valid(_surface_climb):
			_tool_view.hide()

func _update_gestures(delta: float) -> void:
	if is_instance_valid(_ragdoll):
		_gesture_view.hide()
		return
	var on_climb := _climbing or is_instance_valid(_surface_climb)
	_gesture_view.visible = not _third_person and (on_climb or crawling or (_reach_motion > 0.0 and selected_item.is_empty()))
	if not _gesture_view.visible:
		return
	if on_climb or crawling:
		_climb_visual_phase += delta*TAU/0.72
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var wave := 0.0 if hands & (1<<i) else sin(_climb_visual_phase+i*PI)
			_gesture_arms[i].show()
			_gesture_arms[i].position = Vector3(side*0.28,-0.18+wave*0.10,-0.65+wave*0.15) if crawling else Vector3(side*0.28,-0.18+wave*0.23,-0.65)
			_gesture_arms[i].rotation.x = -0.75-wave*0.25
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
	if hands or _death_time>0:
		return
	if _inventory_open or _lock_game!=null or _climbing or is_instance_valid(_surface_climb) or is_instance_valid(_ragdoll):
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
	if is_instance_valid(ride_train):
		_departure_speed = ride_train.speed*3.6
	_clear_ride()
	ride_train = train

func _clear_ride() -> void:
	ride_train = null
	_ride_rope = false
	_ride_load = 0.0
	_release_grip()
	_hand_queue = 0
	_clear_preview()
	_fatigue = 0.0
	_ride_panel.hide()
	_stop_ride_wind()
	if _touch_controls!=null:
		_touch_controls.set_hold_available(false)

func train_prompt(train: Node3D) -> String:
	if is_instance_valid(_surface_climb):
		return "Отпустить"
	if ride_train==train and selected_item=="rope":
		return "Верёвка: снять" if _ride_rope else "Верёвка: использовать"
	return ""

func _can_surface_climb(train: Node3D) -> bool:
	if _sight.get_collider()!=train:
		return false
	var normal := _sight.get_collision_normal()
	var offset := _sight.get_collision_point()-global_position
	return absf(normal.y)<0.2 and absf(offset.dot(normal))<0.72

func train_interact(train: Node3D) -> void:
	if ride_train==train and selected_item=="rope":
		_ride_rope = not _ride_rope
		_avatar.play_action("Reach",0.48)
		GameAudio.play_ui(self,"equip")
		return

func _begin_climb(train: Node3D) -> void:
	if not train.stopped or crawling or not is_on_floor() or not _can_surface_climb(train):
		return
	# Generic fictional surface locomotion on the procedural game mesh.
	var normal := _sight.get_collision_normal()
	normal.y = 0.0
	if normal.length()<0.5:
		return
	_surface_climb = train
	_climb_normal = normal.normalized()
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	velocity = Vector3.ZERO
	_has_clear_position = false
	_tool_view.hide()

func _update_surface_climb(delta: float) -> void:
	if _hand_queue:
		_set_hands(hands ^ _hand_queue)
		_hand_queue = 0
	_hint.text = "Руки %d/2   •   Джойстик — движение, прыжок — отпустить" % (2 if hands==3 else 1)

	if _touch_controls!=null:
		_touch_controls.set_action_available(false)
	if hands==0 or _jump_queued or _use_queued or not _surface_climb.stopped:
		_end_surface_climb()
		return
	var stick: Vector2 = _touch_controls.movement if _touch_controls!=null else Input.get_vector("roof_left","roof_right","roof_forward","roof_back")
	var tangent := Vector3.UP.cross(_climb_normal)
	var wall_ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.02,global_position+Vector3.UP*0.02-_climb_normal*0.74)
	wall_ray.exclude = [get_rid()]
	wall_ray.collision_mask = collision_mask
	var space := get_world_3d().direct_space_state
	var wall := space.intersect_ray(wall_ray)
	if wall.is_empty():
		# The procedural mesh may have a raised lower edge.
		wall_ray.from += Vector3.UP*0.85
		wall_ray.to += Vector3.UP*0.85
		wall = space.intersect_ray(wall_ray)
	if not wall.is_empty() and wall["collider"]==_surface_climb:
		velocity = tangent*stick.x*0.8-Vector3.UP*stick.y*(1.85 if hands==3 else 0.90)-_climb_normal*0.10
	else:
		# Generic ledge transition: the joystick continues to control motion.
		var ahead := global_position-_climb_normal*0.55
		var ledge_ray := PhysicsRayQueryParameters3D.create(ahead+Vector3.UP*0.20,ahead-Vector3.UP*0.55)
		ledge_ray.exclude = [get_rid()]
		ledge_ray.collision_mask = collision_mask
		var ledge := space.intersect_ray(ledge_ray)
		if ledge.is_empty() or ledge["collider"]!=_surface_climb or (ledge["normal"] as Vector3).y<0.7:
			_end_surface_climb()
			return
		var forward := maxf(0.0,-stick.y)
		velocity = tangent*stick.x*0.8+(-_climb_normal*1.1+Vector3.UP*0.30)*forward
		var floor_ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.15,global_position-Vector3.UP*0.55)
		floor_ray.exclude = [get_rid()]
		floor_ray.collision_mask = collision_mask
		var floor_hit := space.intersect_ray(floor_ray)
		if not floor_hit.is_empty() and floor_hit["collider"]==_surface_climb:
			_end_surface_climb()
			return
	move_and_slide()
	_avatar.rotation.y = atan2(_climb_normal.x,_climb_normal.z)-rotation.y
	_avatar.update_motion(delta if stick.length_squared()>0.01 else 0.0,0.0,false,false,true)
	_update_camera()

func _end_surface_climb() -> void:
	_surface_climb = null
	_release_grip()
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	_jump_queued = false
	_use_queued = false
	velocity = Vector3.ZERO
	_tool_view.visible = not _third_person and not selected_item.is_empty()

func _set_hands(mask: int) -> void:
	hands = mask
	_avatar.grip_mask = hands
	_avatar.grip_wall = is_instance_valid(_surface_climb)
	if _touch_controls:
		_touch_controls.queue_redraw()

func _release_grip() -> void:
	_joint = -1
	_set_hands(0)

func _clear_preview() -> void:
	if is_instance_valid(_aimed_train):
		_aimed_train.show_pose(-1)
	_aimed_train = null

func _update_grip_input(captured: bool) -> void:
	var requested := _hand_queue
	_hand_queue = 0
	var hit := _sight.get_collider() as Node3D
	if not captured or hit==null or not hit.is_in_group("sapsan"):
		hit = null
	if hit!=_aimed_train:
		_clear_preview()
		_aimed_train = hit
	var index := -1
	if hit!=null:
		index = hit.joint_at(_sight.get_collision_point())
		hit.show_pose(index if not hands else -1)
	if _touch_controls:
		_touch_controls.set_hold_available(captured and (is_instance_valid(ride_train) or hit!=null))
	if requested==0 or not captured:
		return
	if ride_train==null:
		if hit==null:
			return
		_begin_climb(hit)
		if _surface_climb==null:
			_hint.text = "Подойдите ближе к остановившемуся вагону"
			return
		_set_hands(requested)
		_clear_preview()
	else:
		var next := hands ^ requested
		if next==0:
			_release_grip()
		else:
			if hands==0:
				_joint = index if hit==ride_train else -1
				_grip_yaw = 0.0 if _joint>=0 else rotation.y
				if not crawling:
					_set_crawling(true)
				_avatar.rotation.y = _grip_yaw-rotation.y
				_clear_preview()
			_set_hands(next)
	GameAudio.play_ui(self,"equip",-15.0)

# Deliberately discrete arcade rules. Never convert speed twice.
static func wind_load(kmh: float, prone: bool, connector: bool, mask: int) -> float:
	if connector or mask==3:
		return 0.0
	if prone:
		return 0.0 if kmh<200.0 else minf(100.0,66.0+(kmh-200.0)*1.45)
	return 0.0 if kmh<100.0 else minf(100.0,94.0+(kmh-100.0)*0.45)

func _update_ride(delta: float) -> void:
	var moving: bool = not ride_train.stopped
	var kmh: float = ride_train.speed*3.6 if moving else 0.0
	var joint: bool = ride_train.joint_at(global_position)>=0
	var demand := wind_load(kmh,crawling,joint,hands)
	if _ride_rope:
		demand = maxf(0.0,demand-8.0)
	_ride_load = demand
	_ride_panel.visible = moving and not _inventory_open
	_update_ride_wind(demand>0.0,ride_train.speed)
	_speed_label.text = "%d км/ч" % floori(kmh)
	var state := "Переход" if joint else ("Лёжа" if crawling else "Стоя")
	state += " · Руки %d/2" % (2 if hands==3 else mini(hands,1))
	if _ride_rope:
		state += " · Верёвка"
	_load_label.text = "Сопротивление воздуха: %d %%\n%s" % [roundi(demand),state]
	_load_bar.value = demand
	_load_fill.bg_color = Color("#e45c56") if demand>90 else (Color("#e6b96b") if demand>50 else Color("#6de1b0"))
	if demand<=90.0:
		_fatigue = 0
		return
	_fatigue += delta
	_avatar.play_action("Exhausted",0.25)
	if _fatigue<0.7:
		return
	if kmh>=150.0:
		_die()
		return
	var motion := get_platform_velocity()*0.32+Vector3(velocity.x,0,velocity.z)
	_apply_injury(3)
	_start_ragdoll(global_position,motion)

func _die() -> void:
	if _inventory_open:
		toggle_inventory()
	_clear_ride()
	_departure_speed = 0
	_death_time = 2.0
	_death_screen.show()
	velocity = Vector3.ZERO
	_avatar.hide()
	if _touch_controls:
		_touch_controls.reset_controls()
		_touch_controls.set_process_input(false)
	GameAudio.play_ui(self,"error",-9)

func _respawn() -> void:
	_death_time = 0
	_death_screen.hide()
	global_transform = _spawn
	_set_crawling(false)
	_avatar.rotation.y = 0
	_pitch = 0
	_jump_queued = false
	_use_queued = false
	_hand_queue = 0
	_injury_level = 0
	_injury_left = 0
	_stuck_time = 0
	velocity = Vector3.ZERO
	if _touch_controls:
		_touch_controls.set_process_input(true)
	_update_camera()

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
	_ride_wind.volume_db = lerpf(-35.0,-11.0,clampf(speed/44.0,0.0,1.0))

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
