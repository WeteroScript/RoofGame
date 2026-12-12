extends CanvasLayer

const UI = preload("res://roof_ui.gd")
const Bank = preload("res://surface_materials.gd")
var status: Label
var bar := ProgressBar.new()
var snake: Control
var worker := Thread.new()

func _ready() -> void:
	layer = 100
	var background := ColorRect.new()
	background.color = UI.INK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var layout := VBoxContainer.new()
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layout.offset_left = -296
	layout.offset_right = 296
	layout.offset_top = -285
	layout.add_theme_constant_override("separation",14)
	UI.label(layout,"ROOF  /  GAME",29,UI.ICE)
	status = UI.label(layout,"Загружаем город",21)
	bar.custom_minimum_size = Vector2(592,16)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background",UI.style(Color("#263957"),7))
	bar.add_theme_stylebox_override("fill",UI.style(UI.ICE,7))
	layout.add_child(bar)
	var button := UI.button(layout,"Играть в змейку",_snake,true)
	button.name = "Snake"
	snake = preload("res://loading_snake.gd").new()
	snake.custom_minimum_size = Vector2(592,350)
	layout.add_child(snake)
	snake.hide()
	button.grab_focus()

func _snake() -> void:
	snake.get_parent().get_node("Snake").hide()
	snake.show()
	snake.start()

func _stage(percent: int, title: String) -> void:
	status.text = "%s     •     %d %%" % [title,percent]
	bar.value = percent
	await get_tree().process_frame

func begin() -> void:
	await _stage(1,"Открываем карту")
	const PATH := "res://world.tscn"
	var scene := load(PATH) as PackedScene
	if scene == null:
		get_tree().reload_current_scene()
		return
	var pending := []
	for kind in Bank.PROFILES:
		if kind not in ["asphalt","concrete","membrane","plain","light"] and not Bank._textures.has(kind):
			pending.append(kind)
	for i in pending.size():
		var kind: String = pending[i]
		await _stage(4+floori(38.0*i/pending.size()),"Текстуры   %d / %d" % [i+1,pending.size()])
		if worker.start(Bank.bake.bind(kind)) == OK:
			while worker.is_alive():
				await get_tree().process_frame
			Bank.store_texture(kind,worker.wait_to_finish())
		else:
			Bank.store_texture(kind,Bank.bake(kind))
	var city = scene.instantiate()
	city.staged = true
	city.progress = _stage
	city.process_mode = Node.PROCESS_MODE_DISABLED
	city.hide()
	get_tree().root.add_child(city)
	await city.build_city()
	city.progress = Callable()
	await _stage(100,"Город готов")
	city.show()
	city.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().current_scene = city

func _exit_tree() -> void:
	if worker.is_started():
		worker.wait_to_finish()
