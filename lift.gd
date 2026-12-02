extends Node3D
## Passenger lift. Origin is the shaft centre; doors face +Z.

const LiftButton = preload("res://lift_button.gd")
const GameAudio = preload("res://game_audio.gd")
const Materials = preload("res://surface_materials.gd")
var decor_style := "panel"
const DOOR_WIDTH := 1.46
const TRAVEL_SPEED := 1.65
const ACCELERATION := 1.15
const DOOR_TIME := 1.05
const DOOR_HOLD := 4.0

enum Phase { CLOSED, OPENING, OPEN, CLOSING, TRAVELLING }

var floors: int = 9
var floor_height := 3.0
var travel_speed := TRAVEL_SPEED
var acceleration := ACCELERATION
# Two-stop express services can show the actual destination floor number.
var express_top_floor := 0
var current_floor := 0
var phase := Phase.CLOSED
var door_open := 0.0
var _destination := -1
var _requests: Array[int] = []
var _dwell := 0.0
var _speed := 0.0
var _car_y := 0.0
var _car: AnimatableBody3D
var _motor: AudioStreamPlayer3D
var _audio_phase := Phase.CLOSED
var _landing_doors: Array[Node3D] = []
var _landing_barriers: Array[CollisionShape3D] = []
var _landing_displays: Array[Label3D] = []
var _car_door: Node3D
var _car_barrier: CollisionShape3D
var _indicator: Label3D
var _display_cache := ""
var _materials: Dictionary = {}


func _ready() -> void:
    var shaft := StaticBody3D.new()
    shaft.name = "Shaft"
    add_child(shaft)
    var shaft_height := floor_height * (floors - 1) + 2.72
    for side in [-1.0, 1.0]:
        # End the side walls at the back of the landing portal, not on its visible face.
        _solid(shaft, Vector3(side * 1.25, shaft_height / 2, -0.05), Vector3(0.1, shaft_height, 2.5), "4e5654")
    _solid(shaft, Vector3(0, shaft_height / 2, -1.25), Vector3(2.4, shaft_height, 0.1), "4e5654")
    _solid(shaft, Vector3(0, shaft_height + 0.05, 0), Vector3(2.6, 0.10, 2.6), "4e5654")
    for i in floors:
        _build_landing(shaft, i)
    _build_car()
    # All shaft doors and the cabin door are closed and solid at startup.
    _show_doors(0, 0.0)
    _set_barriers(0, true)
    _update_indicators()


func _build_landing(shaft: StaticBody3D, index: int) -> void:
    var y := index * floor_height
    var opening_half := DOOR_WIDTH * 0.5
    var jamb_width := 1.30 - opening_half
    for side in [-1.0, 1.0]:
        _solid(shaft, Vector3(side * (opening_half + jamb_width / 2), y + 1.08, 1.25),
            Vector3(jamb_width, 2.16, 0.10), "667870")
    var lintel_height := 0.54 if index == floors - 1 else floor_height - 2.16
    _solid(shaft, Vector3(0, y + 2.16 + lintel_height / 2, 1.25),
        Vector3(2.6, lintel_height, 0.10), "667870")
    _solid(shaft, Vector3(0, y - 0.045, 1.18), Vector3(DOOR_WIDTH, 0.09, 0.24), "717a79")

    var door := _door_leaves(shaft, y, 1.204, "455e55")
    _landing_doors.append(door)
    _landing_barriers.append(_collider(shaft, Vector3(0, y + 1.08, 1.22), Vector3(DOOR_WIDTH, 2.16, 0.07)))

    # The number above each landing always follows the travelling cabin.
    _mesh(shaft, Vector3(0, y + 2.46, 1.339), Vector3(0.75, 0.30, 0.055), "20332e")
    _landing_displays.append(_label(shaft, "01", Vector3(0, y + 2.40, 1.376), 0.0030))
    _label(shaft, str(_floor_number(index)), Vector3(-1.04, y + 1.80, 1.328), 0.0026)

    # Single-call landing station, typical of a residential passenger lift.
    _mesh(shaft, Vector3(1.02, y + 1.15, 1.34), Vector3(0.17, 0.31, 0.035), "888b82")
    _button(shaft, Vector3(1.02, y + 1.15, 1.38), Vector3(0.13,0.12,0.045), index, "call", "•")


func _build_car() -> void:
    _car = AnimatableBody3D.new()
    _car.name = "Cabin"
    add_child(_car)
    _motor = AudioStreamPlayer3D.new()
    _motor.stream = GameAudio.stream("lift_motor")
    _motor.volume_db = -15.0
    _motor.max_distance = 12.0
    _motor.unit_size = 3.0
    _car.add_child(_motor)
    _solid(_car, Vector3(0, -0.08, -0.02), Vector3(2.33, 0.16, 2.16), "514c43")
    _solid(_car, Vector3(0, 2.26, -0.02), Vector3(2.33, 0.12, 2.16), "b2b5a7")
    _solid(_car, Vector3(0, 1.1, -1.06), Vector3(2.33, 2.2, 0.09), "a2957e")
    for side in [-1.0, 1.0]:
        _solid(_car, Vector3(side * 1.13, 1.1, 0), Vector3(0.07, 2.2, 2.15), "a99d84")
        _solid(_car, Vector3(side * 0.955, 1.1, 1.026), Vector3(0.45, 2.2, 0.07), "75796d")
        _mesh(_car, Vector3(side * 1.065, 0.91, -0.04), Vector3(0.05, 0.055, 1.58), "5c635c")
    _mesh(_car, Vector3(0, 2.185, -0.05), Vector3(0.38, 0.03, 0.88), "fff1ca")

    var light := OmniLight3D.new()
    light.position = Vector3(0, 1.99, -0.17)
    light.light_color = Color("fff0cc")
    light.light_energy = 0.8
    light.omni_range = 3.0
    _car.add_child(light)

    _mesh(_car, Vector3(0, 2.15, 0.959), Vector3(1.52, 0.10, 0.12), "75796d")
    _car_door = _door_leaves(_car, 0, 1.034, "79857a")
    _car_barrier = _collider(_car, Vector3(0, 1.08, 1.035), Vector3(DOOR_WIDTH, 2.16, 0.07))

    # Cabin console: numbered buttons, a position indicator and door controls.
    var panel := Node3D.new()
    panel.position = Vector3(1.045, 0, 0.42)
    panel.rotation.y = -PI/2
    _car.add_child(panel)
    var columns := maxi(4,ceili(floors/5.0))
    var panel_width := maxf(0.51,columns*0.118+0.04)
    var row_pitch := 0.135 if floors>16 else 0.145
    var first_row := 1.12 if floors>16 else 1.14
    _mesh(panel, Vector3(0,1.35,0), Vector3(panel_width,1.25,0.04), "96998f")
    _mesh(panel, Vector3(0,1.83,0.026), Vector3(0.41,0.16,0.025), "202c28")
    _indicator = _label(panel, "01", Vector3(0,1.83,0.046), 0.0017)
    for i in floors:
        var col := i % columns
        var row := floori(i / float(columns))
        _button(panel, Vector3((col - (columns-1)*0.5)*0.118,first_row+row*row_pitch,0.055),
            Vector3(0.115,0.112,0.045), i, "floor", str(_floor_number(i)))
    _button(panel, Vector3(-0.09,0.92,0.055), Vector3(0.13,0.12,0.045), -1, "open", "◁▷")
    _button(panel, Vector3(0.09,0.92,0.055), Vector3(0.13,0.12,0.045), -1, "close", "▷◁")


func _button(parent: Node3D, at: Vector3, dimensions: Vector3, index: int,
        kind: String, caption: String) -> void:
    var button := LiftButton.new()
    button.lift = self
    button.floor_index = index
    button.button_type = kind
    button.position = at
    parent.add_child(button)
    for rim in [true, false]:
        var disc := CylinderMesh.new()
        disc.top_radius = dimensions.y * (0.50 if rim else 0.40)
        disc.bottom_radius = disc.top_radius
        disc.height = dimensions.z * (0.82 if rim else 0.36)
        disc.radial_segments = 24
        var part := MeshInstance3D.new()
        part.mesh = disc
        part.rotation.x = PI/2
        part.position.z = 0 if rim else dimensions.z * 0.34
        var metal := StandardMaterial3D.new()
        metal.albedo_color = Color("#d5d4bd") if rim else Color("#404944")
        metal.metallic = 0.58
        metal.roughness = 0.37
        part.material_override = metal
        button.add_child(part)
        if rim:
            button.set_face(part)
    _collider(button, Vector3.ZERO, dimensions)
    _label(button, caption, Vector3(0, 0, dimensions.z * 0.5 + 0.003), 0.00092)


func request_floor(index: int) -> void:
    if index < 0 or index >= floors:
        return
    if index == current_floor and phase == Phase.OPEN:
        _dwell = DOOR_HOLD
        return
    if index == current_floor and phase == Phase.OPENING:
        return
    if index == current_floor and phase == Phase.CLOSING:
        phase = Phase.OPENING
        return
    if not _requests.has(index) and not (phase == Phase.TRAVELLING and _destination == index):
        # Collect a new stop along the current trip if the car can still brake.
        var target_y := index * floor_height
        var remaining := _destination * floor_height - _car_y
        var ahead := target_y - _car_y
        if phase == Phase.TRAVELLING and signf(ahead) == signf(remaining) and absf(ahead) < absf(remaining) and absf(ahead) > _speed * _speed / (2 * acceleration) + 0.12:
            _requests.push_front(_destination)
            _destination = index
        else:
            _requests.append(index)


func has_request(index: int) -> bool:
    return _requests.has(index) or (phase == Phase.TRAVELLING and _destination == index)


func open_doors() -> void:
    if phase == Phase.CLOSED or phase == Phase.CLOSING:
        phase = Phase.OPENING
    elif phase == Phase.OPEN:
        _dwell = DOOR_HOLD


func close_doors() -> void:
    if phase == Phase.OPEN and not _threshold_occupied():
        phase = Phase.CLOSING


func _physics_process(delta: float) -> void:
    _update_audio()
    match phase:
        Phase.CLOSED:
            if not _requests.is_empty():
                _destination = _requests.pop_front()
                if _destination == current_floor:
                    _destination = -1
                    phase = Phase.OPENING
                else:
                    _speed = 0
                    phase = Phase.TRAVELLING

        Phase.OPENING:
            door_open = move_toward(door_open, 1.0, delta / DOOR_TIME)
            _show_doors(current_floor, door_open)
            if door_open >= 0.98:
                _set_barriers(current_floor, false)
            if door_open == 1.0:
                _dwell = DOOR_HOLD
                phase = Phase.OPEN

        Phase.OPEN:
            _dwell = maxf(0.0, _dwell - delta)
            if _dwell == 0.0 and not _threshold_occupied():
                phase = Phase.CLOSING

        Phase.CLOSING:
            if _threshold_occupied():
                phase = Phase.OPENING
                return
            door_open = move_toward(door_open, 0.0, delta / DOOR_TIME)
            _show_doors(current_floor, door_open)
            if door_open == 0.0:
                _set_barriers(current_floor, true)
                phase = Phase.CLOSED

        Phase.TRAVELLING:
            var target_y := _destination * floor_height
            var distance := absf(target_y - _car_y)
            var desired_speed := minf(travel_speed, sqrt(2.0 * acceleration * distance))
            _speed = move_toward(_speed, desired_speed, acceleration * delta)
            _car_y = move_toward(_car_y, target_y, _speed * delta)
            _car.position.y = _car_y
            if _car_y == target_y:
                current_floor = _destination
                _destination = -1
                phase = Phase.OPENING
    _update_indicators()


func _update_audio() -> void:
    if phase != _audio_phase:
        if _audio_phase == Phase.TRAVELLING:
            _motor.stop()
            GameAudio.play_at(_car, "arrival", -9.0)
        if phase == Phase.TRAVELLING:
            _motor.play()
        elif phase == Phase.OPENING or phase == Phase.CLOSING:
            GameAudio.play_at(_car, "lift_slide", -8.0, 1.0 if phase == Phase.OPENING else 0.94)
        _audio_phase = phase
    if phase == Phase.TRAVELLING:
        var speed_ratio := clampf(_speed/travel_speed,0.0,1.0)
        _motor.pitch_scale = 0.75+0.25*speed_ratio
        _motor.volume_db = lerpf(-24.0,-13.0,speed_ratio)


func _floor_number(index: int) -> int:
    return express_top_floor if express_top_floor > 0 and index == floors - 1 else index + 1


func _update_indicators() -> void:
    var floor_shown := clampi(roundi(_car_y / floor_height) + 1, 1, floors)
    if express_top_floor > 0:
        floor_shown = clampi(1 + roundi(_car_y / floor_height * (express_top_floor - 1)), 1, express_top_floor)
    var direction := ""
    if phase == Phase.TRAVELLING:
        direction = " ▲" if _destination > current_floor else " ▼"
    var caption := "%02d%s" % [floor_shown, direction]
    if caption == _display_cache:
        return
    _display_cache = caption
    _indicator.text = caption
    for display in _landing_displays:
        display.text = caption


func _threshold_occupied() -> bool:
    for player in get_tree().get_nodes_in_group("player"):
        var p := to_local((player as Node3D).global_position)
        if absf(p.x) < 1.06 and absf(p.y - _car_y) < 1.95 and p.z > 0.68 and p.z < 1.63:
            return true
    return false


func _set_barriers(index: int, enabled: bool) -> void:
    _landing_barriers[index].set_deferred("disabled", not enabled)
    _car_barrier.set_deferred("disabled", not enabled)


func _door_leaves(parent: Node3D, y: float, z: float, tint: String) -> Node3D:
    var door := Node3D.new()
    parent.add_child(door)
    door.position = Vector3(0, y + 1.08, z)
    for side in [-1, 1]:
        _mesh(door, Vector3(side * DOOR_WIDTH / 4.0, 0, 0.012 * side),
            Vector3(DOOR_WIDTH / 2.0 + 0.025, 2.17 + 0.008 * side, 0.046), tint)
    return door


func _show_doors(index: int, amount: float) -> void:
    for door: Node3D in [_landing_doors[index], _car_door]:
        for i in 2:
            var side := -1.0 if i == 0 else 1.0
            var leaf := door.get_child(i) as Node3D
            leaf.position.x = side * lerpf(DOOR_WIDTH / 4.0, 1.13, amount)


func _solid(parent: PhysicsBody3D, at: Vector3, dimensions: Vector3, tint: String) -> void:
    _mesh(parent, at, dimensions, tint)
    _collider(parent, at, dimensions)


func _mesh(parent: Node3D, at: Vector3, dimensions: Vector3, tint: String) -> MeshInstance3D:
    if not _materials.has(tint):
        var family := "painted"
        var shade := Color(tint)
        match tint:
            "4e5654":
                family = "concrete"
            "667870","717a79","455e55","75796d","5c635c","79857a","96998f","888b82":
                family = "metal"
                if decor_style != "panel":
                    shade = Color("#a4b0b3") if tint in ["455e55","79857a"] else Color("#818e94")
            "514c43":
                family = "rubber" if decor_style == "panel" else "porcelain"
                shade = Color("#716b61") if decor_style == "panel" else Color("#969b9c")
            "a2957e","a99d84":
                family = "wood" if decor_style == "panel" else "metal"
                shade = Color("#b2a68e") if decor_style == "panel" else Color("#b7c1c5")
            "fff1ca":
                family = "light"
            "202c28","20332e":
                family = "plain"
        _materials[tint] = Materials.surface(family,shade,false)
    var box := BoxMesh.new()
    box.size = dimensions
    var item := MeshInstance3D.new()
    item.mesh = box
    item.material_override = _materials[tint]
    item.position = at
    parent.add_child(item)
    return item


func _collider(parent: PhysicsBody3D, at: Vector3, dimensions: Vector3) -> CollisionShape3D:
    var shape := BoxShape3D.new()
    shape.size = dimensions
    var collision := CollisionShape3D.new()
    collision.shape = shape
    collision.position = at
    parent.add_child(collision)
    return collision


func _label(parent: Node3D, caption: String, at: Vector3, pixel_size: float) -> Label3D:
    var label := Label3D.new()
    label.position = at
    label.text = caption
    label.font_size = 48
    label.pixel_size = pixel_size
    label.outline_size = 0
    label.modulate = Color("f5e5b9")
    parent.add_child(label)
    return label
