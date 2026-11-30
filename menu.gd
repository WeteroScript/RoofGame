extends Control

func _ready() -> void:
    var background := ColorRect.new()
    background.color = Color("#101b25")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(460, 315)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#1b2c39")
    style.border_color = Color("#446477")
    style.set_border_width_all(2)
    style.set_corner_radius_all(24)
    style.set_content_margin_all(28)
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)

    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 20)
    panel.add_child(column)

    var heading := Label.new()
    heading.text = "ROOF GAME"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 48)
    heading.add_theme_color_override("font_color", Color("#f0e2c3"))
    column.add_child(heading)

    var play := _make_button("ИГРАТЬ")
    play.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://world.tscn"))
    column.add_child(play)

    var quit := _make_button("ВЫХОД")
    quit.pressed.connect(func() -> void: get_tree().quit())
    column.add_child(quit)
    play.grab_focus()


func _make_button(caption: String) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(330, 64)
    button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    button.add_theme_font_size_override("font_size", 26)
    button.add_theme_color_override("font_color", Color("#f9f8f3"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#345565")
    normal.set_corner_radius_all(13)
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#4b7887")
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    return button
