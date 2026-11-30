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

var _camera := Camera3D.new()
var _sight := RayCast3D.new()
var _reticle := ColorRect.new()
var _touch_controls
var _inventory_hud: Control
var _tool_view := Node3D.new()
var _equip_progress := 1.0
var _items := {"screwdriver": true, "lockpick": true}
var _lock_game: Control
var _climbing := false
var _fps := Label.new()
var _hint := Label.new()
var _fps_interval := 0.0
var selected_item := ""
var _pitch := 0.0
var _gear_readout := Label.new()
var _zoom_button := Button.new()
var _spawn: Transform3D
var _stride := 0.0
var _bob := 0.0
var _jump_queued := false
var _use_queued := false
var _looking := true


func _ready() -> void:
	add_to_group("player")
	_spawn = global_transform
	if not OS.has_feature("mobile"):
		_bind("roof_left", [KEY_A, KEY_LEFT])
		_bind("roof_right", [KEY_D, KEY_RIGHT])
		_bind("roof_forward", [KEY_W, KEY_UP])
		_bind("roof_back", [KEY_S, KEY_DOWN])
		_bind("roof_run", [KEY_SHIFT])
		_bind("roof_jump", [KEY_SPACE])
		_bind("roof_use", [KEY_E])

	var capsule := CapsuleShape3D.new()
	capsule.height = 1.78
	capsule.radius = 0.31
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)

	floor_snap_length = 0.26
	floor_constant_speed = true
	floor_max_angle = deg_to_rad(48.0)
	_camera.position.y = EYE_HEIGHT
	_camera.current = true
	_camera.fov = 76.0
	_camera.near = 0.06
	add_child(_camera)
	_sight.target_position = Vector3.FORWARD * REACH
	_sight.add_exception(self)
	_camera.add_child(_sight)
	_camera.add_child(_tool_view)
	_tool_view.position = Vector3(0.42, -0.45, -0.76)
	_tool_view.rotation_degrees = Vector3(-12, -16, -18)
	_tool_view.visible = false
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
	rotate_y(-screen_delta.x * sensitivity)
	_pitch = clampf(_pitch - screen_delta.y * sensitivity, -1.48, 1.48)
	_camera.rotation.x = _pitch


func press_jump() -> void:
	_jump_queued = true


func press_use() -> void:
	_use_queued = true


func _unhandled_input(event: InputEvent) -> void:
	if _lock_game != null or _climbing or OS.has_feature("mobile"):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			select_slot(0)
			return
		if event.keycode == KEY_2:
			select_slot(1)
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


func _physics_process(delta: float) -> void:
	if _climbing:
		return
	var captured := _looking and _lock_game == null
	var stick := Vector2.ZERO
	if captured:
		stick = _touch_controls.movement if _touch_controls != null else Input.get_vector("roof_left", "roof_right", "roof_forward", "roof_back")
	var running: bool = _touch_controls.running if _touch_controls != null else Input.is_action_pressed("roof_run")
	var speed := RUN_SPEED if running else WALK_SPEED
	var target := transform.basis * Vector3(stick.x, 0.0, stick.y) * speed
	var planar := Vector2(velocity.x, velocity.z)
	var acceleration := (15.0 if has_item("shoes") else 11.0) if is_on_floor() else 2.0
	# Preserve take-off momentum when the player releases the keys mid-jump.
	if is_on_floor() or not stick.is_zero_approx():
		planar = planar.move_toward(Vector2(target.x, target.z), acceleration * delta)
	velocity.x = planar.x
	velocity.z = planar.y
	if _jump_queued and is_on_floor():
		velocity.y = sqrt(2.0 * GRAVITY * JUMP_HEIGHT)
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	_jump_queued = false
	var grounded := is_on_floor()
	var horizontal_motion := Vector3(velocity.x, 0, velocity.z) * delta
	move_and_slide()
	if grounded and is_on_wall() and horizontal_motion.length_squared() > 0.0001:
		_try_step_up(horizontal_motion)

	var walking := is_on_floor() and not stick.is_zero_approx()
	var pace := Vector2(velocity.x, velocity.z).length()
	if walking:
		_stride = fmod(_stride + delta * pace * 7.0, TAU)
	_bob = lerpf(_bob, 0.012 if walking else 0.0, minf(1.0, delta * 10.0))
	_camera.position.y = EYE_HEIGHT + sin(_stride) * _bob
	if global_position.y < -12.0:
		global_transform = _spawn
		velocity = Vector3.ZERO
		_pitch = 0.0
		_camera.rotation.x = 0.0
	_update_interaction(captured)


func _try_step_up(horizontal_motion: Vector3) -> void:
	# Only climb surfaces a little above the feet; walls and chest-high objects stay solid.
	var ahead := global_position + horizontal_motion.normalized() * 0.36
	var query := PhysicsRayQueryParameters3D.create(
		ahead + Vector3.UP * (STEP_HEIGHT + 0.15),
		ahead - Vector3.UP * 0.10
	)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var surface: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var rise := surface.y - global_position.y
	if rise < 0.07 or rise > STEP_HEIGHT or normal.dot(Vector3.UP) < cos(floor_max_angle):
		return
	var vertical := Vector3.UP * (rise + 0.03)
	if test_move(global_transform, vertical):
		return
	if test_move(global_transform.translated(vertical), horizontal_motion):
		return
	global_position += vertical


func _update_interaction(captured: bool) -> void:
	_sight.force_raycast_update()
	var readings: PackedStringArray = []
	if has_item("compass"):
		readings.append("Курс %03d°" % posmod(roundi(-rotation_degrees.y),360))
	if has_item("altimeter"):
		readings.append("Высота %.1f м" % maxf(global_position.y,0))
	if has_item("map"):
		var district := "Советский квартал"
		if global_position.z < -98:
			district = "Ж/д станция"
		elif global_position.z < -58:
			district = "Новые ЖК"
		elif global_position.x > 72:
			district = "Небоскрёбы"
		elif global_position.x > 54:
			district = "Магазин инструментов"
		readings.append(district)
	if has_item("rangefinder"):
		var origin := _camera.global_position
		var query := PhysicsRayQueryParameters3D.create(origin, origin - _camera.global_basis.z * 100.0)
		query.exclude = [get_rid()]
		var measured := get_world_3d().direct_space_state.intersect_ray(query)
		if not measured.is_empty():
			readings.append("До цели %.1f м" % origin.distance_to(measured["position"]))
	_gear_readout.text = "\n".join(readings)
	var hit := _sight.get_collider() as Node
	_hint.text = ""
	var usable := false
	if captured and hit != null and hit.has_method("interact") and hit.has_method("prompt"):
		_hint.text = str(hit.call("prompt", self))
		usable = not _hint.text.is_empty()
		if usable and _use_queued:
			hit.call("interact", self)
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
	layer.add_child(_fps)
	_fps.position = Vector2(15, 12)
	_fps.add_theme_constant_override("outline_size", 4)
	layer.add_child(_gear_readout)
	_gear_readout.position = Vector2(15, 42)
	_gear_readout.add_theme_constant_override("outline_size", 4)
	layer.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_hint.offset_left = -235
	_hint.offset_right = 235
	_hint.offset_top = 18
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_constant_override("outline_size", 4)
	layer.add_child(_inventory_hud)
	_inventory_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if OS.has_feature("mobile"):
		_touch_controls = TouchControls.new()
		_touch_controls.player = self
		layer.add_child(_touch_controls)
		_touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_build_zoom_button(layer)
		return
	_build_zoom_button(layer)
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
	if item_id in ["screwdriver", "lockpick"]:
		_items[item_id] = true
		var slot := 0 if item_id == "screwdriver" else 1
		if selected_item != item_id:
			select_slot(slot)
		return
	if has_item(item_id):
		return
	_items[item_id] = true
	if item_id == "light":
		var lamp := SpotLight3D.new()
		lamp.spot_range = 18
		lamp.spot_angle = 33
		lamp.light_energy = 1.4
		_camera.add_child(lamp)
	elif item_id == "binoculars":
		_zoom_button.show()


func _build_zoom_button(layer: CanvasLayer) -> void:
	layer.add_child(_zoom_button)
	_zoom_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_zoom_button.offset_left = 204
	_zoom_button.offset_right = 334
	_zoom_button.offset_top = 18
	_zoom_button.offset_bottom = 61
	_zoom_button.text = "БИНОКЛЬ"
	_zoom_button.focus_mode = Control.FOCUS_NONE
	_zoom_button.toggle_mode = true
	_zoom_button.toggled.connect(func(enabled: bool): _camera.fov = 34.0 if enabled else 76.0)
	_zoom_button.hide()


func select_slot(index: int) -> void:
	var item_id := "screwdriver" if index == 0 else ("lockpick" if index == 1 else "")
	if item_id.is_empty() or not has_item(item_id):
		return
	selected_item = "" if selected_item == item_id else item_id
	_rebuild_hand_item()
	if is_instance_valid(_inventory_hud):
		_inventory_hud.call("refresh")


func _hand_box(size: Vector3, at: Vector3, tint: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.43
	mat.metallic = 0.5
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = mat
	piece.position = at
	_tool_view.add_child(piece)


func _rebuild_hand_item() -> void:
	for piece in _tool_view.get_children():
		piece.queue_free()
	_tool_view.visible = not selected_item.is_empty()
	_equip_progress = 0.0
	if selected_item.is_empty():
		return
	# First-person hand remains attached to the camera during movement.
	_hand_box(Vector3(0.17, 0.22, 0.16), Vector3(0, -0.35, 0.07), Color("#b48b69"))
	if selected_item == "screwdriver":
		_hand_box(Vector3(0.13, 0.29, 0.13), Vector3(0, -0.16, 0), Color("#d28a3e"))
		_hand_box(Vector3(0.035, 0.42, 0.035), Vector3(0, 0.19, 0), Color("#c8d4d7"))
		_hand_box(Vector3(0.053, 0.045, 0.053), Vector3(0, 0.41, 0), Color("#f0eee3"))
	else:
		_hand_box(Vector3(0.11, 0.24, 0.10), Vector3(0, -0.18, 0), Color("#536875"))
		_hand_box(Vector3(0.024, 0.48, 0.024), Vector3(0, 0.17, 0), Color("#c4d2d3"))
		_hand_box(Vector3(0.024, 0.025, 0.15), Vector3(0, 0.42, -0.065), Color("#c4d2d3"))


func _process(delta: float) -> void:
	_fps_interval -= delta
	if _fps_interval <= 0:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
		_fps_interval = 0.5
	if _tool_view.visible:
		_equip_progress = minf(1.0, _equip_progress + delta * 4.0)
		_tool_view.position.y = -0.45 - (1.0 - _equip_progress) * 0.46

func play_lock(stage: int, complete: Callable) -> void:
	if _lock_game != null:
		return
	var game := preload("res://lock_game.gd").new()
	game.stage = stage
	_lock_game = game
	_inventory_hud.hide()
	_zoom_button.hide()
	if _touch_controls != null:
		_touch_controls.reset_controls()
		_touch_controls.set_process_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_inventory_hud.get_parent().add_child(game)
	game.finished.connect(func(won: bool):
		game.queue_free()
		_lock_game = null
		_inventory_hud.show()
		_zoom_button.visible = has_item("binoculars")
		if _touch_controls != null:
			_touch_controls.set_process_input(true)
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if won:
			complete.call()
	, CONNECT_ONE_SHOT)

func climb(points: Array[Vector3]) -> void:
	if _climbing:
		return
	_climbing = true
	velocity = Vector3.ZERO
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var previous := global_position
	for point in points:
		tween.tween_property(self, "global_position", point, previous.distance_to(point) / (2.1 if has_item("gloves") else 1.6))
		previous = point
	tween.tween_callback(func():
		_jump_queued = false
		_use_queued = false
		_climbing = false)
