extends AnimatableBody3D
## Sapsan-inspired exterior; the connectors and grip rules are fictional arcade geometry.
const Materials = preload("res://surface_materials.gd")
const GameAudio = preload("res://game_audio.gd")
const LENGTH := 96.0
const STATION_X := -51.0
const END_X := -2350.0
const TOP_SPEED := 270.0 / 3.6
# The compact game route must allow time to reach top speed and brake again.
const ACCEL := 3.0
const CONTACT_GRACE := 1.0
const FALL_BRAKE := 14.0
const EMPTY_RETURN_DELAY := 1.25
const EMPTY_RETURN_SPEED := 55.0
enum RunPhase { WAITING, RIDING, FALL_BRAKING, RESET_HOLD, EMPTY_RETURN }
const CAR_HALF_LENGTH := 10.85
const ROOF_TOP := 3.64
const CONNECTOR_TOP := 3.14
const CONNECTOR_X := [-24.0, 0.0, 24.0]
const ROOF_PROFILE := [
	Vector2(-1.51, 3.34), Vector2(-1.43, 3.48), Vector2(-1.26, 3.58),
	Vector2(-0.88, ROOF_TOP), Vector2(0.88, ROOF_TOP), Vector2(1.26, 3.58),
	Vector2(1.43, 3.48), Vector2(1.51, 3.34),
]
var speed := 0.0
var clock: Node
var departure := 540.0
var board: Label3D
var direction := -1.0
var stopped := true
var waiting_for_player := false
var _motor: AudioStreamPlayer3D
var _board_timer := 0.0
var _run_phase := RunPhase.WAITING
var _contact_lost_for := 0.0
var _reset_left := 0.0
var _batch := {}
var game_grips: Array[Node3D] = []
var _roof_marker := Marker3D.new()

func _ready() -> void:
	add_to_group("sapsan")
	sync_to_physics = false
	position = Vector3(STATION_X,0.12,158)
	_build()
	add_child(_roof_marker)
	_motor = AudioStreamPlayer3D.new()
	_motor.stream = GameAudio.stream("lift_motor")
	_motor.volume_db = -12.0
	_motor.max_distance = 36.0
	add_child(_motor)
	_update_board()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(clock):
		return
	match _run_phase:
		RunPhase.WAITING:
			if clock.minutes >= departure:
				if has_rider():
					GameAudio.play_at(self,"arrival",-7.0)
					_resume_ride()
					_advance_ride(delta)
				else:
					departure = clock.minutes+30.0
					waiting_for_player = true
				_update_board()
		RunPhase.RIDING:
			_contact_lost_for = 0.0 if has_rider() else _contact_lost_for+delta
			if _contact_lost_for >= CONTACT_GRACE:
				_run_phase = RunPhase.FALL_BRAKING
				_advance_fall_brake(delta)
			else:
				_advance_ride(delta)
		RunPhase.FALL_BRAKING:
			if has_rider():
				_resume_ride()
				_advance_ride(delta)
			else:
				_advance_fall_brake(delta)
		RunPhase.RESET_HOLD:
			if has_rider():
				_resume_ride()
				_advance_ride(delta)
			else:
				_reset_left -= delta
				if _reset_left<=0.0:
					_run_phase = RunPhase.EMPTY_RETURN
					direction = 1.0
					stopped = false
					if not _motor.playing:
						_motor.play()
		RunPhase.EMPTY_RETURN:
			if has_rider():
				_resume_ride()
				_advance_ride(delta)
			elif _advance_to(STATION_X,EMPTY_RETURN_SPEED,delta):
				_wait_at_home()
	if not stopped:
		_motor.pitch_scale = 0.7+speed/TOP_SPEED*0.8
	_board_timer -= delta
	if _board_timer <= 0.0:
		_board_timer = 0.5
		_update_board()

func _resume_ride() -> void:
	_run_phase = RunPhase.RIDING
	_contact_lost_for = 0.0
	stopped = false
	waiting_for_player = false
	if not _motor.playing:
		_motor.play()

func _advance_to(destination: float, speed_limit: float, delta: float) -> bool:
	var distance := absf(destination-position.x)
	var target := minf(speed_limit,sqrt(2.0*ACCEL*distance))
	var previous_speed := speed
	speed = move_toward(speed,target,ACCEL*delta)
	position.x = move_toward(position.x,destination,(previous_speed+speed)*0.5*delta)
	if absf(position.x-destination)>=0.04 or speed>=0.6:
		return false
	position.x = destination
	speed = 0.0
	return true

func _advance_ride(delta: float) -> void:
	var destination := END_X if direction<0.0 else STATION_X
	if _advance_to(destination,TOP_SPEED,delta):
		# A brief kinematic reversal, not a stop or a new scheduled departure.
		direction = -direction

func _advance_fall_brake(delta: float) -> void:
	var previous_speed := speed
	speed = move_toward(speed,0.0,FALL_BRAKE*delta)
	position.x = clampf(position.x+direction*(previous_speed+speed)*0.5*delta,END_X,STATION_X)
	if speed>0.0:
		return
	_run_phase = RunPhase.RESET_HOLD
	_reset_left = EMPTY_RETURN_DELAY
	stopped = true
	_motor.stop()

func _wait_at_home() -> void:
	_run_phase = RunPhase.WAITING
	direction = -1.0
	stopped = true
	waiting_for_player = false
	departure = clock.minutes+30.0
	_motor.stop()
	_update_board()

func _update_board() -> void:
	if not is_instance_valid(board) or not is_instance_valid(clock):
		return
	var status := "В пути"
	match _run_phase:
		RunPhase.WAITING:
			status = "Ожидание игрока" if waiting_for_player else "Посадка открыта"
		RunPhase.FALL_BRAKING:
			status = "Торможение"
		RunPhase.RESET_HOLD, RunPhase.EMPTY_RETURN:
			status = "Возвращается на станцию"
	var when: String = clock.format_time(departure) if _run_phase==RunPhase.WAITING else "—"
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

func _roof_panel(center: float, mesh: Mesh) -> void:
	var panel := MeshInstance3D.new()
	panel.mesh = mesh
	panel.position.x = center
	add_child(panel)
	var points := PackedVector3Array()
	for x in [-CAR_HALF_LENGTH, CAR_HALF_LENGTH]:
		for profile: Vector2 in ROOF_PROFILE:
			points.append(Vector3(x,profile.y,profile.x))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.x = center
	collision.set_meta("arcade_roof",true)
	add_child(collision)

func _roof_mesh() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(ROOF_PROFILE.size()-1):
		var a: Vector2 = ROOF_PROFILE[i]
		var b: Vector2 = ROOF_PROFILE[i+1]
		var left_a := Vector3(-CAR_HALF_LENGTH,a.y,a.x)
		var right_a := Vector3(CAR_HALF_LENGTH,a.y,a.x)
		var left_b := Vector3(-CAR_HALF_LENGTH,b.y,b.x)
		var right_b := Vector3(CAR_HALF_LENGTH,b.y,b.x)
		# Godot uses clockwise front faces; normals remain smooth across the crown.
		for point: Vector3 in [left_a,right_a,left_b,right_a,right_b,left_b]:
			surface.add_vertex(point)
	for end in [-1,1]:
		var x: float = end*CAR_HALF_LENGTH
		var bottom := Vector3(x,3.32,0)
		for i in range(ROOF_PROFILE.size()-1):
			var a: Vector2 = ROOF_PROFILE[i]
			var b: Vector2 = ROOF_PROFILE[i+1]
			var first := Vector3(x,a.y,a.x)
			var second := Vector3(x,b.y,b.x)
			surface.set_smooth_group(-1)
			surface.add_vertex(bottom)
			surface.add_vertex(first if end<0 else second)
			surface.add_vertex(second if end<0 else first)
	surface.generate_normals()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#acb9c3")
	material.roughness = 0.94
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	surface.set_material(material)
	return surface.commit()

func _arcade_ramp(start: Vector3, crest: Vector3, finish: Vector3, width: float) -> void:
	var line := crest-start
	var tilt := atan2(line.y,line.x)
	var basis := Basis(Vector3.FORWARD,-tilt)
	var size := Vector3(line.length(),0.12,width)
	var middle := (start+crest)*0.5-basis.y*size.y*0.5
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = Materials.surface("plain",Color("#637982"),false)
	visual.mesh = mesh
	visual.transform = Transform3D(basis,middle)
	add_child(visual)
	_box((crest+finish)*0.5-Vector3.UP*0.06,Vector3(absf(finish.x-crest.x),0.12,width),"#637982","plain")
	# One hull for the slope and the flat landing keeps vertical seams out of the
	# walking path and raises the capsule before it touches the next car.
	var points := PackedVector3Array()
	for side in [-1,1]:
		var edge := Vector3(0,0,side*width*0.5)
		for point: Vector3 in [start,crest,finish]:
			points.append(point+edge)
		points.append(Vector3(start.x,CONNECTOR_TOP-0.09,0)+edge)
		points.append(Vector3(finish.x,CONNECTOR_TOP-0.09,0)+edge)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)

func _arcade_connector(x: float) -> void:
	# A broad recessed game deck, visibly separate from the car roof. There is no
	# modeled hardware or access layout from a real train.
	_box(Vector3(x,1.9,0),Vector3(2.40,2.38,2.65),"#323e47","rubber",true)
	for rib in range(-4,5):
		_box(Vector3(x+rib*0.25,2.0,0),Vector3(0.055,2.02,2.72),"#485660","rubber")
	_box(Vector3(x,CONNECTOR_TOP-0.09,0),Vector3(0.26,0.18,2.15),"#536670","plain",true)
	for side in [-1.0,1.0]:
		_arcade_ramp(
			Vector3(x+side*0.10,CONNECTOR_TOP,0),
			Vector3(x+side*0.81,ROOF_TOP,0),
			Vector3(x+side*1.19,ROOF_TOP,0),
			2.02
		)
	for side in [-1,1]:
		_box(Vector3(x,CONNECTOR_TOP+0.15,side*1.04),Vector3(1.02,0.30,0.14),"#637982","plain",true)
		_box(Vector3(x,CONNECTOR_TOP+0.31,side*1.04),Vector3(0.78,0.025,0.12),"#dca95e","plain")
		var marker := Marker3D.new()
		marker.position = Vector3(x,CONNECTOR_TOP+0.29,side*0.92)
		add_child(marker)
		game_grips.append(marker)
	# Opposing floor markings invite a player into the game zone without an obstacle.
	for side in [-1,1]:
		_box(Vector3(x+side*0.06,CONNECTOR_TOP+0.005,0),Vector3(0.05,0.01,1.64),"#b48e5a","plain")

func _build() -> void:
	var roof := _roof_mesh()
	for car in 4:
		var x := (car-1.5)*24.0
		_box(Vector3(x,1.89,0),Vector3(CAR_HALF_LENGTH*2.0,2.94,3.0),"#d0d5d8","painted",true)
		_roof_panel(x,roof)
		_box(Vector3(x,0.50,0),Vector3(21.3,0.55,2.76),"#343e47","metal")
		for side in [-1,1]:
			_box(Vector3(x,1.05,side*1.515),Vector3(21.6,0.30,0.045),"#c74346")
			_box(Vector3(x,2.56,side*1.515),Vector3(21.6,0.85,0.045),"#36576b","glass")
			for bay in range(-5,6):
				_box(Vector3(x+bay*1.74,2.56,side*1.545),Vector3(0.10,0.89,0.025),"#d0d5d8")
			# Flush side panels are decorative only; they do not have door logic.
			for panel_x in [-10.2,10.2]:
				_box(Vector3(x+panel_x,1.83,side*1.53),Vector3(0.97,2.24,0.025),"#a7b3b9","metal")
			for bogie in [-7.8,7.8]:
				for axle in [-0.75,0.75]:
					_box(Vector3(x+bogie+axle,0.40,side*1.16),Vector3(0.74,0.74,0.38),"#353b40","rubber")
	for connector_x: float in CONNECTOR_X:
		_arcade_connector(connector_x)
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


func is_in_connector(world_position: Vector3) -> bool:
	var local := to_local(world_position)
	if absf(local.z)>0.98 or local.y<CONNECTOR_TOP-0.14 or local.y>ROOF_TOP-0.06:
		return false
	for x: float in CONNECTOR_X:
		if absf(local.x-x)<0.90:
			return true
	return false

func is_connector_grip(target: Node3D) -> bool:
	return is_instance_valid(target) and game_grips.has(target)

func _connector_grip(eye: Vector3, direction: Vector3, near: Vector3) -> Node3D:
	var best: Node3D
	var score := 0.93
	for marker in game_grips:
		if marker.global_position.distance_to(near)>1.22:
			continue
		var aim := marker.global_position-eye
		if aim.length_squared()<0.001:
			continue
		var alignment := aim.normalized().dot(direction)
		if alignment>score:
			score = alignment
			best = marker
	return best

func _roof_height(z: float) -> float:
	for i in range(ROOF_PROFILE.size()-1):
		var a: Vector2 = ROOF_PROFILE[i]
		var b: Vector2 = ROOF_PROFILE[i+1]
		if z<=b.x:
			return lerpf(a.y,b.y,inverse_lerp(a.x,b.x,z))
	return 3.34

func is_on_roof(world_position: Vector3) -> bool:
	var local := to_local(world_position)
	if absf(local.z)>1.51 or absf(local.y-_roof_height(local.z))>0.20:
		return false
	for car in 4:
		if absf(local.x-(car-1.5)*24.0)<=CAR_HALF_LENGTH:
			return true
	return false

func can_land_back_on_deck(world_position: Vector3) -> bool:
	var local := to_local(world_position)
	# A capsule hanging slightly beyond the surface can still regain contact
	# during an ordinary jump. The margin is for the game's controller only.
	var edge_margin := 0.18
	if absf(local.z)<=1.51+edge_margin and local.y>=_roof_height(clampf(local.z,-1.51,1.51))-edge_margin:
		for car in 4:
			if absf(local.x-(car-1.5)*24.0)<=CAR_HALF_LENGTH+edge_margin:
				return true
	if absf(local.z)<=1.14+edge_margin and local.y>=CONNECTOR_TOP-edge_margin:
		for x: float in CONNECTOR_X:
			if absf(local.x-x)<=1.19+edge_margin:
				return true
	return false

func _nearby_roof_grip(direction: Vector3, near: Vector3) -> Variant:
	var local := to_local(near)
	var forward := global_transform.basis.inverse()*direction
	for car in 4:
		var center := (car-1.5)*24.0
		if absf(local.x-center)>CAR_HALF_LENGTH or absf(local.z)>1.48:
			continue
		var point := local+Vector3(forward.x,0,forward.z)*0.34
		point.x = clampf(point.x,center-CAR_HALF_LENGTH+0.04,center+CAR_HALF_LENGTH-0.04)
		point.z = clampf(point.z,-1.44,1.44)
		point.y = _roof_height(point.z)
		if local.y>=point.y+0.08 and local.distance_to(point)<=1.32:
			return to_global(point)
	return null

func _aimed_roof_grip(eye: Vector3, direction: Vector3, near: Vector3) -> Variant:
	var ray := PhysicsRayQueryParameters3D.create(eye,eye+direction*9.0)
	var excluded: Array[RID] = []
	for player in get_tree().get_nodes_in_group("player"):
		if player is CollisionObject3D:
			excluded.append(player.get_rid())
	ray.exclude = excluded
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit["collider"]==self:
		var owner_id := shape_find_owner(hit["shape"])
		var collider := shape_owner_get_owner(owner_id) as CollisionShape3D
		if collider!=null and collider.has_meta("arcade_roof"):
			var point: Vector3 = hit["position"]
			if point.distance_to(near)<=1.32 and (hit["normal"] as Vector3).y>0.35:
				return point
	return null

func has_game_grip(eye: Vector3, direction: Vector3, near: Vector3) -> bool:
	# The inexpensive local check handles ordinary hover without a physics query.
	return _connector_grip(eye,direction,near)!=null or _nearby_roof_grip(direction,near)!=null \
		or _aimed_roof_grip(eye,direction,near)!=null

func find_game_grip(eye: Vector3, direction: Vector3, near: Vector3) -> Node3D:
	var connector := _connector_grip(eye,direction,near)
	if connector!=null:
		return connector
	var point: Variant = _aimed_roof_grip(eye,direction,near)
	if point==null:
		# A level-facing camera can reach the game surface under the avatar too.
		point = _nearby_roof_grip(direction,near)
	if point==null:
		return null
	_roof_marker.global_position = point
	return _roof_marker
