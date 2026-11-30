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

var _camera := Camera3D.new()
var _sight := RayCast3D.new()
var _reticle := ColorRect.new()
var _touch_controls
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
	if OS.has_feature("mobile"):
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
	var captured := _looking
	var stick := Vector2.ZERO
	if captured:
		stick = _touch_controls.movement if _touch_controls != null else Input.get_vector("roof_left", "roof_right", "roof_forward", "roof_back")
	var speed := RUN_SPEED if Input.is_action_pressed("roof_run") else WALK_SPEED
	var target := transform.basis * Vector3(stick.x, 0.0, stick.y) * speed
	var planar := Vector2(velocity.x, velocity.z)
	var acceleration := 11.0 if is_on_floor() else 2.0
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
	var hit := _sight.get_collider()
	var usable := false
	if captured and hit != null and hit.has_method("interact") and hit.has_method("prompt"):
		usable = not str(hit.call("prompt", self)).is_empty()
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
	if OS.has_feature("mobile"):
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
