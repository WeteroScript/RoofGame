extends ColorRect

signal finished(won: bool)

const LockTools = preload("res://lock_tools.gd")
const GameAudio = preload("res://game_audio.gd")
const BOARD := Vector2(960,600)
const CENTER := Vector2(480,285)
const CANCEL := Rect2(360,538,240,46)
const FIELD := Rect2(190,140,580,285)
const GREEN := Color("#6de1b0")
const AMBER := Color("#efbb75")
const INK := Color("#101a23")
const POINTS := [Vector2(350,205),Vector2(610,205),Vector2(480,325),Vector2(355,345),Vector2(605,345)]
const RADII := [114.0,87.0,60.0]
var stage := 0
var tool := ""
var mode := ""
var _clock := 0.0
var _progress := 0.0
var _pressure := 0.0
var _heat := 0.0
var _point := CENTER
var _finger := -1
var _pressed := false
var _index := 0
var _segment := 0.0
var _last_sound := 0
var _notice := ""
var _notice_time := 0.0
var _completed := false
var _finish_time := 0.0
const PUZZLES := {
	"memory":["Эхо","Запомните четыре вспышки и повторите их по порядку"],
	"pairs":["Двойники","Открывайте карточки и находите одинаковые пары"],
	"pulse":["Ритм","Касайтесь поля, когда бегунок в зелёной зоне. Нужно 4 попадания"],
	"grid":["Контур","Зажгите все клетки. Нажатие переключает клетку и её соседей по кресту"],
	"order":["Порядок","Нажмите числа от 1 до 9 по возрастанию"]
}
var tiles: Array[int] = []
var revealed: Array[int] = []
var sequence: Array[int] = []
var cooldown := 0.0
var first := -1
var second := -1
var beat := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#0c141bf5")
	mode = LockTools.game_for(tool)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_notice = "Коснитесь игрового поля и ведите инструмент"
	_notice_time = 3.0
	if mode in PUZZLES:
		_setup_puzzle()
	queue_redraw()

func _layout_scale() -> float:
	return maxf(0.01,minf(size.x/BOARD.x,size.y/BOARD.y))

func _origin() -> Vector2:
	return (size-BOARD*_layout_scale())*0.5

func _local_point(p: Vector2) -> Vector2:
	return (get_global_transform_with_canvas().affine_inverse()*p-_origin())/_layout_scale()

func _input(event: InputEvent) -> void:
	if _completed:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_finish(false)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		var p := _local_point(event.position)
		if event.pressed and _finger == -1:
			if CANCEL.has_point(p):
				_finish(false)
			elif FIELD.has_point(p):
				_finger = event.index
				_pressed = true
				_point = p
				_tap(p)
		elif not event.pressed and event.index == _finger:
			_finger = -1
			_pressed = false
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _finger:
		_point = _local_point(event.position).clamp(FIELD.position,FIELD.end)
		get_viewport().set_input_as_handled()
	elif not OS.has_feature("mobile") and _finger == -1:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			var p := _local_point(event.position)
			if event.pressed and CANCEL.has_point(p):
				_finish(false)
			else:
				_pressed = event.pressed and FIELD.has_point(p)
				if _pressed:
					_point = p
					_tap(p)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion and _pressed:
			_point = _local_point(event.position).clamp(FIELD.position,FIELD.end)

func _target() -> Vector2:
	if mode == "points":
		return POINTS[mini(_index,POINTS.size()-1)]
	if mode == "discs":
		var angle := _clock*(0.62+stage*0.14)+_index*1.7
		return CENTER+Vector2(cos(angle),sin(angle))*RADII[mini(_index,RADII.size()-1)]
	return CENTER+Vector2(sin(_clock*0.85)*102,cos(_clock*1.11)*69)

func _band() -> float:
	return 0.52+sin(_clock*(0.68+0.12*stage))*0.16

func _segment_duration() -> float:
	return 1.8 if mode == "discs" else 1.1

func _process(delta: float) -> void:
	_clock += delta
	if _completed:
		_finish_time -= delta
		if _finish_time <= 0.0:
			finished.emit(true)
			set_process(false)
		queue_redraw()
		return
	_notice_time = maxf(0.0,_notice_time-delta)
	if mode in PUZZLES:
		cooldown = maxf(0.0,cooldown-delta)
		if cooldown==0 and second>=0:
			first = -1
			second = -1
		if mode=="pulse":
			beat = fmod(beat+delta*(0.62+0.07*_index),2.0)
		_check_completion()
		queue_redraw()
		return
	var valid := false
	var needed := 5.0
	match mode:
		"pressure":
			_pressure = move_toward(_pressure,clampf((_point.x-FIELD.position.x)/FIELD.size.x,0,1) if _pressed else 0.0,delta*2.8)
			valid = _pressed and absf(_pressure-_band()) < 0.13
		"points","discs":
			var radius := 47.0 if mode == "points" else 45.0
			valid = _pressed and _point.distance_to(_target()) < radius
			var duration := _segment_duration()
			_segment = clampf(_segment+(delta if valid else -delta*0.32),0.0,duration)
			var count := POINTS.size() if mode == "points" else RADII.size()
			if _segment >= duration:
				_index += 1
				_segment = 0.0
				_feedback()
			_progress = (float(_index)+_segment/duration)/float(count)
		"load":
			needed = 6.0
			_pressure = move_toward(_pressure,clampf((FIELD.end.y-_point.y)/FIELD.size.y,0,1) if _pressed else 0.0,delta*2.2)
			valid = _pressed and absf(_pressure-_band()) < 0.15
			_heat = clampf(_heat+(delta*0.65 if _pressed and _pressure>_band()+0.20 else -delta*0.35),0.0,1.0)
			if _heat >= 1.0:
				_heat = 0.0
				_progress = maxf(0.0,_progress-0.22)
				_notice = "Перегрузка! Ослабьте игровое усилие"
				_notice_time = 2.0
				GameAudio.play_ui(self,"error",-15.0)
				if OS.has_feature("mobile"):
					Input.vibrate_handheld(90)
		"scan":
			valid = _pressed and _point.distance_to(_target()) < 62.0
			needed = 6.0
	if mode not in ["points","discs"]:
		_progress = clampf(_progress+(delta/needed if valid else -delta*0.025),0.0,1.0)
		var milestone := floori(_progress*5.0)
		if milestone > _last_sound:
			_last_sound = milestone
			_feedback()
	_check_completion()
	queue_redraw()

func _check_completion() -> void:
	if _progress >= 0.999 and not _completed:
		_completed = true
		_finish_time = 0.55
		_pressed = false
		GameAudio.play_ui(self,"success",-12.0)
		if OS.has_feature("mobile"):
			Input.vibrate_handheld(110)
	queue_redraw()

func _feedback() -> void:
	GameAudio.play_ui(self,"click",-15.0,randf_range(0.82,1.12))
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(25)

func _finish(won: bool) -> void:
	if _completed:
		return
	_completed = true
	set_process(false)
	finished.emit(won)

func _label_at(at: Vector2, caption: String, font_size: int, tint := Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,at,caption,HORIZONTAL_ALIGNMENT_CENTER,BOARD.x,font_size,tint)

func _bar(rect: Rect2, amount: float, tint: Color) -> void:
	draw_rect(rect,Color("#34434d"))
	draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(amount,0,1),rect.size.y)),tint)
	draw_rect(rect,Color("#62717a"),false,1.0)

func _draw() -> void:
	var scale_value := _layout_scale()
	draw_set_transform(_origin(),0.0,Vector2.ONE*scale_value)
	draw_rect(Rect2(Vector2.ZERO,BOARD),Color("#202d36"))
	draw_rect(Rect2(12,12,936,576),Color("#5b6b72"),false,2.0)
	var names := {"pressure":"Навесной замок","points":"Кассетный замок","discs":"Дисковый замок","load":"Защитный модуль ЖК","scan":"Электронный модуль"}
	var help := {"pressure":"Ведите инструмент влево и вправо, удерживая метку в зоне","points":"Удерживайте инструмент на подсвеченных игровых точках","discs":"Ведите инструмент за светящейся меткой по кругу","load":"Двигайте инструмент вверх и вниз, следите за нагрузкой","scan":"Ведите сканер за движущимся световым сигналом"}
	if mode in PUZZLES:
		names[mode] = PUZZLES[mode][0]
		help[mode] = PUZZLES[mode][1]
	if mode.is_empty():
		return
	_label_at(Vector2(0,49),str(names[mode])+"  ·  "+LockTools.label_for(tool),27)
	_label_at(Vector2(0,83),"Этап %d/2  ·  %s" % [stage+1,help[mode]],17,Color("#d1dce0"))
	draw_rect(FIELD,INK)
	if mode in PUZZLES:
		_draw_puzzle()
	else:
		_draw_lock()
		if _pressed:
			_draw_tool(_point)
	_bar(Rect2(190,451,580,16),_progress,GREEN)
	_label_at(Vector2(0,493),"Прогресс: %d %%" % int(_progress*100),20,GREEN)
	if _notice_time>0.0:
		_label_at(Vector2(0,521),_notice,17,AMBER)
	draw_rect(CANCEL,Color("#3a4850"))
	draw_rect(CANCEL,Color("#89979b"),false,1.0)
	_label_at(Vector2(0,568),"Отмена",22)
	if _completed:
		draw_rect(Rect2(190,238,580,84),Color("#132d24ed"))
		_label_at(Vector2(0,289),"Этап завершён",30,GREEN)

func _draw_lock() -> void:
	var wobble := sin(_clock*29.0)*2.5*_progress if _pressed else 0.0
	var c := CENTER+Vector2(wobble,0)
	var body := Rect2(c-Vector2(150,91),Vector2(300,202))
	var face := Color("#a18b57") if mode == "pressure" else Color("#76838c")
	if mode == "pressure":
		draw_arc(c+Vector2(0,-89),77,PI,TAU,48,Color("#c5d0d5"),22,true)
		draw_line(c+Vector2(-77,-89),c+Vector2(-77,-65),Color("#c5d0d5"),22,true)
		draw_line(c+Vector2(77,-89),c+Vector2(77,-65),Color("#c5d0d5"),22,true)
	if mode == "scan":
		face = Color("#344d60")
	if mode == "load":
		face = Color("#667780")
	draw_rect(body.grow(5),Color("#11191d"))
	draw_rect(body,face)
	draw_rect(body.grow(-8),Color("#d2dbe0"),false,2.0)
	if mode == "discs":
		for radius in RADII:
			draw_circle(c,radius,Color("#4b5962"),false,8.0,true)
			draw_arc(c,radius,0,TAU,64,Color("#b7c5c9"),2.0,true)
	elif mode == "points":
		for i in POINTS.size():
			var tint := GREEN if i<_index else (AMBER if i==_index else Color("#52616a"))
			draw_circle(POINTS[i],24,tint)
			draw_circle(POINTS[i],17,INK)
	elif mode == "scan":
		draw_rect(Rect2(c-Vector2(132,70),Vector2(264,140)),Color("#142d38"))
		for i in 5:
			draw_line(c+Vector2(-120,-60+i*30),c+Vector2(120,-60+i*30),Color("#244955"),1.0)
	else:
		for side in [-1,1]:
			draw_circle(c+Vector2(side*115,-65),11,Color("#53616a"))
			draw_circle(c+Vector2(side*115,85),11,Color("#53616a"))
	if mode in ["pressure","load"]:
		var meter := Rect2(260,381,440,20)
		_bar(meter,0.0,GREEN)
		var tolerance := 0.13 if mode == "pressure" else 0.15
		draw_rect(Rect2(meter.position+Vector2((_band()-tolerance)*meter.size.x,0),Vector2(tolerance*2*meter.size.x,meter.size.y)),Color("#398b68"))
		draw_rect(Rect2(meter.position+Vector2(_pressure*meter.size.x-3,-4),Vector2(6,meter.size.y+8)),AMBER)
		if mode == "load":
			_bar(Rect2(260,410,440,9),_heat,Color("#e06452"))
	else:
		var target := _target()
		draw_circle(target,36,Color("#6de1b044"))
		draw_arc(target,36,0,TAU,40,GREEN,3.0,true)
		if mode in ["points","discs"]:
			draw_arc(target,42,-PI/2,-PI/2+TAU*_segment/_segment_duration(),40,AMBER,4.0,true)
	for i in floori(_progress*7.0):
		var start := c+Vector2(-120+i*38,50+sin(i*4.0)*24)
		draw_line(start,start+Vector2(14,-12),Color("#253139"),2.0,true)
		draw_line(start+Vector2(14,-12),start+Vector2(24,5),Color("#253139"),2.0,true)

func _draw_tool(p: Vector2) -> void:
	var tint := Color("#c5d3d9")
	var handle := Color("#d29750") if stage==0 else Color("#516e7c")
	var base := p+Vector2(78,60)
	if mode == "scan":
		draw_rect(Rect2(p-Vector2(32,23),Vector2(64,46)),Color("#192b35"))
		draw_rect(Rect2(p-Vector2(25,16),Vector2(50,32)),Color("#5a9f9e"),false,3.0)
	else:
		draw_line(p,base,tint,11,true)
		draw_line(base,base+Vector2(36,28),handle,24,true)
		draw_circle(p,6,AMBER)

func _setup_puzzle() -> void:
	_notice_time = 0.0
	match mode:
		"memory":
			tiles = [1,2,3,4,5,6]
			for i in 4:
				sequence.append(randi_range(0,5))
			cooldown = 3.2
		"pairs":
			tiles = [1,2,3,4,1,2,3,4]
			tiles.shuffle()
		"grid":
			tiles = [1,1,1,1,1,1,1,1,1]
			var choices := range(9)
			choices.shuffle()
			for i in 4:
				_flip(choices[i])
		"order":
			tiles = [1,2,3,4,5,6,7,8,9]
			tiles.shuffle()

func _flip(cell: int) -> void:
	for i in 9:
		if absi(cell%3-i%3)+absi(cell/3-i/3)<=1:
			tiles[i] ^= 1

func _tile_rect(i: int) -> Rect2:
	var cols := 4 if mode=="pairs" else 3
	var rows := tiles.size()/cols
	var step := Vector2(554.0/cols,266.0/rows)
	return Rect2(Vector2(203,149)+Vector2(i%cols,i/cols)*step,step).grow(-5)

func _wrong(message: String) -> void:
	_notice = message
	_notice_time = 0.75
	GameAudio.play_ui(self,"error",-16)

func _tap(p: Vector2) -> void:
	if mode not in PUZZLES or cooldown>0 or _completed or _progress>=1:
		return
	if mode=="pulse":
		var center: float = [0.35,0.68,0.25,0.58][_index]
		if absf(1.0-absf(beat-1.0)-center)<=0.095:
			_index += 1
			_progress = _index/4.0
			_feedback()
		else:
			_wrong("Мимо — дождитесь следующего прохода")
		cooldown = 0.20
		return
	for i in tiles.size():
		if not _tile_rect(i).has_point(p) or i in revealed:
			continue
		match mode:
			"memory":
				if sequence[_index]!=i:
					_index = 0
					_progress = 0
					cooldown = 3.2
					_wrong("Посмотрите последовательность ещё раз")
					return
				_index += 1
				_progress = _index/4.0
			"pairs":
				if first==i:
					return
				if first<0:
					first = i
				elif tiles[first]==tiles[i]:
					revealed.append_array([first,i])
					first = -1
					_progress = revealed.size()/8.0
				else:
					second = i
					cooldown = 0.65
			"grid":
				_flip(i)
				_progress = tiles.count(1)/9.0
			"order":
				if tiles[i]!=_index+1:
					_wrong("Следующее число — %d" % (_index+1))
					return
				revealed.append(i)
				_index += 1
				_progress = _index/9.0
		_feedback()
		return

func _draw_puzzle() -> void:
	if mode=="pulse":
		var center: float = [0.35,0.68,0.25,0.58][mini(3,_index)]
		draw_rect(Rect2(230,260,500,40),Color("#354b60"))
		draw_rect(Rect2(230+500*(center-0.095),260,95,40),GREEN)
		var x := 230+500*(1.0-absf(beat-1.0))
		draw_rect(Rect2(x-4,237,8,86),Color.WHITE)
		_label_at(Vector2(0,372),"%d / 4" % _index,26,AMBER)
		return
	for i in tiles.size():
		var rect := _tile_rect(i)
		var active := i in revealed
		var text := str(tiles[i])
		if mode=="memory" and cooldown>0:
			var t := 3.2-cooldown
			active = sequence[mini(floori(t/0.8),3)]==i and fmod(t,0.8)<0.56
		if mode=="grid":
			active = tiles[i]==1
			text = "+" if active else "–"
		if mode=="pairs" and not active and i!=first and i!=second:
			text = "?"
		draw_rect(rect,GREEN if active else Color("#375064"))
		draw_string(ThemeDB.fallback_font,rect.position+Vector2(0,rect.size.y/2+10),text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,30,INK if active else Color.WHITE)
	if mode=="memory" and not _completed:
		_label_at(Vector2(0,127),"Смотрите…" if cooldown>0 else "Ваш ход",18,AMBER)
