extends AnimatableBody3D

const LockTools = preload("res://lock_tools.gd")
const GameAudio = preload("res://game_audio.gd")
const Materials = preload("res://surface_materials.gd")

var opened := false
var width := 1.5
var rest_angle := 0.0
var swing_direction := -1.0
var roof := false
var glazed := false
var lock_stage := 0
var lock_profile := "panel9"
var _padlock: Node3D

func _ready() -> void:
	rest_angle = rotation.y
	var tint := Color("#46786f") if not roof else Color("#8b6651")
	if roof and lock_profile == "residential":
		tint = Color("#777d81")
	elif roof and lock_profile == "office":
		tint = Color("#4c5f6b")
	var paint := Materials.surface("painted",tint,false)
	var trim := Materials.surface("metal",Color("#c5bba5"),false)
	if glazed:
		paint = Materials.surface("metal",Color("#48575e"),false)
		var pane := Materials.glazing(Color(0.65,0.78,0.84,0.25))
		_part(Vector3(width-0.16,1.93,0.035),Vector3(width/2,1.09,0),pane)
		for x in [0.045,width-0.045]:
			_part(Vector3(0.09,2.13,0.085),Vector3(x,1.065,0),paint)
		for y in [0.06,1.07,2.075]:
			_part(Vector3(width,0.11,0.085),Vector3(width/2,y,0),paint)
	else:
		_part(Vector3(width, 2.13, 0.085), Vector3(width / 2, 1.065, 0), paint)
	if roof:
		_part(Vector3(0.23, 0.045, 0.15), Vector3(width - 0.19, 1.0, 0.0), trim)
		for side in [-1, 1]:
			_part(Vector3(width - 0.18, 0.035, 0.024), Vector3(width / 2, 1.8, side * 0.045), trim)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 2.13, 0.085)
	collider.shape = box
	collider.position = Vector3(width / 2, 1.065, 0)
	add_child(collider)
	if roof:
		_build_padlock()
	elif glazed:
		for side in [-1,1]:
			for y in [0.91,1.22]:
				_part(Vector3(0.065,0.045,0.13),Vector3(width-0.13,y,side*0.072),trim)
			_part(Vector3(0.045,0.36,0.045),Vector3(width-0.13,1.065,side*0.135),trim)
	else:
		var panel := Materials.surface("painted",Color("#61938a"),false)
		for side in [-1,1]:
			for y in [0.52,1.48]:
				_part(Vector3(width-0.27,0.76,0.032),Vector3(width/2,y,side*0.047),panel)
			for y in [0.83,1.17]:
				_part(Vector3(0.085,0.055,0.115),Vector3(width-0.16,y,side*0.081),trim)
			_part(Vector3(0.048,0.38,0.06),Vector3(width-0.16,1.0,side*0.143),trim)

func _part(size: Vector3, center: Vector3, mat: Material) -> void:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = center
	item.material_override = mat
	add_child(item)

func _lock_part(size: Vector3, offset: Vector3, color: Color) -> void:
	var material := Materials.surface("metal",color,false)
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = offset
	_padlock.add_child(part)


func _build_padlock() -> void:
	_padlock = Node3D.new()
	_padlock.position = Vector3(width - 0.25, 1.14, 0.14)
	add_child(_padlock)
	match lock_profile:
		"panel9":
			_lock_part(Vector3(0.23,0.24,0.12),Vector3(0,-0.07,0),Color("#b49e60"))
			for side in [-1,1]:
				_lock_part(Vector3(0.045,0.16,0.08),Vector3(side*0.066,0.145,0),Color("#cfd4ca"))
			_lock_part(Vector3(0.18,0.045,0.08),Vector3(0,0.205,0),Color("#cfd4ca"))
		"panel12":
			_lock_part(Vector3(0.31,0.24,0.14),Vector3(0,-0.03,0),Color("#87949a"))
			_lock_part(Vector3(0.19,0.11,0.025),Vector3(0,-0.03,0.078),Color("#34434a"))
		"panel16":
			_lock_part(Vector3(0.28,0.28,0.14),Vector3(0,0,0),Color("#65717c"))
			var disc := MeshInstance3D.new()
			var shape := CylinderMesh.new()
			shape.top_radius = 0.105
			shape.bottom_radius = 0.105
			shape.height = 0.035
			disc.mesh = shape
			disc.rotation.x = PI/2
			disc.position.z = 0.082
			var mat := Materials.surface("metal",Color("#b7c3c4"),false)
			disc.material_override = mat
			_padlock.add_child(disc)
		"residential":
			_lock_part(Vector3(0.24,0.39,0.12),Vector3(0,0,0),Color("#a6b0ae"))
			_lock_part(Vector3(0.13,0.23,0.025),Vector3(0,0,0.068),Color("#40505a"))
		"office":
			_lock_part(Vector3(0.27,0.42,0.13),Vector3(0,0,0),Color("#263e50"))
			_lock_part(Vector3(0.19,0.13,0.025),Vector3(0,0.075,0.073),Color("#77b4bd"))
			for row in 2:
				for col in 3:
					_lock_part(Vector3(0.035,0.035,0.025),Vector3((col-1)*0.06,-0.05-row*0.055,0.073),Color("#a8c6c6"))


func _physics_process(delta: float) -> void:
	var next_angle := move_toward(rotation.y,rest_angle+((PI*0.5 if roof else swing_direction*PI*0.5) if opened else 0.0),delta*2.3)
	if is_equal_approx(next_angle,rotation.y):
		return
	# Do not swing a solid door into the player's capsule and pin it to a wall.
	# Let a door move away from a player who is already touching it.
	for node in get_tree().get_nodes_in_group("player"):
		var player := node as Node3D
		if player == null:
			continue
		var point := to_local(player.global_position)
		if point.y > 2.16 or point.y+1.78 < 0.0:
			continue
		var proposed := Basis(Vector3.UP,rotation.y-next_angle)*point
		if _door_distance(proposed)<0.37 and _door_distance(proposed)<_door_distance(point):
			return
	rotation.y = next_angle


func _door_distance(point: Vector3) -> float:
	return Vector2(point.x-clampf(point.x,0.0,width),point.z).length()

func interact(player: Node3D) -> void:
	if roof and lock_stage < 2:
		if player.get("selected_item") == LockTools.required(lock_profile, lock_stage):
			GameAudio.play_at(self, "equip", -10.0)
			player.call("play_lock", lock_stage, _unlock_stage)
		else:
			GameAudio.play_at(self, "error", -14.0)
		return
	opened = not opened
	GameAudio.play_at(self, "door_open" if opened else "door_close", -7.0, randf_range(0.92,1.08))


func prompt(_player: Node3D) -> String:
	if roof and lock_stage < 2:
		var item := LockTools.required(lock_profile, lock_stage)
		var ready: bool = _player.get("selected_item") == item
		return "%s · этап %d/2\nНужен предмет: %s%s" % [LockTools.profile_name(lock_profile),lock_stage+1,LockTools.label_for(item)," · выбран" if ready else " · откройте инвентарь"]
	return ("Закрыть " if opened else "Открыть ") + ("дверь кровли" if roof else "дверь подъезда")

func _unlock_stage() -> void:
	lock_stage += 1
	if lock_stage == 1:
		_padlock.rotation.z = -0.18
		GameAudio.play_at(_padlock, "metal_drop", -15.0, 1.3)
	elif lock_stage == 2:
		# The first stage only loosens the lock. The second destroys it.
		GameAudio.play_at(_padlock, "break", -5.0)
		_break_lock()


func _break_lock() -> void:
	var casing := _padlock.get_child(0) as MeshInstance3D
	var casing_mesh := casing.mesh as BoxMesh
	var cut := casing.position.y
	var parent := get_tree().current_scene
	var pose := _padlock.global_transform
	# Split the actual box geometry, including the face plates and shackle,
	# into exactly two independent bodies. A curved decorative disc is omitted.
	for side in [-1,1]:
		var offset: Vector3 = casing.position + Vector3.UP*side*casing_mesh.size.y*0.25
		var piece := RigidBody3D.new()
		piece.name = "BrokenLockHalf"
		piece.mass = 0.18
		piece.collision_layer = 0
		piece.collision_mask = 1
		piece.contact_monitor = true
		piece.max_contacts_reported = 2
		piece.physics_material_override = PhysicsMaterial.new()
		piece.physics_material_override.bounce = 0.18
		piece.physics_material_override.friction = 0.65
		for original in _padlock.get_children():
			var source := original as MeshInstance3D
			if source == null or not (source.mesh is BoxMesh):
				continue
			var size: Vector3 = (source.mesh as BoxMesh).size
			var bottom := source.position.y-size.y/2
			var top := source.position.y+size.y/2
			if side < 0:
				top = minf(top,cut)
			else:
				bottom = maxf(bottom,cut)
			if top-bottom < 0.001:
				continue
			var mesh := BoxMesh.new()
			mesh.size = Vector3(size.x,top-bottom,size.z)
			var visual := MeshInstance3D.new()
			visual.mesh = mesh
			visual.material_override = source.material_override
			visual.position = Vector3(source.position.x,(bottom+top)/2,source.position.z)-offset
			piece.add_child(visual)
		var shape := BoxShape3D.new()
		shape.size = Vector3(casing_mesh.size.x,casing_mesh.size.y/2,casing_mesh.size.z)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		piece.add_child(collision)
		parent.add_child(piece)
		piece.global_transform = pose * Transform3D(Basis.IDENTITY,offset+Vector3(0,side*0.035,0.12))
		piece.linear_velocity = pose.basis.x*side*0.6 + pose.basis.z*0.65 + Vector3.UP*0.45
		piece.angular_velocity = Vector3(3.0*side,2.1,4.0*side)
		piece.body_entered.connect(func(_body: Node):
			GameAudio.play_at(piece,"metal_drop",-9.0,randf_range(0.9,1.2))
		, CONNECT_ONE_SHOT)
	_padlock.hide()
