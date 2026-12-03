extends Control

# Two-thumb controls: joystick on the left, swipe-to-look on the right.
var player: CharacterBody3D
var action_available := false
var hold_available := false
var running := false
var movement := Vector2.ZERO

var _move_finger := -1
var _look_finger := -1
var _jump_finger := -1
var _action_finger := -1
var _last_look := Vector2.ZERO


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
    if what == NOTIFICATION_RESIZED:
        queue_redraw()


func _scale() -> float:
    return maxf(0.65, minf(size.x / 1280.0, size.y / 720.0))


func _joystick_center() -> Vector2:
    return Vector2(118, size.y / _scale() - 115) * _scale()


func _jump_center() -> Vector2:
    return Vector2(size.x - 100 * _scale(), size.y - 113 * _scale())


func _action_center() -> Vector2:
    return Vector2(size.x - 101 * _scale(), size.y - 244 * _scale())


func set_action_available(available: bool) -> void:
    if action_available != available:
        action_available = available
        queue_redraw()


func _hold_center() -> Vector2:
    return Vector2(size.x - 101 * _scale(), size.y - 379 * _scale())


func set_hold_available(available: bool) -> void:
    if hold_available == available:
        return
    hold_available = available
    queue_redraw()


func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        # Open the inventory button before processing camera or joystick input.
        if event.pressed and event.position.y >= 12.0 and event.position.y < 76.0 and event.position.x > size.x - 282.0 and event.position.x < size.x - 12.0:
            player.call("toggle_inventory")
            get_viewport().set_input_as_handled()
            return
        # The camera button sits directly below the inventory; do not start a look gesture.
        if event.pressed and event.position.y >= 88.0 and event.position.y < 144.0 and event.position.x > size.x - 192.0 and event.position.x < size.x - 12.0:
            player.call("toggle_camera")
            get_viewport().set_input_as_handled()
            return
        # Consume the HUD exit button tap before it can start a camera swipe.
        if event.pressed and player.call("press_roof_exit_at", event.position):
            get_viewport().set_input_as_handled()
            return
        if event.pressed:
            _touch_down(event.index, event.position)
        else:
            _touch_up(event.index)
        get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        if event.index == _move_finger:
            movement = ((event.position - _joystick_center()) / (77.0 * _scale())).limit_length()
            queue_redraw()
        elif event.index == _look_finger:
            player.call("rotate_view", event.position - _last_look)
            _last_look = event.position
        get_viewport().set_input_as_handled()


func _touch_down(index: int, point: Vector2) -> void:
    var s := _scale()
    if hold_available and point.distance_to(_hold_center()) < 64.0 * s:
        player.call("press_hold")
    elif point.distance_to(_crawl_center()) < 49.0*s:
        player.call("toggle_crawl")
    elif point.distance_to(_run_center()) < 43.0 * s:
        running = not running
    elif action_available and _action_finger == -1 and point.distance_to(_action_center()) < 57.0 * s:
        _action_finger = index
        player.call("press_use")
    elif _jump_finger == -1 and point.distance_to(_jump_center()) < 62.0 * s:
        _jump_finger = index
        player.call("press_jump")
    elif _move_finger == -1 and point.x < size.x * 0.43 and point.y > size.y * 0.38:
        _move_finger = index
        movement = ((point - _joystick_center()) / (77.0 * s)).limit_length()
    elif _look_finger == -1:
        _look_finger = index
        _last_look = point
    queue_redraw()


func _touch_up(index: int) -> void:
    if index == _move_finger:
        _move_finger = -1
        movement = Vector2.ZERO
    elif index == _look_finger:
        _look_finger = -1
    elif index == _jump_finger:
        _jump_finger = -1
    elif index == _action_finger:
        _action_finger = -1
    queue_redraw()


func _draw() -> void:
    var s := _scale()
    var white := Color(0.94, 0.97, 0.94, 0.88)
    var base := Color(0.12, 0.20, 0.24, 0.48)
    var center := _joystick_center()
    draw_circle(center, 82.0 * s, base)
    draw_arc(center, 82.0 * s, 0.0, TAU, 48, Color(1, 1, 1, 0.30), 2.0 * s, true)
    var thumb := center + movement * 64.0 * s
    draw_circle(thumb, 31.0 * s, Color(0.90, 0.95, 0.95, 0.48))
    draw_circle(thumb, 21.0 * s, Color(0.13, 0.29, 0.34, 0.40))

    var run := _run_center()
    draw_circle(run, 43 * s, Color("#42775f") if running else base)
    draw_string(ThemeDB.fallback_font, run + Vector2(-40, 6) * s, "БЕГ", HORIZONTAL_ALIGNMENT_CENTER, 80 * s, int(18 * s), white)

    var crawl := _crawl_center()
    var prone: bool = player.get("crawling")
    draw_circle(crawl,49.0*s,Color("#42775f") if prone else base)
    draw_string(ThemeDB.fallback_font,crawl+Vector2(-48,5)*s,"ВСТАТЬ" if prone else "ПОЛЗАТЬ",HORIZONTAL_ALIGNMENT_CENTER,96*s,int(16*s),white)

    var jump := _jump_center()
    draw_circle(jump, 55.0 * s, Color(0.16, 0.27, 0.33, 0.78 if _jump_finger != -1 else 0.54))
    draw_arc(jump, 55.0 * s, 0.0, TAU, 40, Color(1, 1, 1, 0.40), 2.0 * s, true)
    draw_line(jump + Vector2(0, 22) * s, jump + Vector2(0, -21) * s, white, 6 * s, true)
    draw_line(jump + Vector2(0, -21) * s, jump + Vector2(-18, -3) * s, white, 6 * s, true)
    draw_line(jump + Vector2(0, -21) * s, jump + Vector2(18, -3) * s, white, 6 * s, true)

    if hold_available:
        var grip := _hold_center()
        var holding: bool = player.get("_holding")
        draw_circle(grip, 63.0*s, Color("#42775f") if holding else Color(0.42,0.28,0.18,0.83))
        draw_arc(grip,63.0*s,0,TAU,48,Color(1,1,1,0.6),2.0*s,true)
        draw_string(ThemeDB.fallback_font,grip+Vector2(-61,5)*s,"ОТПУСТИТЬ" if holding else "ДЕРЖАТЬСЯ",HORIZONTAL_ALIGNMENT_CENTER,122*s,int(16*s),white)

    # Only show the interaction button when the center ray hits something usable.
    if action_available:
        var action := _action_center()
        draw_circle(action, 51.0 * s, Color(0.27, 0.45, 0.37, 0.83))
        draw_arc(action, 51.0 * s, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 2.0 * s, true)
        # Outline of a raised hand, no text labels.
        var hand := PackedVector2Array([
            action + Vector2(-15, 8) * s,
            action + Vector2(-15, -12) * s,
            action + Vector2(-10, -16) * s,
            action + Vector2(-6, -12) * s,
            action + Vector2(-6, -24) * s,
            action + Vector2(1, -24) * s,
            action + Vector2(2, -11) * s,
            action + Vector2(9, -19) * s,
            action + Vector2(14, -15) * s,
            action + Vector2(12, -3) * s,
            action + Vector2(18, -10) * s,
            action + Vector2(23, -4) * s,
            action + Vector2(15, 19) * s,
            action + Vector2(-4, 24) * s,
            action + Vector2(-15, 8) * s
        ])
        draw_polyline(hand, white, 3.5 * s, true)

    draw_circle(size * 0.5, 3.0 * s, Color("#f5f4ed"))
    if action_available:
        draw_arc(size * 0.5, 12.0 * s, 0, TAU, 32, Color("#a5e5c7"), 2.0 * s, true)


func _crawl_center() -> Vector2:
    return _run_center()+Vector2(112,0)*_scale()

func _run_center() -> Vector2:
    return _joystick_center() + Vector2(0, -145) * _scale()

func reset_controls() -> void:
    movement = Vector2.ZERO
    _move_finger = -1
    _look_finger = -1
    _jump_finger = -1
    _action_finger = -1
    running = false
    queue_redraw()
