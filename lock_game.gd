extends ColorRect

signal finished(won: bool)

const LockTools = preload("res://lock_tools.gd")
const GameAudio = preload("res://game_audio.gd")
var stage := 0
var tool := ""
var mode := ""
var elapsed := 0.0
var progress := 0
var round_index := 0
var pattern: Array[int] = []
var status := Label.new()
var gauge: ProgressBar
var keys: GridContainer
var showing := false
var completed := false
var target := 0
var values: Array[int] = []
var chosen: Array[int] = []
var attempts := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#101c25f5")
	mode = LockTools.game_for(tool)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 480
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	var heading := Label.new()
	var names := {"timing":"Ритм", "memory":"Последовательность", "grid":"Мозаика", "order":"Сортировка", "sum":"Числовой код"}
	heading.text = LockTools.label_for(tool) + " · " + names[mode]
	heading.add_theme_font_size_override("font_size", 26)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 56
	column.add_child(status)
	if mode == "timing":
		gauge = ProgressBar.new()
		gauge.custom_minimum_size.y = 32
		column.add_child(gauge)
		_button(column, "Стоп").pressed.connect(_stop)
	else:
		keys = GridContainer.new()
		keys.columns = 3 if mode in ["grid","order"] else 4
		keys.add_theme_constant_override("h_separation", 10)
		keys.add_theme_constant_override("v_separation", 10)
		column.add_child(keys)
		var count := 9 if mode == "grid" else (6 if mode == "order" else 4)
		for i in count:
			_button(keys, str(i+1)).pressed.connect(_choose.bind(i))
	_button(column, "Отмена").pressed.connect(func(): _finish(false))
	_new_round()

func _button(parent: Control, caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(108, 58)
	button.add_theme_font_size_override("font_size", 22)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	return button

func _new_round() -> void:
	progress = 0
	chosen.clear()
	pattern.clear()
	values.clear()
	showing = false
	elapsed = 0.0
	if mode == "timing":
		target = randi_range(32,68)
		status.text = "Остановите шкалу: %d–%d %% · %d / 3" % [target-7,target+7,round_index]
	elif mode == "memory":
		for i in 5:
			pattern.append(randi_range(0,3))
		var sequence := PackedStringArray()
		for value in pattern:
			sequence.append(str(value+1))
		status.text = "Запомните: " + "   ".join(sequence)
		_preview(3.0)
	elif mode == "grid":
		var cells := [0,1,2,3,4,5,6,7,8]
		cells.shuffle()
		for i in 4:
			pattern.append(cells[i])
		status.text = "Запомните четыре выделенные клетки"
		_preview(2.8)
		for index in pattern:
			keys.get_child(index).modulate = Color("#62e2ac")
	elif mode == "order":
		var pool := range(1,21)
		pool.shuffle()
		for i in 6:
			values.append(pool[i])
		pattern.assign(values.duplicate())
		pattern.sort()
		for i in 6:
			keys.get_child(i).text = str(values[i])
		status.text = "Нажмите числа от меньшего к большему"
	elif mode == "sum":
		var left := randi_range(3,12)
		var right := randi_range(4,15)
		target = left+right
		values.assign([target,target-2,target+3,target+1])
		values.shuffle()
		for i in 4:
			keys.get_child(i).text = str(values[i])
		status.text = "%d + %d = ? · %d / 3" % [left,right,round_index]
	if keys != null and not showing:
		_reset_keys()

func _preview(seconds: float) -> void:
	showing = true
	elapsed = seconds
	_reset_keys()
	for button in keys.get_children():
		button.disabled = true

func _reset_keys() -> void:
	for button in keys.get_children():
		button.disabled = false
		button.modulate = Color.WHITE

func _process(delta: float) -> void:
	if completed:
		return
	if mode == "timing":
		elapsed += delta
		gauge.value = pingpong(elapsed * (76.0 + round_index*8.0),100.0)
	elif showing:
		elapsed -= delta
		if elapsed <= 0.0:
			showing = false
			_reset_keys()
			status.text = "Повторите 5 цифр по порядку" if mode == "memory" else "Выберите четыре запомненные клетки"

func _stop() -> void:
	if completed:
		return
	if absf(gauge.value-target) <= 7.0:
		_next_round(3)
	else:
		_fail()

func _choose(index: int) -> void:
	if completed or showing:
		return
	if mode == "sum":
		if values[index] == target:
			_next_round(3)
		else:
			_fail()
		return
	if mode == "grid":
		if chosen.has(index):
			return
		if not pattern.has(index):
			_fail()
			return
		chosen.append(index)
		keys.get_child(index).modulate = Color("#62e2ac")
		keys.get_child(index).disabled = true
	elif mode == "order":
		if values[index] != pattern[progress]:
			_fail()
			return
		keys.get_child(index).disabled = true
	elif index != pattern[progress]:
		_fail()
		return
	progress += 1
	GameAudio.play_ui(self, "click")
	if progress == pattern.size():
		_next_round(2)
	else:
		status.text = "Верно: %d / %d · раунд %d / 2" % [progress,pattern.size(),round_index+1]

func _next_round(total: int) -> void:
	GameAudio.play_ui(self, "success")
	round_index += 1
	if round_index >= total:
		_finish(true)
	else:
		_new_round()

func _fail() -> void:
	GameAudio.play_ui(self, "error")
	attempts += 1
	round_index = 0
	_new_round()
	status.text = "Ошибка · попытка %d\n%s" % [attempts+1,status.text]

func _finish(won: bool) -> void:
	if completed:
		return
	completed = true
	finished.emit(won)
