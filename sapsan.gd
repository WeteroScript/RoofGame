extends AnimatableBody3D
## Fictional Sapsan-inspired shuttle. The boarding controls are abstract game zones,
## not a simulation of real-world train access.
const Materials = preload("res://surface_materials.gd")
const GameAudio = preload("res://game_audio.gd")
const LENGTH := 96.0
const STATION_X := -51.0
const END_X := -2350.0
const TOP_SPEED := 44.0
const ACCEL := 1.5
var speed := 0.0
var clock: Node
var departure := 540.0
var board: Label3D
var direction := -1.0
var stopped := true
var waiting_for_player := false
var _motor: AudioStreamPlayer3D
var _board_timer := 0.0
var _batch := {}
var game_grips: Array[Node3D] = []

func _ready() -> void:
	add_to_group("sapsan")
	sync_to_physics = false
	position = Vector3(STATION_X,0.12,158)
	_build()
	_motor = AudioStreamPlayer3D.new()
	_motor.stream = GameAudio.stream("lift_motor")
	_motor.volume_db = -12.0
	_motor.max_distance = 36.0
	add_child(_motor)
	_update_board()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(clock):
		return
	if stopped and clock.minutes >= departure:
		if has_rider():
			stopped = false
			waiting_for_player = false
			GameAudio.play_at(self,"arrival",-7.0)
			_motor.play()
		else:
			departure = clock.minutes+30.0
			waiting_for_player = true
		_update_board()
	if not stopped:
		var destination := END_X if direction<0.0 else STATION_X
		var distance := absf(destination-position.x)
		var target := minf(TOP_SPEED,sqrt(2.0*ACCEL*distance))
		speed = move_toward(speed,target,ACCEL*delta)
		position.x = move_toward(position.x,destination,speed*delta)
		_motor.pitch_scale = 0.7+speed/TOP_SPEED*0.8
		if absf(position.x-destination)<0.04 and speed<0.6:
			position.x = destination
			speed = 0.0
			stopped = true
			direction = -direction
			departure = clock.minutes+(90.0 if destination==STATION_X else 30.0)
			_motor.stop()
			GameAudio.play_at(self,"arrival",-8.0)
			waiting_for_player = false
	_board_timer -= delta
	if _board_timer <= 0.0:
		_board_timer = 0.5
		_update_board()

func _update_board() -> void:
	if not is_instance_valid(board) or not is_instance_valid(clock):
		return
	var here := absf(position.x-STATION_X)<0.1 and stopped
	var status := ("Ожидание игрока" if waiting_for_player else "Посадка открыта") if here else ("В пути" if not stopped else "На конечной")
	var when: String = clock.format_time(departure) if here else "—"
	board.text = "САПСАН  •  ПУТЬ 1\nОтправление  "+when+"\n"+status

func _box(at: Vector3, size: Vector3, tint: String, kind := "painted", solid := false) -> void:
	var key := kind+":"+tint
	if not _batch.has(key):
		_batch[key] = []
	_batch[key].append(Transform3D(Basis.from_scale(size),at))
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = at
		add_child(collision)

func _build() -> void:
	for car in 4:
		var x := (car-1.5)*24.0
		_box(Vector3(x,1.9,0),Vector3(23.2,2.95,3.0),"#d0d5d8","painted",true)
		_box(Vector3(x,3.48,0),Vector3(23.1,0.24,2.86),"#b9c3c8","metal",true)
		_box(Vector3(x,0.50,0),Vector3(22.7,0.55,2.76),"#343e47","metal")
		for side in [-1,1]:
			_box(Vector3(x,1.05,side*1.515),Vector3(22.9,0.30,0.045),"#c74346")
			_box(Vector3(x,2.56,side*1.515),Vector3(22.9,0.85,0.045),"#36576b","glass")
			for bay in range(-5,6):
				_box(Vector3(x+bay*1.74,2.56,side*1.545),Vector3(0.10,0.89,0.025),"#d0d5d8")
			for door_x in [-10.2,10.2]:
				_box(Vector3(x+door_x,1.83,side*1.55),Vector3(1.05,2.24,0.045),"#a7b3b9","metal")
			for bogie in [-7.8,7.8]:
				for axle in [-0.75,0.75]:
					_box(Vector3(x+bogie+axle,0.40,side*1.16),Vector3(0.74,0.74,0.38),"#353b40","rubber")
		if car<3:
			_box(Vector3(x+12,1.9,0),Vector3(0.82,2.64,2.72),"#303940","rubber",true)
			# Fictional broad game deck over the stylized connector.
			_box(Vector3(x+12,3.48,0),Vector3(1.7,0.24,2.86),"#778b91","metal",true)
			_game_fixture(Vector3(x+12,3.60,0))
		for offset in [-5.0,5.0]:
			_game_fixture(Vector3(x+offset,3.60,0))
	# Stylized tapered cab noses (decorative; no real train access details).
	for side in [-1,1]:
		var x: float = side*48.0
		_box(Vector3(x,1.72,0),Vector3(1.6,2.52,2.82),"#c74346","painted",true)
		_box(Vector3(x+side*1.05,1.64,0),Vector3(0.55,1.95,2.20),"#d0d5d8","painted")
		_box(Vector3(x+side*0.83,2.55,0),Vector3(0.08,0.56,2.14),"#283f50","glass")
		for z in [-0.78,0.78]:
			_box(Vector3(x+side*1.34,1.36,z),Vector3(0.06,0.18,0.35),"#fff0c4","light")
	for key in _batch:
		var parts: PackedStringArray = key.split(":")
		var mesh := BoxMesh.new()
		mesh.material = Materials.surface(parts[0],Color(parts[1]),false)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = _batch[key].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i,_batch[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		add_child(node)
	_batch.clear()
	for side in [-1,1]:
		var sign := Label3D.new()
		sign.text = "САПСАН"
		sign.position = Vector3(0,1.85,side*1.58)
		sign.rotation.y = PI if side<0 else 0.0
		sign.font_size = 70
		sign.pixel_size = 0.008
		sign.modulate = Color("#e5edf1")
		add_child(sign)


func has_rider() -> bool:
	for player in get_tree().get_nodes_in_group("player"):
		if player.get("ride_train")==self:
			return true
	return false

func prompt(player: Node3D) -> String:
	return str(player.call("train_prompt",self))

func interact(player: Node3D) -> void:
	player.call("train_interact",self)


func _game_fixture(at: Vector3) -> void:
	# Deliberately invented teal arcade props, not actual train equipment.
	_box(at+Vector3(0,0.24,0),Vector3(0.55,0.48,0.36),"#38666b","painted",true)
	_box(at+Vector3(0,0.48,0),Vector3(0.70,0.10,0.46),"#4cb6ae","light")
	for side in [-1,1]:
		var grip := Marker3D.new()
		grip.position = at+Vector3(side*0.38,0.49,0)
		add_child(grip)
		game_grips.append(grip)

func find_game_grip(eye: Vector3, direction: Vector3, near: Vector3) -> Node3D:
	var best: Node3D
	var score := 0.965
	for marker in game_grips:
		if marker.global_position.distance_to(near)>1.05:
			continue
		var aim := marker.global_position-eye
		if aim.length_squared()<0.001:
			continue
		var alignment := aim.normalized().dot(direction)
		if alignment>score:
			score = alignment
			best = marker
	return best
