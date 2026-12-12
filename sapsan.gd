extends AnimatableBody3D
## Fictional Sapsan-inspired shuttle. The boarding controls are abstract game zones,
## not a simulation of real-world train access.
const Materials = preload("res://surface_materials.gd")
const GameAudio = preload("res://game_audio.gd")
const LENGTH := 96.0
const STATION_X := -51.0
const END_X := -2350.0
const TOP_SPEED := 230.0/3.6
const ACCEL := 2.1
var speed := 0.0
var clock: Node
var hall_board: Label3D
var departure := 540.0
var board: Label3D
var direction := -1.0
var stopped := true
var waiting_for_player := false
var _motor: AudioStreamPlayer3D
var _board_timer := 0.0
var _batch := {}
const JOINTS := [-24.0,0.0,24.0]
const JOINT_HALF := 1.0
var _doors: Array[Node3D] = []
var _opening := 1.0
var preview: Node3D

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
	var desired := 1.0 if stopped and departure-clock.minutes>0.85 else 0.0
	if _opening != desired:
		_opening = move_toward(_opening,desired,delta*1.6)
		_slide_doors()
	if stopped and clock.minutes >= departure:
		if has_rider():
			_opening = 0.0
			_slide_doors()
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
	if is_instance_valid(hall_board):
		hall_board.text = board.text

func _box(at: Vector3, size: Vector3, tint: String, kind := "painted", solid := false) -> void:
	var key := kind+":"+tint
	if not _batch.has(key):
		_batch[key] = []
	_batch[key].append(Transform3D(Basis.from_scale(size),at))
	if solid:
		_collision(at,size)

func _collision(at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	add_child(collision)

# Cross sections along the cab. The same mesh faces both directions.
# Each profile stores distance, half width, sill and roof height.
func _cab_mesh() -> ArrayMesh:
	var sections := [
		Vector4(46.97,1.50,0.43,3.59), Vector4(48.22,1.47,0.43,3.46),
		Vector4(49.18,1.33,0.48,2.88), Vector4(49.94,1.14,0.58,2.17),
		Vector4(50.58,0.87,0.77,1.86), Vector4(50.84,0.61,1.01,1.59)
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for i in sections.size():
		var profile: Vector4 = sections[i]
		var x := profile.x
		var w := profile.y
		var low := profile.z
		var top := profile.w
		var belt := minf(1.48,top-0.18)
		var ring := PackedVector3Array([
			Vector3(x,low,-w*0.78),Vector3(x,low+0.18,-w),
			Vector3(x,belt,-w),Vector3(x,top-0.16,-w*0.88),
			Vector3(x,top,-w*0.69),Vector3(x,top,w*0.69),
			Vector3(x,top-0.16,w*0.88),Vector3(x,belt,w),
			Vector3(x,low+0.18,w),Vector3(x,low,w*0.78)
		])
		if i>0:
			for j in ring.size():
				var k := (j+1)%ring.size()
				var paint := "#d0d5d8"
				if j in [0,8,9]:
					paint = "#343e47"
				elif j in [1,7] or i>=4:
					paint = "#c74346"
				elif i in [2,3] and j in [3,4,5]:
					paint = "#203b50"
				surface.set_color(Color(paint))
				for vertex in [previous[j],ring[j],ring[k],previous[j],ring[k],previous[k]]:
					surface.add_vertex(vertex)
		previous = ring
	surface.set_color(Color("#a92d36"))
	for j in range(1,previous.size()-1):
		for vertex in [previous[0],previous[j+1],previous[j]]:
			surface.add_vertex(vertex)
	surface.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.34
	surface.set_material(paint)
	return surface.commit()

func _build() -> void:
	var wheels: Array[Transform3D] = []
	var grilles: Array[Transform3D] = []
	var mullions: Array[Transform3D] = []
	for car in 4:
		var x := (car-1.5)*24.0
		_box(Vector3(x,1.9,0),Vector3(22.0,2.95,3.0),"#d0d5d8","painted",true)
		_box(Vector3(x,3.48,0),Vector3(22.0,0.24,2.86),"#b9c3c8","metal",true)
		_box(Vector3(x,0.50,0),Vector3(21.86,0.55,2.76),"#343e47","metal")
		for side in [-1,1]:
			_box(Vector3(x,1.05,side*1.515),Vector3(21.98,0.30,0.045),"#c74346")
			_box(Vector3(x,2.56,side*1.515),Vector3(21.98,0.85,0.045),"#36576b","glass")
			for bay in range(-5,6):
				var frame := Basis(Vector3.UP,PI if side<0 else 0.0)*Basis.from_scale(Vector3(0.10,0.89,1))
				mullions.append(Transform3D(frame,Vector3(x+bay*1.74,2.56,side*1.55)))
			for door_x in [-9.58,9.58]:
				var dx: float = x+door_x
				_box(Vector3(dx,1.85,side*1.55),Vector3(1.48,2.42,0.045),"#303940","rubber")
				_box(Vector3(dx,1.24,side*1.577),Vector3(1.25,0.04,0.008),"#778b91","metal")
				_box(Vector3(dx,0.70,side*1.59),Vector3(1.50,0.065,0.13),"#b9c3c8","metal")
				_box(Vector3(dx,2.99,side*1.58),Vector3(1.24,0.045,0.04),"#fff0c4","light")
			_box(Vector3(x,3.49,side*1.35),Vector3(21.82,0.22,0.23),"#d0d5d8")
			_box(Vector3(x,3.605,side*1.12),Vector3(21.84,0.018,0.08),"#343e47","metal")
			_box(Vector3(x,3.14,side*1.51),Vector3(21.98,0.085,0.03),"#c74346")
			for bogie in [-7.8,7.8]:
				for axle in [-0.75,0.75]:
					wheels.append(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(x+bogie+axle,0.40,side*1.30)))
		for vent in [-6,0,6]:
			_box(Vector3(x+vent,3.625,0),Vector3(2.6,0.05,1.36),"#778b91","metal")
			for rib in range(-3,4):
				var slat := Basis(Vector3.RIGHT,-PI/2)*Basis.from_scale(Vector3(0.13,1.21,1))
				grilles.append(Transform3D(slat,Vector3(x+vent+rib*0.32,3.657,0)))
		if car<3:
			_box(Vector3(x+12,1.94,0),Vector3(2,2.87,2.62),"#303940","rubber",true)
			for rib in range(-4,5):
				_box(Vector3(x+12+rib*0.21,1.94,0),Vector3(0.103,2.91,2.76),"#343e47","metal")
			_box(Vector3(x+12,3.48,0),Vector3(2,0.24,2.86),"#778b91","metal",true)
			for side in [-1,1]:
				_box(Vector3(x+12+side*0.86,3.613,0),Vector3(0.065,0.025,2.62),"#4cb6ae","light")
				_box(Vector3(x+12,3.68,side*1.27),Vector3(1.55,0.14,0.14),"#343e47","metal")
	var louver := QuadMesh.new()
	louver.material = Materials.surface("metal",Color("#343e47"),false)
	_instances(louver,grilles)
	var frame_mesh := QuadMesh.new()
	frame_mesh.material = Materials.surface("painted",Color("#d0d5d8"),false)
	_instances(frame_mesh,mullions)
	_door_panels()
	var wheel := CylinderMesh.new()
	wheel.radial_segments = 10
	wheel.rings = 0
	wheel.top_radius = 0.37
	wheel.bottom_radius = 0.37
	wheel.height = 0.38
	wheel.material = Materials.surface("rubber",Color("#232a30"),false)
	_instances(wheel,wheels)
	var cab := _cab_mesh()
	var cab_shape := cab.create_convex_shape()
	_instances(cab,[Transform3D.IDENTITY,Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)])
	for side in [-1,1]:
		var shell := CollisionShape3D.new()
		shell.shape = cab_shape
		shell.rotation.y = PI if side<0 else 0.0
		add_child(shell)
		for z in [-0.69,0.69]:
			_box(Vector3(side*50.54,1.62,z),Vector3(0.24,0.12,0.36),"#fff0c4","light")
	for key in _batch:
		var parts: PackedStringArray = key.split(":")
		var mesh := BoxMesh.new()
		mesh.material = Materials.surface(parts[0],Color(parts[1]),false)
		_instances(mesh,_batch[key])
	_batch.clear()
	for side in [-1,1]:
		var sign := Label3D.new()
		sign.text = "САПСАН"
		sign.position = Vector3(side*12.0,1.85,side*1.58)
		sign.rotation.y = PI if side<0 else 0.0
		sign.font_size = 70
		sign.pixel_size = 0.008
		sign.modulate = Color("#233e5a")
		add_child(sign)


func _instances(mesh: Mesh, poses: Array, parent: Node3D = self) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = poses.size()
	for i in poses.size():
		multi.set_instance_transform(i,poses[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	parent.add_child(node)

func has_rider() -> bool:
	for player in get_tree().get_nodes_in_group("player"):
		if player.get("ride_train")==self:
			return true
	return false

func prompt(player: Node3D) -> String:
	return str(player.call("train_prompt",self))

func interact(player: Node3D) -> void:
	player.call("train_interact",self)


# Bank the two sliding leaves separately. Eight vestibules share four draws.
func _door_panels() -> void:
	for direction in [-1,1]:
		var leaf := Node3D.new()
		add_child(leaf)
		_doors.append(leaf)
		for glass in [false,true]:
			var poses := []
			for x in [-36,-12,12,36]:
				for side in [-1,1]:
					for offset in [-9.58,9.58]:
						var size := Vector3(0.43,0.74,0.025) if glass else Vector3(0.65,2.15,0.042)
						var at := Vector3(x+offset+direction*0.342,2.34 if glass else 1.84,side*(1.63 if glass else 1.59))
						size.z = 1
						poses.append(Transform3D(Basis(Vector3.UP,PI if side<0 else 0.0)*Basis.from_scale(size),at))
			var mesh := QuadMesh.new()
			mesh.material = Materials.surface("glass",Color("#25435b"),false) if glass else Materials.surface("painted",Color("#cf474d"),false)
			_instances(mesh,poses,leaf)
	_slide_doors()

func _slide_doors() -> void:
	for i in _doors.size():
		_doors[i].position.x = (i*2-1)*0.63*_opening

func joint_at(point: Vector3) -> int:
	var p := to_local(point)
	if absf(p.z)>1.55:
		return -1
	for i in JOINTS.size():
		if absf(p.x-JOINTS[i])<=JOINT_HALF:
			return i
	return -1

func show_pose(index: int) -> void:
	if index<0:
		if preview!=null:
			preview.hide()
		return
	if preview==null:
		preview = preload("res://player_avatar.gd").new()
		add_child(preview)
		var green := StandardMaterial3D.new()
		green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		green.no_depth_test = true
		green.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		green.albedo_color = Color(0.16,1.0,0.42,0.55)
		var glow := OmniLight3D.new()
		glow.light_color = Color("#38ff86")
		glow.light_energy = 1.15
		glow.omni_range = 1.65
		glow.position.y = 0.55
		preview.add_child(glow)
		for mesh in preview.find_children("*","MeshInstance3D",true,false):
			mesh.material_override = green
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		preview.update_motion(1.0,0.0,false,true,false,0.0,true)
		if preview._anim!=null:
			preview._anim.advance(0.3)
			preview._anim.pause()
		preview.grip_mask = 3
		preview._process(0)
		preview.set_process(false)
	preview.position = Vector3(JOINTS[index],3.64,0.0)
	preview.show()
