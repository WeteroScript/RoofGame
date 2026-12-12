extends CanvasLayer

const UI = preload("res://roof_ui.gd")
const Progress = preload("res://progress.gd")
const Audio = preload("res://game_audio.gd")
var profile := Progress.new()
var houses: Array[Node3D] = []
var signals: Array[Node3D] = []
var player: CharacterBody3D
var banner := PanelContainer.new()
var panel := PanelContainer.new()
var pause_button: Button
var route: Label
var objectives: Array[Button] = []
var target := -1
var flash := 0.0
var refresh := 0.0
var phase := 0.0

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in houses.size():
		var marker := Node3D.new()
		houses[i].add_child(marker)
		marker.position = Vector3(0,houses[i].floors*3.0,0)
		signals.append(marker)
		marker.visible = not profile.unlocked(i+1)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color(Progress.COLORS[i+1])
		for j in 3:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.53-j*0.10
			ring.outer_radius = ring.inner_radius+0.07
			ring.rings = 20
			ring.ring_segments = 6
			var light := MeshInstance3D.new()
			light.mesh = ring
			light.material_override = paint
			light.position.y = 0.12+j*0.57
			light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			marker.add_child(light)
		var caption := Label3D.new()
		caption.text = "◆  %02d" % (i+1)
		caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		caption.modulate = paint.albedo_color
		caption.position.y = 2.2
		caption.font_size = 70
		caption.pixel_size = 0.007
		caption.visibility_range_end = 48
		marker.add_child(caption)
	_next_target()
	add_child(banner)
	banner.add_theme_stylebox_override("panel",UI.style(Color("#10182ee8")))
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	route = UI.label(banner,"",19)
	route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.offset_left = -241
	banner.offset_right = 241
	banner.offset_top = 15
	pause_button = UI.button(self,"Ⅱ   Цели",_pause)
	pause_button.position = Vector2(102,14)
	add_child(panel)
	panel.add_theme_stylebox_override("panel",UI.style(UI.INK,20))
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	stack.add_theme_constant_override("separation",10)
	UI.label(stack,"Огни города",32,UI.ICE)
	UI.label(stack,"Поднимись на крышу и пройди сквозь маяк.\nСобери все три огня города.",18)
	for i in houses.size():
		objectives.append(UI.button(stack,"",_choose.bind(i)))
	UI.button(stack,"Продолжить",_resume,true)
	UI.button(stack,"В главное меню",_exit_city)
	panel.hide()

func _next_target() -> void:
	target = -1
	for i in houses.size():
		if not profile.unlocked(i+1):
			target = i
			break

func _choose(i: int) -> void:
	target = i
	flash = 0
	_resume()

func _pause() -> void:
	if player._death_time>0 or player._inventory_open or is_instance_valid(player._lock_game) or panel.visible:
		return
	if is_instance_valid(player._touch_controls):
		player._touch_controls.reset_controls()
	for i in houses.size():
		objectives[i].disabled = profile.unlocked(i+1)
		objectives[i].text = "%d этажей   •   %s    %s" % [houses[i].floors,["Янтарь","Малина","Сирень"][i],"✓" if objectives[i].disabled else "→"]
	panel.show()
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	banner.hide()
	pause_button.hide()

func _resume() -> void:
	get_tree().paused = false
	panel.hide()
	refresh = 0
	player._looking = true
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _exit_city() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://menu.tscn")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_P]:
		if player._death_time>0 or player._inventory_open or is_instance_valid(player._lock_game):
			return
		if panel.visible:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.pressed and pause_button.visible and pause_button.get_global_rect().has_point(event.position):
		_pause()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if panel.visible:
		return
	phase += delta
	flash = maxf(0,flash-delta)
	refresh -= delta
	if refresh>0:
		return
	refresh = 0.10
	pause_button.visible = player._death_time<=0 and not player._inventory_open and not is_instance_valid(player._lock_game)
	banner.visible = pause_button.visible and not is_instance_valid(player.ride_train)
	for i in houses.size():
		var marker := signals[i]
		if not marker.visible:
			continue
		var distance := player.global_position.distance_to(marker.global_position)
		if distance<32:
			marker.get_child(2).position.y = 1.26+sin(phase*3)*0.13
		if distance<1.6 and player.is_on_floor() and not is_instance_valid(player._ragdoll):
			marker.hide()
			profile.beacons |= 1<<i
			profile.save()
			Audio.play_ui(self,"success",-8)
			route.text = "◆  Маяк зажжён — "+["Янтарь","Малина","Сирень"][i]
			route.add_theme_color_override("font_color",Color(Progress.COLORS[i+1]))
			flash = 4
			_next_target()
	if flash>0:
		return
	if target<0:
		banner.hide()
		return
	var house := houses[target]
	var local := house.to_local(player.global_position)
	var destination := house.to_global(Vector3(0,0,8.7))
	var inside: bool = absf(local.x)<house.width*0.5 and absf(local.z)<8.05
	var hint := "Подъезд"
	if inside:
		destination = signals[target].global_position
		hint = "Маяк" if local.y>house.floors*3.0-0.5 else "На крышу ↑"
	var relative := player.to_local(destination)
	var meters := roundi(relative.length())
	var angle := atan2(relative.x,-relative.z)
	var arrow: String = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(angle*4/PI),8)]
	if hint=="На крышу ↑":
		arrow = ""
		meters = ceili(destination.y-player.global_position.y)
	route.add_theme_color_override("font_color",Color(Progress.COLORS[target+1]))
	route.text = "◆ %d/3    •    %d эт.    •    %s   %s %d м" % [profile.count(),house.floors,hint,arrow,meters]
