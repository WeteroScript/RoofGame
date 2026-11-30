extends CharacterBody3D

const WALK_SPEED := 1.65
const RUN_SPEED := 3.6
const GRAVITY := 9.81
const JUMP_HEIGHT := 0.43
const EYE_HEIGHT := 1.64
const MOUSE_SENSITIVITY := 0.0021
const REACH := 2.65

var _camera := Camera3D.new()
var _sight := RayCast3D.new()
var _reticle := ColorRect.new()
var _prompt := Label.new()
var _help := Label.new()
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
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _bind(action: StringName, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for code in keys:
		var event := InputEventKey.new()
		event.physical_keycode = code
		InputMap.action_add_event(action, event)


func _unhandled_input(event: InputEvent) -> void:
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
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		_pitch = clampf(_pitch - event.relative.y * MOUSE_SENSITIVITY, -1.48, 1.48)
		_camera.rotation.x = _pitch
	elif event.is_action_pressed("roof_jump"):
		_jump_queued = true
	elif event.is_action_pressed("roof_use"):
		_use_queued = true


func _physics_process(delta: float) -> void:
	var captured := _looking
	var stick := Vector2.ZERO
	if captured:
		stick = Input.get_vector("roof_left", "roof_right", "roof_forward", "roof_back")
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
	move_and_slide()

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


func _update_interaction(captured: bool) -> void:
	_sight.force_raycast_update()
	var hit := _sight.get_collider()
	var hint := ""
	if captured and hit != null and hit.has_method("interact") and hit.has_method("prompt"):
		hint = str(hit.call("prompt", self))
		if not hint.is_empty() and _use_queued:
			hit.call("interact", self)
	_use_queued = false
	_reticle.visible = captured
	_reticle.color = Color("#ffe2a0") if not hint.is_empty() else Color("#fffdf0b8")
	_prompt.visible = not hint.is_empty()
	_prompt.text = "[E]   " + hint
	_help.text = "WASD  Ходьба     Shift  Бег     Пробел  Прыжок     E  Действие     Esc  Курсор" if captured else "Щёлкни левой кнопкой мыши, чтобы продолжить"


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var overlay := Control.new()
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	overlay.add_child(_reticle)
	_reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_reticle.offset_left = -2
	_reticle.offset_top = -2
	_reticle.offset_right = 2
	_reticle.offset_bottom = 2
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE

	overlay.add_child(_prompt)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -225
	_prompt.offset_right = 225
	_prompt.offset_top = 18
	_prompt.offset_bottom = 51
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_prompt, 18)
	_prompt.hide()

	overlay.add_child(_help)
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_help.offset_left = 16
	_help.offset_right = -16
	_help.offset_top = -48
	_help.offset_bottom = -10
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(_help, 14)


func _style_label(label: Label, font_size: int) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#f5f2df"))
	label.add_theme_color_override("font_outline_color", Color("#171d20db"))
	label.add_theme_constant_override("outline_size", 4)
