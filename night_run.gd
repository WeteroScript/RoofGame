extends Node3D

const Track = preload("res://run_track.gd")
const UI = preload("res://roof_ui.gd")
const Progress = preload("res://progress.gd")
const Audio = preload("res://game_audio.gd")
enum State { READY, RUNNING, PAUSED, OVER }
var state := State.READY
var profile := Progress.new()
var runner := preload("res://player_avatar.gd").new()
var camera := Camera3D.new()
var roofs: Array[Track] = []
var lane := 0
var distance := 0.0
var pace := 8.0
var vy := 0.0
var elapsed := 0.0
var score := 0
var chain := 0
var charged := false
var bonus := 0
var course := 0
var protected_gap := -1
var flag := Node3D.new()
var notice: Label
var notice_time := 0.0
var finger := -1
var start := Vector2.ZERO
var card := PanelContainer.new()
var readout: Label
var cue: Label
var pause_button: Button
var title: Label
var detail: Label
var play: Button
var shadow := MeshInstance3D.new()
var trails: Array[MeshInstance3D] = []
var next_jump := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_sky()
	Track.skyline(self)
	for i in 6:
		var roof := Track.new()
		add_child(roof)
		roof.build(Color(Progress.COLORS[profile.trail]))
		roofs.append(roof)
	add_child(flag)
	for side in [-1,1]:
		roofs[0].box(flag,Vector3(side*3.92,1.9,0),Vector3(0.055,3.8,0.055),UI.GOLD,true)
	roofs[0].box(flag,Vector3(0,3.8,0),Vector3(7.9,0.065,0.065),UI.GOLD,true)
	var sign := Label3D.new()
	sign.text = "РЕКОРД ДАЛЬНОСТИ"
	sign.font_size = 60
	sign.pixel_size = 0.008
	sign.modulate = UI.GOLD
	sign.position = Vector3(0,4.35,0)
	flag.add_child(sign)
	add_child(runner)
	add_child(camera)
	camera.current = true
	camera.position = Vector3(0,3.8,5.9)
	camera.look_at(Vector3(0,0.65,-5.5))
	camera.fov = 68
	camera.far = 154
	var disc := CylinderMesh.new()
	disc.height = 0.01
	disc.radial_segments = 16
	disc.rings = 0
	shadow.mesh = disc
	shadow.material_override = Track.material(Color("#19243b"),true)
	add_child(shadow)
	for side in [-1,1]:
		var streak := roofs[0].box(self,Vector3(side*0.18,0.044,0.7),Vector3(0.055,0.025,1.4),Color(Progress.COLORS[profile.trail]),true)
		trails.append(streak)
	_hud()
	_reset()
	_dialog("Ночной забег","Свайп вбок — сменить дорожку, вверх — прыжок.\nНа ПК используй ← → и пробел. Собирай огни!","На старт")

func _sky() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("#101636")
	sky.sky_horizon_color = Color("#b56689")
	sky.ground_horizon_color = Color("#7d507e")
	sky.ground_bottom_color = Color("#221b41")
	sky.sky_curve = 0.32
	var env := Environment.new()
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d0d6ff")
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color("#725081")
	env.fog_sky_affect = 0.05
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,30,0)
	sun.light_color = Color("#ffd7bc")
	add_child(sun)

func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var counter := PanelContainer.new()
	counter.position = Vector2(22,18)
	counter.add_theme_stylebox_override("panel",UI.style(UI.INK))
	layer.add_child(counter)
	readout = UI.label(counter,"",22)
	pause_button = UI.button(layer,"Ⅱ  Пауза",_pause)
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.position += Vector2(-20,16)
	cue = UI.label(layer,"",26,UI.GOLD)
	cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	cue.offset_left = -330
	cue.offset_right = 330
	cue.offset_top = 92
	cue.add_theme_constant_override("outline_size",6)
	notice = UI.label(layer,"",22,UI.ICE)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.offset_left = -290
	notice.offset_right = 290
	notice.offset_top = 134
	notice.add_theme_constant_override("outline_size",5)
	layer.add_child(card)
	card.add_theme_stylebox_override("panel",UI.style(UI.INK,22))
	var stack := VBoxContainer.new()
	card.add_child(stack)
	stack.add_theme_constant_override("separation",16)
	title = UI.label(stack,"",38,UI.ICE)
	detail = UI.label(stack,"",21)
	for item in [title,detail]:
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play = UI.button(stack,"",_start,true)
	UI.button(stack,"В меню",func(): get_tree().change_scene_to_file("res://menu.tscn"))

func _dialog(heading: String, description: String, action: String) -> void:
	finger = -1
	title.text = heading
	detail.text = description
	play.text = action
	card.show()
	pause_button.hide()
	notice.hide()
	cue.hide()
	card.reset_size()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	play.grab_focus()

func _reset() -> void:
	lane = 0
	distance = 0
	pace = 8
	score = 0
	chain = 0
	bonus = 0
	vy = 0
	protected_gap = -1
	next_jump = 0
	elapsed = 0
	notice_time = 0
	flag.visible = profile.farthest>0
	flag.position.z = -profile.farthest
	charged = false
	course = randi() % 1000000
	runner.position = Vector3.ZERO
	camera.position.x = 0
	camera.fov = 68
	for i in roofs.size():
		roofs[i].configure(i,course)
		roofs[i].position.z = -Track.SPAN*i
	_refresh()

func _start() -> void:
	if state == State.OVER:
		_reset()
	state = State.RUNNING
	card.hide()
	play.release_focus()
	pause_button.show()
	pause_button.release_focus()
	cue.show()

func _pause() -> void:
	if state != State.RUNNING:
		return
	state = State.PAUSED
	_dialog("Пауза","Жёлтые огни умножают очки.\nГолубой куб даёт защиту от одной ошибки.","Продолжить")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.RUNNING:
		_pause()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE,KEY_P]:
			if state==State.PAUSED:
				_start()
			else:
				_pause()
		elif state==State.RUNNING:
			match event.keycode:
				KEY_A,KEY_LEFT: _move(-1)
				KEY_D,KEY_RIGHT: _move(1)
				KEY_W,KEY_UP,KEY_SPACE: _jump()
	if state!=State.RUNNING:
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger<0:
			finger = event.index
			start = event.position
		elif not event.pressed and finger==event.index:
			finger = -1
			_swipe(event.position-start,true)
	elif event is InputEventScreenDrag and event.index==finger:
		if _swipe(event.position-start,false):
			finger = -1

func _swipe(delta: Vector2, released: bool) -> bool:
	if delta.length()<36:
		if released:
			_jump()
		return released
	if absf(delta.x)>absf(delta.y):
		_move(signi(roundi(delta.x)))
	elif delta.y<0:
		_jump()
	return true

func _move(direction: int) -> void:
	lane = clampi(lane+direction,-1,1)

func _jump() -> void:
	next_jump = 0.14

func _notify(message: String) -> void:
	notice.text = message
	notice_time = 1.15
	notice.show()

func _physics_process(delta: float) -> void:
	if state!=State.RUNNING:
		return
	elapsed += delta
	pace = minf(15.0,8.0+distance/95.0)
	var previous := distance
	distance += pace*delta
	notice_time = maxf(0,notice_time-delta)
	notice.visible = notice_time>0
	flag.position.z = distance-profile.farthest
	flag.visible = profile.farthest>0 and flag.position.z<2.0
	if previous<profile.farthest and distance>=profile.farthest:
		_notify("Новый рекорд дальности!")
		Audio.play_ui(self,"success",-12)
	runner.position.x = move_toward(runner.position.x,lane*Track.LANE,delta*11)
	if next_jump>0 and runner.position.y<=0:
		vy = 7.2
		next_jump = 0
		Audio.play_ui(self,"jump",-15)
	next_jump = maxf(0,next_jump-delta)
	vy -= 19*delta
	runner.position.y = maxf(0,runner.position.y+vy*delta)
	if runner.position.y==0:
		vy = 0
	runner.update_motion(delta,3.6,true,runner.position.y==0,false,vy)
	camera.position.x = lerpf(camera.position.x,runner.position.x*0.62,delta*8)
	camera.fov = 68.0+(pace-8)*0.9
	camera.rotation.z = lerpf(camera.rotation.z,(runner.position.x-lane*Track.LANE)*0.015,delta*8)
	var n := floori(distance/Track.SPAN)
	for roof in roofs:
		if roof.number<n-1:
			roof.configure(roof.number+roofs.size(),course)
		roof.position.z = distance-roof.number*Track.SPAN
		if roof.number==n or roof.number==n+1:
			roof.animate(elapsed)
	var current := roofs[n%roofs.size()]
	var local := current.position.z
	var edge := Track.SPAN-current.gap-local
	var in_gap := current.gap>0 and edge<0
	shadow.visible = not in_gap
	shadow.position = Vector3(runner.position.x,0.028,0)
	shadow.scale = Vector3(0.82,1,1.24)*(1.0-0.24*runner.position.y)
	for i in 2:
		trails[i].position = runner.position+Vector3((i*2-1)*0.18,0.055,0.75)
		trails[i].scale.x = 0.12 if charged else 0.055
	if in_gap and runner.position.y<0.015 and current.number!=protected_gap:
		protected_gap = current.number
		_fail("Разрыв между крышами")
	elif absf(local-Track.HAZARD)<1.02:
		for unit in current.units:
			if unit.visible and absf(runner.position.x-unit.position.x)<1.17:
				unit.hide()
				_fail("Преграда")
				break
	if state!=State.RUNNING:
		return
	for i in 3:
		var token := current.tokens[i]
		if token.visible and absf(local-Track.PICKUPS[i])<0.65 and absf(token.position.x-runner.position.x)<0.85:
			token.hide()
			chain += 1
			bonus += 10*_multiplier()
			if current.shield and i==1:
				charged = true
				_notify("◆  Щит получен")
			Audio.play_ui(self,"click",-10,1.0+0.09*(chain%6))
		elif token.visible and local>Track.PICKUPS[i]+0.65:
			token.hide()
			chain = 0
	score = floori(distance)+bonus
	cue.text = ""
	if current.gap>0 and edge>0 and edge<pace*0.9:
		cue.text = "ПРЫЖОК ↑" if edge<pace*0.37 else "Впереди разрыв"
	elif local<Track.HAZARD-2 and current.blocked:
		cue.text = ["ЛЕВАЯ ДОРОЖКА","ПО ЦЕНТРУ","ПРАВАЯ ДОРОЖКА"][current.clear_lane+1]
	elif n==0:
		cue.text = "Собирай огни   •   Касание — прыжок"
	_refresh()

func _multiplier() -> int:
	return mini(5,1+floori(chain/4.0))

func _refresh() -> void:
	readout.text = "%05d   •   %d м   ×%d%s" % [score,floori(distance),_multiplier(),"   ◆ ЩИТ" if charged else ""]

func _fail(reason: String) -> void:
	chain = 0
	if charged:
		charged = false
		_notify("Щит сработал")
		if reason == "Разрыв между крышами":
			vy = 6.8
		Audio.play_ui(self,"metal_drop")
		return
	state = State.OVER
	Audio.play_ui(self,"error",-13)
	var record := score>profile.best
	if record or floori(distance)>profile.farthest:
		profile.best = maxi(profile.best,score)
		profile.farthest = maxi(profile.farthest,floori(distance))
		profile.save()
	_dialog("Новый рекорд!" if record else "Забег окончен","%s   •   %d м\n%d очков     /     Рекорд %d" % [reason,floori(distance),score,profile.best],"Ещё раз")
