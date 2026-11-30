extends ColorRect

signal finished(won: bool)

const LockTools = preload("res://lock_tools.gd")
var stage := 0
var tool := ""
var tuning := 0.0
var elapsed := 0.0
var progress := 0
var pattern: Array[int] = []
var status := Label.new()
var gauge: ProgressBar
var keys: HBoxContainer
var showing := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#101c25ed")
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 380
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	var heading := Label.new()
	var entries := LockTools.COVER if stage == 0 else LockTools.LOCK
	var entry: Array = entries.get(tool, entries.values()[0])
	tuning = entry[1]
	heading.text = entry[0] + (" · точность" if stage == 0 else " · память")
	heading.add_theme_font_size_override("font_size", 28)
	column.add_child(heading)
	column.add_child(status)
	if stage == 0:
		status.text = "Остановите шкалу между 40 и 60 %"
		gauge = ProgressBar.new()
		column.add_child(gauge)
		var stop := _button(column, "Стоп")
		stop.pressed.connect(_stop)
		stop.grab_focus()
	else:
		keys = HBoxContainer.new()
		column.add_child(keys)
		for i in 3:
			_button(keys, str(i + 1)).pressed.connect(_choose.bind(i))
			pattern.append(randi_range(0, 2))
		_show_pattern()
	_button(column, "Отмена").pressed.connect(func(): finished.emit(false))

func _button(parent: Control, caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(108, 48)
	parent.add_child(button)
	return button

func _process(delta: float) -> void:
	if stage == 0:
		elapsed += delta
		gauge.value = pingpong(elapsed * tuning, 100.0)
	elif showing:
		elapsed -= delta
		if elapsed <= 0:
			showing = false
			status.text = "Повторите три цифры по порядку"
			for button in keys.get_children():
				button.disabled = false
			keys.get_child(0).grab_focus()

func _stop() -> void:
	if gauge.value >= 40 and gauge.value <= 60:
		finished.emit(true)
	else:
		status.text = "Мимо. Попробуйте ещё раз: цель 40–60 %"

func _show_pattern() -> void:
	progress = 0
	showing = true
	elapsed = tuning
	status.text = "Запомните:   %d   %d   %d" % [pattern[0]+1, pattern[1]+1, pattern[2]+1]
	for button in keys.get_children():
		button.disabled = true

func _choose(index: int) -> void:
	if showing:
		return
	if index != pattern[progress]:
		_show_pattern()
		return
	progress += 1
	if progress == pattern.size():
		finished.emit(true)
	else:
		status.text = "Верно: %d / 3" % progress
