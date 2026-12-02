extends Control

var player: CharacterBody3D
var _items: Array[Button] = []
var _toggle: Button
var _overlay: ColorRect
var _selection: Label
const LockTools = preload("res://lock_tools.gd")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toggle = Button.new()
	add_child(_toggle)
	_toggle.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_toggle.offset_left = -282
	_toggle.offset_right = -12
	_toggle.offset_top = 12
	_toggle.offset_bottom = 76
	_toggle.add_theme_font_size_override("font_size", 17)
	_toggle.pressed.connect(func(): player.call("toggle_inventory"))
	# Mobile touch input opens the HUD through TouchControls; avoid duplicate mouse events.
	if OS.has_feature("mobile"):
		_toggle.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_overlay = ColorRect.new()
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color("#101c25f5")
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 600
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	var heading := Label.new()
	heading.text = "ИНВЕНТАРЬ · %d ПРЕДМЕТОВ" % LockTools.item_ids().size()
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	column.add_child(heading)
	_selection = Label.new()
	_selection.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_selection)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for item in LockTools.item_ids():
		var button := Button.new()
		button.custom_minimum_size = Vector2(295, 54)
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(_select.bind(item))
		grid.add_child(button)
		_items.append(button)
	var close := Button.new()
	close.text = "Закрыть"
	close.custom_minimum_size.y = 54
	close.pressed.connect(func(): player.call("toggle_inventory"))
	column.add_child(close)
	_overlay.hide()
	refresh()

func is_open() -> bool:
	return is_instance_valid(_overlay) and _overlay.visible

func set_open(value: bool) -> void:
	_overlay.visible = value
	_toggle.visible = not value
	refresh()

func _select(item: String) -> void:
	player.call("select_item", item)
	player.call("toggle_inventory")

func refresh() -> void:
	if not is_instance_valid(_toggle):
		return
	var selected: String = player.get("selected_item")
	_toggle.text = ("ИНВЕНТАРЬ  •  %d/%d\n" % [LockTools.item_ids().size(),LockTools.item_ids().size()]) + ("Выбрать предмет" if selected.is_empty() else LockTools.label_for(selected))
	_selection.text = "Выберите инструмент" if selected.is_empty() else "В руках: " + LockTools.label_for(selected)
	var ids := LockTools.item_ids()
	for i in ids.size():
		var item: String = ids[i]
		var equipped := item == selected
		_items[i].text = ("✓  " if equipped else "") + LockTools.label_for(item)
		_items[i].modulate = Color("#99ebc4") if equipped else Color.WHITE
