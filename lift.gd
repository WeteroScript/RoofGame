extends Node3D
## Passenger lift. Origin is the shaft centre at the ground floor, entrance faces +Z.
## A landing is flush with y = floor index * floor_height, starting at z = 1.30.

const LiftButton = preload("res://lift_button.gd")
const DOOR_WIDTH := 1.46
const TRAVEL_SPEED := 1.65
const ACCELERATION := 1.15
const DOOR_TIME := 1.05
const MIN_DWELL := 1.35

enum Phase { OPEN, CLOSING, TRAVELLING, OPENING }

var floors: int = 9
var floor_height: float = 3.0
var current_floor := 0
var phase := Phase.OPEN
var door_open := 1.0
var _destination := 0
var _requests: Array[int] = []
var _dwell := 0.0
var _speed := 0.0
var _car_y := 0.0
var _car: AnimatableBody3D
var _landing_doors: Array[Node3D] = []
var _landing_barriers: Array[CollisionShape3D] = []
var _car_door: Node3D
var _car_barrier: CollisionShape3D
var _indicator: Label3D
var _materials: Dictionary = {}


func _ready() -> void:
	var shaft := StaticBody3D.new()
	shaft.name = "Shaft"
	add_child(shaft)
	var shaft_height := floor_height * (floors - 1) + 2.72
	for side in [-1.0, 1.0]:
		_solid(shaft, Vector3(side * 1.25, shaft_height / 2, 0), Vector3(0.1, shaft_height, 2.6), "4e5654")
	_solid(shaft, Vector3(0, shaft_height / 2, -1.25), Vector3(2.4, shaft_height, 0.1), "4e5654")
	_solid(shaft, Vector3(0, shaft_height + 0.05, 0), Vector3(2.6, 0.10, 2.6), "4e5654")
	for i in floors:
		_build_landing(shaft, i)
	_build_car()
	_show_doors(0, 1.0)
	_set_barriers(0, false)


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
	# A fixed sill bridges the clearance to the car floor.
	_solid(shaft, Vector3(0, y - 0.045, 1.18), Vector3(DOOR_WIDTH, 0.09, 0.24), "717a79")
	var door := _door_leaves(shaft, y, 1.204, "455e55")
	_landing_doors.append(door)
	_landing_barriers.append(_collider(shaft, Vector3(0, y + 1.08, 1.22), Vector3(DOOR_WIDTH, 2.16, 0.07)))
	_button(shaft, Vector3(1.00, y + 1.22, 1.331), Vector3(0.30, 0.34, 0.065), index, true, "▲", "394841")
	_label(shaft, str(index + 1), Vector3(0, y + 2.36, 1.31), 0.0036)


func _build_car() -> void:
	_car = AnimatableBody3D.new()
	_car.name = "Cabin"
	add_child(_car)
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
	_car_door = _door_leaves(_car, 0, 1.034, "79857a")
	_car_barrier = _collider(_car, Vector3(0, 1.08, 1.035), Vector3(DOOR_WIDTH, 2.16, 0.07))
	_mesh(_car, Vector3(0, 1.38, -0.989), Vector3(1.38, 1.34, 0.04), "555f59")
	_indicator = _label(_car, "ЭТАЖ  1", Vector3(0, 1.91, -0.958), 0.0024)
	for i in floors:
		var col := i % 4
		var row := floori(i / 4.0)
		_button(_car, Vector3((col - 1.5) * 0.32, 0.9 + row * 0.25, -0.942),
			Vector3(0.27, 0.21, 0.06), i, false, str(i + 1), "343e39")


func _button(parent: Node3D, at: Vector3, size: Vector3, floor_index: int, call: bool, caption: String, tint: String) -> void:
	var button := LiftButton.new()
	button.lift = self
	button.floor_index = floor_index
	button.is_call_button = call
	button.position = at
	parent.add_child(button)
	_mesh(button, Vector3.ZERO, size, tint)
	_collider(button, Vector3.ZERO, size)
	_label(button, caption, Vector3(0, 0, size.z * 0.5 + 0.008), 0.0024)


func request_floor(index: int) -> void:
	if index < 0 or index >= floors:
		return
	if index == current_floor and phase != Phase.TRAVELLING:
		if phase == Phase.CLOSING:
			phase = Phase.OPENING
		_dwell = MIN_DWELL
		return
	if not _requests.has(index) and not (phase == Phase.TRAVELLING and _destination == index):
		_requests.append(index)


func _physics_process(delta: float) -> void:
	match phase:
		Phase.OPEN:
			_dwell = maxf(_dwell - delta, 0.0)
			if not _requests.is_empty() and _dwell == 0.0 and not _threshold_occupied():
				phase = Phase.CLOSING
		Phase.CLOSING:
			if _threshold_occupied():
				phase = Phase.OPENING
				return
			door_open = move_toward(door_open, 0, delta / DOOR_TIME)
			_show_doors(current_floor, door_open)
			if door_open == 0:
				_set_barriers(current_floor, true)
				_destination = _requests.pop_front()
				_speed = 0
				phase = Phase.TRAVELLING
		Phase.TRAVELLING:
			var target_y := _destination * floor_height
			var distance := absf(target_y - _car_y)
			var desired_speed := minf(TRAVEL_SPEED, sqrt(2.0 * ACCELERATION * distance))
			_speed = move_toward(_speed, desired_speed, ACCELERATION * delta)
			_car_y = move_toward(_car_y, target_y, _speed * delta)
			_car.position.y = _car_y
			_indicator.text = "ЭТАЖ  %d" % (roundi(_car_y / floor_height) + 1)
			if _car_y == target_y:
				current_floor = _destination
				phase = Phase.OPENING
		Phase.OPENING:
			door_open = move_toward(door_open, 1.0, delta / DOOR_TIME)
			_show_doors(current_floor, door_open)
			if door_open == 1.0:
				_set_barriers(current_floor, false)
				_dwell = MIN_DWELL
				phase = Phase.OPEN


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
	for i in 4:
		_mesh(door, Vector3((i - 1.5) * DOOR_WIDTH / 4, 0, 0.015 * (i % 2)),
			Vector3(DOOR_WIDTH / 4 - 0.008, 2.15, 0.025), tint)
	return door


func _show_doors(index: int, amount: float) -> void:
	for door: Node3D in [_landing_doors[index], _car_door]:
		for i in 4:
			var side := -1.0 if i < 2 else 1.0
			var leaf := door.get_child(i) as Node3D
			leaf.position.x = lerpf((i - 1.5) * DOOR_WIDTH / 4.0, side * DOOR_WIDTH * 0.625, amount)


func _solid(parent: PhysicsBody3D, at: Vector3, size: Vector3, tint: String) -> void:
	_mesh(parent, at, size, tint)
	_collider(parent, at, size)


func _mesh(parent: Node3D, at: Vector3, size: Vector3, tint: String) -> void:
	if not _materials.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(tint)
		material.roughness = 0.76
		_materials[tint] = material
	var box := BoxMesh.new()
	box.size = size
	var item := MeshInstance3D.new()
	item.mesh = box
	item.material_override = _materials[tint]
	item.position = at
	parent.add_child(item)


func _collider(parent: PhysicsBody3D, at: Vector3, size: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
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
