extends Control

# Always visible in the top-right; inventory slots work with touch and mouse.
var player: CharacterBody3D
var _slots: Array[Button] = []
const ITEM_IDS := ["screwdriver", "lockpick"]
const LockTools = preload("res://lock_tools.gd")


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    var panel := PanelContainer.new()
    panel.anchor_left = 1.0
    panel.anchor_right = 1.0
    panel.offset_left = -342.0
    panel.offset_right = -12.0
    panel.offset_top = 12.0
    panel.offset_bottom = 116.0
    add_child(panel)

    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.08, 0.15, 0.18, 0.75)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(9)
    panel.add_theme_stylebox_override("panel", style)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 6)
    panel.add_child(column)

    var title := Label.new()
    title.text = "ИНВЕНТАРЬ"
    title.add_theme_font_size_override("font_size", 15)
    title.add_theme_color_override("font_color", Color("#e5e9d8"))
    column.add_child(title)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 7)
    column.add_child(row)

    for i in ITEM_IDS.size():
        var button := Button.new()
        button.custom_minimum_size = Vector2(147, 57)
        button.add_theme_font_size_override("font_size", 15)
        button.pressed.connect(_select_slot.bind(i))
        row.add_child(button)
        _slots.append(button)

    refresh()


func _select_slot(index: int) -> void:
    player.call("select_slot", index)


func refresh() -> void:
    if _slots.size() != ITEM_IDS.size() or player == null:
        return
    for i in ITEM_IDS.size():
        var item: String = player.get("lock_slots")[i]
        var acquired: bool = player.call("has_item", item)
        var equipped: bool = player.get("selected_item") == item
        _slots[i].disabled = not acquired
        _slots[i].text = LockTools.label_for(item).to_upper() if acquired else "—"
        _slots[i].modulate = Color("#99ebc4") if equipped else Color.WHITE
