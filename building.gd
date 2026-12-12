extends Node3D

const Door = preload("res://door.gd")
const Lift = preload("res://lift.gd")
const Hatch = preload("res://roof_hatch.gd")
const Materials = preload("res://surface_materials.gd")
const STOREY := 3.0
const RISE := 1.5
const RUN := 3.9
const FRONT := 5.3
const BACK := FRONT - RUN
const PALETTE := {
	"panel": "#c4bcb0", "cream": "#d2c3ab", "joint": "#89837b",
	"stone": "#b4b1a7", "tar": "#545b60", "metal": "#586761",
	"plaster": "#e0d6c1", "green": "#729388", "frame": "#ded1b2",
	"glass": "#455e69", "sky": "#74929a", "lit": "#d8b887",
	"steel": "#596469", "stripe": "#9b6951", "tile": "#b69b77",
	"wood": "#875a3a", "door_frame": "#384842", "landing": "#d8bfa3", "tread": "#a5adb0", "edge": "#ffe0a2", "enamel": "#3e7864"
}
@export var floors := 9
var batches := {}
var solid := StaticBody3D.new()
var width := 32.0

func _ready() -> void:
	width = 32.0 if floors == 9 else (26.0 if floors == 12 else 20.0)
	add_child(solid)
	var h := STOREY * floors
	_shell(h)
	_profile(h)
	for i in floors:
		_storey(i)
		_facade(i)
	_roof(h)
	_door(Vector3(-0.75, 0, 7.98), 0, false)
	var lift := Lift.new()
	lift.floors = floors
	lift.position = Vector3(3, 0, 4)
	add_child(lift)
	_flush()

# A shared box mesh per colour keeps the detailed facades inexpensive to draw.
func _box(center: Vector3, size: Vector3, color: String, blocking := false, basis := Basis.IDENTITY) -> void:
	var transform_local := Transform3D(basis, center)
	if not batches.has(color):
		batches[color] = []
	batches[color].append(transform_local.scaled_local(size))
	if blocking:
		_collider(transform_local, size)

func _collider(pose: Transform3D, size: Vector3) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.transform = pose
	solid.add_child(collision)

func _flush() -> void:
	for key in batches:
		var families := {
			"panel":"panel","cream":"panel","stone":"concrete","plaster":"plaster",
			"joint":"plain","tar":"membrane","metal":"metal","steel":"metal",
			"green":"painted","frame":"painted","door_frame":"painted","stripe":"painted",
			"glass":"glass","sky":"glass","lit":"light","tile":"tile","wood":"wood",
			"landing":"tile","tread":"terrazzo","edge":"plain","enamel":"painted"
		}
		var mesh: PrimitiveMesh
		if key.begins_with("window_"):
			mesh = QuadMesh.new()
			mesh.material = Materials.apartment_window(key)
		else:
			var family: String = families[key]
			if key == "landing":
				var floor_surface := PlaneMesh.new()
				floor_surface.size = Vector2.ONE
				mesh = floor_surface
			else:
				mesh = BoxMesh.new()
			mesh.material = Materials.surface(family,Color(PALETTE[key]),family!="glass")
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = batches[key].size()
		for i in multimesh.instance_count:
			multimesh.set_instance_transform(i, batches[key][i])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		if key.begins_with("window_") or key == "landing":
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
	batches.clear()

func _shell(h: float) -> void:
	var half := width * 0.5
	# Keep wall caps inside the roof slabs instead of drawing two coincident top faces.
	var wall_height := h - 0.20
	var wall := "cream" if floors == 9 else ("panel" if floors == 12 else "stone")
	# Solid apartment wings leave the circulation core open.
	for side in [-1, 1]:
		var wing_width := half - 4.5
		_box(Vector3(side * (4.5 + wing_width / 2), wall_height / 2, 0), Vector3(wing_width, wall_height, 16), wall, true)
	_box(Vector3(0,wall_height / 2,-3.95), Vector3(9,wall_height,8.1), wall,true)
	# Utility riser between the staircase and the lift closes the landing edge.
	_box(Vector3(0.73,wall_height/2,2.68),Vector3(1.90,wall_height,5.24),"plaster",true)
	# Front skin, with a real doorway through the ground-floor wall.
	for side in [-1, 1]:
		_box(Vector3(side * 2.635,1.5,7.92),Vector3(3.73,3,0.16), wall,true)
	_box(Vector3(0,2.58,7.92),Vector3(1.54,0.84,0.16),wall,true)
	_box(Vector3(0,(wall_height+3)/2,7.92),Vector3(9,wall_height-3,0.16),wall,true)
	_entrance_details()
	_sign("ПОДЪЕЗД  1",Vector3(0,2.34,8.025),0,0.0045)
	_box(Vector3(-1.22,1.5,8.04),Vector3(0.37,0.42,0.07),"green")
	_sign(str(floors), Vector3(-1.22,1.5,8.09),0,0.01)

func _entrance_details() -> void:
	_box(Vector3(0,2.62,8.90),Vector3(5.35,0.22,1.96),"stone",true)
	_box(Vector3(0,2.61,9.90),Vector3(5.40,0.16,0.07),"door_frame")
	for side in [-1,1]:
		# Enamel portal, ribbed soffit and recessed porch lighting.
		_box(Vector3(side*1.68,1.25,8.012),Vector3(1.62,2.50,0.022),"enamel")
		_box(Vector3(side*1.68,0.16,8.03),Vector3(1.62,0.32,0.04),"door_frame")
		_box(Vector3(side*1.64,2.48,9.23),Vector3(0.84,0.045,0.13),"lit")
		for rib in 6:
			_box(Vector3(side*(0.2+rib*0.42),2.49,8.91),Vector3(0.055,0.04,1.83),"metal")
		var post_x: float = side * 2.48
		_box(Vector3(post_x,1.26,9.64),Vector3(0.13,2.52,0.13),"door_frame",true)
		_box(Vector3(post_x,0.1,9.64),Vector3(0.30,0.20,0.30),"stone",true)
		_box(Vector3(post_x,2.48,9.64),Vector3(0.28,0.08,0.28),"metal")
		_box(Vector3(side * 0.81,1.09,8.03),Vector3(0.10,2.18,0.12),"door_frame")
		var bench_x: float = side * 1.65
		for leg in [-1,1]:
			_box(Vector3(bench_x + leg * 0.48,0.22,8.52),Vector3(0.07,0.44,0.39),"metal",true)
			_box(Vector3(bench_x + leg * 0.48,0.58,8.34),Vector3(0.06,0.42,0.06),"metal")
		for slat in 3:
			_box(Vector3(bench_x,0.46,8.38+slat*0.13),Vector3(1.24,0.05,0.115),"wood",true)
		for slat in 2:
			_box(Vector3(bench_x,0.64+slat*0.13,8.38),Vector3(1.24,0.115,0.05),"wood",true)
	# Mailboxes against the inside of the street wall, clear of the door swing.
	_box(Vector3(2.87,1.35,7.77),Vector3(1.78,1.04,0.14),"door_frame")
	for row in 4:
		for col in 5:
			var slot := Vector3(2.19+col*0.34,0.99+row*0.24,7.68)
			_box(slot,Vector3(0.32,0.22,0.05),"green")
			_box(slot+Vector3(0,0.05,-0.03),Vector3(0.23,0.03,0.018),"door_frame")
	_box(Vector3(0,2.18,8.03),Vector3(1.72,0.10,0.12),"door_frame")
	_box(Vector3(1.02,1.35,8.05),Vector3(0.18,0.31,0.08),"door_frame")
	_box(Vector3(1.02,1.44,8.094),Vector3(0.11,0.05,0.014),"lit")
	for row in 4:
		for col in 3:
			_box(Vector3(0.979+col*0.041,1.38-row*0.042,8.10),Vector3(0.024,0.025,0.018),"steel")
	_box(Vector3(0,2.43,8.28),Vector3(0.38,0.08,0.19),"lit")

func _profile(h: float) -> void:
	# The slab, sectional block and point tower use different panel rhythms.
	for side in [-1,1]:
		if floors == 16:
			for edge in [-1,1]:
				_box(Vector3(edge*(width/2-0.36),h/2,side*8.08),Vector3(0.57,h,0.18),"stripe")
		elif floors == 12:
			for section in 4:
				if side == 1 and section == 0:
					var span := width/2-2.7
					for wing in [-1,1]:
						_box(Vector3(wing*(2.7+span/2),0.23,8.09),Vector3(span,0.30,0.16),"tile")
					continue
				_box(Vector3(0,section*9+0.23,side*8.09),Vector3(width,0.30,0.16),"tile")
		else:
			_box(Vector3(0,h-0.20,side*8.10),Vector3(width,0.32,0.18),"cream")

func _storey(i: int) -> void:
	var y := STOREY * i
	_box(Vector3(0,y-0.10,6.65),Vector3(9,0.2,2.7),"stone",true)
	_box(Vector3(0,y+0.018,6.65),Vector3(9,1,2.7),"landing")
	if i < floors - 1:
		_box(Vector3(-2.36,y+RISE-0.10,0.75),Vector3(4.32,0.2,1.3),"stone",true)
		_box(Vector3(-2.36,y+RISE+0.018,0.75),Vector3(4.32,1,1.3),"landing")
		# Meet the outer walls so there are no open strips along the stairs.
		_flight(-3.36,y,-1,2.32)
		_flight(-1.20,y+RISE,1,2.0)
		# Split-level handrails follow both flights along the open central well.
		for f in 2:
			var x := -2.32 if f == 0 else -2.07
			var start_z := FRONT if f == 0 else BACK
			var end_z := BACK if f == 0 else FRONT
			var foot := Vector3(x,y + RISE * f,start_z)
			var end := Vector3(x,foot.y+RISE,end_z)
			_beam(foot+Vector3.UP*0.9,end+Vector3.UP*0.9,0.055,"metal")
			for n in 5:
				var p := foot.lerp(end, n/4.0)
				_box(p+Vector3.UP*0.45,Vector3(0.035,0.9,0.035),"metal")
	# The painted dado follows the pitch of the west flight into the half landing.
	var slope := Basis.IDENTITY
	slope.z.y = -RISE/RUN
	_box(Vector3(-4.48,y+RISE/2+0.60,(FRONT+BACK)/2),Vector3(0.04,1.2,RUN),"enamel",false,slope)
	_box(Vector3(-4.48,y+RISE+0.60,0.75),Vector3(0.04,1.2,1.3),"enamel")
	_box(Vector3(-2.36,y+RISE+0.60,0.13),Vector3(4.28,1.2,0.04),"enamel")
	# Painted plaster and numbered apartment doors on the west lobby wall.
	_box(Vector3(-4.48,y+1.35,6.55),Vector3(0.055,2.7,2.5),"plaster")
	_box(Vector3(-4.44,y+0.62,6.55),Vector3(0.055,1.24,2.5),"enamel")
	_box(Vector3(-4.4,y+1.05,6.56),Vector3(0.065,2.1,0.92),"stripe")
	for edge in [-1,1]:
		_box(Vector3(-4.37,y+1.06,6.56+edge*0.49),Vector3(0.10,2.12,0.065),"door_frame")
	_box(Vector3(-4.37,y+2.14,6.56),Vector3(0.10,0.07,1.05),"door_frame")
	_box(Vector3(-4.32,y+1.02,6.87),Vector3(0.10,0.045,0.16),"metal")
	_box(Vector3(-4.36,y+1.57,6.56),Vector3(0.03,0.06,0.06),"door_frame")
	_sign(str(i + 1), Vector3(0.9,y+1.77,7.805),PI,0.012)
	_box(Vector3(0.9,y+1.77,7.835),Vector3(0.58,0.52,0.06),"green")
	_box(Vector3(-2.3,y+2.52,7.81),Vector3(0.62,0.14,0.12),"lit")

func _flight(x: float, y: float, direction: int, stair_width: float) -> void:
	var first := FRONT if direction == -1 else BACK
	var count := 10
	for j in count:
		var height := RISE*(j+1)/count
		var z := first + direction * RUN * (j+0.5)/count
		_box(Vector3(x,y+height-0.09,z),Vector3(stair_width,0.18,RUN/count),"tread")
		var nose := z - direction * (RUN/count-0.045)/2
		_box(Vector3(x,y+height+0.012,nose),Vector3(stair_width,0.022,0.065),"edge")
	# Solid risers close the voids; the invisible ramp keeps movement smooth.
	var angle := -direction * atan2(RISE,RUN)
	var basis := Basis(Vector3.RIGHT,angle)
	var center := Vector3(x,y+RISE/2,(FRONT+BACK)/2)-basis.y*0.10
	var length := sqrt(RISE*RISE+RUN*RUN)
	_box(center-basis.y*0.14,Vector3(stair_width-0.025,0.21,length),"stone",false,basis)
	_collider(Transform3D(basis,center), Vector3(stair_width,0.2,length))

func _beam(a: Vector3,b: Vector3,thickness: float,color: String) -> void:
	var basis := Basis.looking_at((b-a).normalized(),Vector3.UP)
	_box((a+b)/2,Vector3(thickness,thickness,a.distance_to(b)),color,false,basis)

func _facade(i: int) -> void:
	var y := STOREY*i
	for side in [-1,1]:
		var front_z: float = side * 8.03
		if i>0 or side<0:
			_box(Vector3(0,y+0.10,front_z),Vector3(width,0.065,0.065),"joint")
		var cols := int(width/3.0)
		for c in cols:
			var x := (c-(cols-1)*0.5)*3.0
			if side == 1 and i == 0 and absf(x)<2.5:
				continue
			var z: float = front_z+side*0.035
			_window(Vector3(x,y+1.65,z),side,false,i*7+c*3+floors+side)
			var balcony := (c == 1 or c == cols-2) and i>0
			if floors==16:
				balcony = c == cols/2 and i>0
			if balcony:
				_box(Vector3(x,y+0.25,z+side*0.45),Vector3(2.45,0.15,0.9),"stone")
				_box(Vector3(x,y+0.7,z+side*0.88),Vector3(2.45,0.85,0.095),"stripe" if floors==9 else "cream")
				_box(Vector3(x,y+1.16,z+side*0.88),Vector3(2.48,0.07,0.14),"door_frame")
				for edge in [-1,1]:
					_box(Vector3(x+edge*1.17,y+0.7,z+side*0.43),Vector3(0.10,0.85,0.85),"stone")
			if c<cols-1:
				_box(Vector3(x+1.5,y+1.5,front_z),Vector3(0.035,2.94,0.04),"joint")
		for c in 4:
			var z := (c-1.5)*3.5
			_window(Vector3(side*(width/2+0.045),y+1.64,z),side,true,i*5+c+floors+side)
		_box(Vector3(side*(width/2+0.03),y+0.1,0),Vector3(0.045,0.065,16),"joint")

func _window(p: Vector3,side: int,end_wall: bool,seed_value: int) -> void:
	var basis := Basis(Vector3.UP, PI*0.5 if end_wall else 0.0)
	var style := "window_lit" if seed_value%11==3 else ("window_sky" if seed_value%4==0 else "window_dark")
	var outward := basis if side>0 else basis.rotated(Vector3.UP,PI)
	_box(p+outward.z*0.055,Vector3(1.64,1.49,1),style,false,outward)
	_box(p-Vector3.UP*0.76,Vector3(1.78,0.09,0.27),"stone",false,basis)

func _roof(h: float) -> void:
	# Four slabs meet the raised curb, leaving the ladder opening clear.
	var left := -4.0
	var right := -2.6
	for span in [Vector2(-width/2,left),Vector2(right,width/2)]:
		_box(Vector3((span.x+span.y)/2,h-0.12,0),Vector3(span.y-span.x,0.24,16),"tar",true)
	for span in [Vector2(-8,3.85),Vector2(5.25,8)]:
		_box(Vector3(-3.3,h-0.12,(span.x+span.y)/2),Vector3(1.4,0.24,span.y-span.x),"tar",true)
	for side in [-1,1]:
		_box(Vector3(0,h+0.24,side*7.92),Vector3(width,0.48,0.16),"stone",true)
		_box(Vector3(side*(width/2-0.08),h+0.24,0),Vector3(0.16,0.48,16),"stone",true)
	# Ladder recess on the final residential landing.
	var y := h - STOREY
	_box(Vector3(-3.35,y-0.08,4.48),Vector3(2.3,0.16,1.64),"stone",true)
	_box(Vector3(-3.35,y+1.5,3.70),Vector3(2.3,3,0.08),"plaster",true)
	_box(Vector3(-2.22,y+1.5,4.80),Vector3(0.10,3,2.25),"plaster",true)
	_sign("НА КРОВЛЮ ↑",Vector3(-3.35,y+2.10,3.75),0,0.003)
	# Rooftop access room encloses both the open cover and the dismount.
	for z in [3.0,7.0]:
		_box(Vector3(-3.0,h+1.30,z),Vector3(3.75,2.60,0.14),"plaster",true)
	_box(Vector3(-4.8,h+1.30,5),Vector3(0.15,2.60,4),"plaster",true)
	for span in [Vector2(3.0,5.05),Vector2(6.55,7.0)]:
		_box(Vector3(-1.2,h+1.30,(span.x+span.y)/2),Vector3(0.15,2.60,span.y-span.x),"plaster",true)
	_box(Vector3(-1.2,h+2.37,5.80),Vector3(0.15,0.46,1.50),"plaster",true)
	_box(Vector3(-3.0,h+2.70,5.0),Vector3(4.0,0.20,4.35),"tar",true)
	_door(Vector3(-1.2,h,5.05),-PI/2,true)
	_sign("ВЫХОД НА КРОВЛЮ",Vector3(-1.29,h+2.37,5.80),-PI/2,0.003)
	var hatch := Hatch.new()
	hatch.position = Vector3(-3.30,h,4.55)
	add_child(hatch)
	# Roof landmarks leave the centre beacon and the exit clear.
	if floors==9:
		for x in [-12,-9,9,12]:
			_box(Vector3(x,h+0.62,3.8),Vector3(2.65,0.13,2.1),"door_frame",false,Basis(Vector3.RIGHT,0.35))
			for z in [3.15,4.45]:
				_box(Vector3(x,h+0.22,z),Vector3(2.32,0.44,0.13),"steel")
	elif floors==12:
		for x in [-9,9]:
			_box(Vector3(x,h+0.25,4.5),Vector3(3.2,0.5,1.6),"wood",true)
			_box(Vector3(x,h+0.72,4.5),Vector3(3,0.60,1.45),"green")
	else:
		_box(Vector3(7,h+3.75,4),Vector3(0.18,7.5,0.18),"steel",true)
		for height in [4.6,5.8,7.0]:
			_box(Vector3(7,h+height,4),Vector3(2.5,0.08,0.11),"steel")
		_box(Vector3(7,h+7.5,4),Vector3(0.22,0.28,0.22),"lit")
	# Lift machinery and ventilation above the shaft, clear of the roof doorway.
	_box(Vector3(3,h+0.91,3.9),Vector3(2.65,1.82,2.52),"plaster",true)
	_box(Vector3(3,h+1.87,3.9),Vector3(2.90,0.15,2.77),"tar",true)
	for louver in 6:
		_box(Vector3(3,h+0.6+louver*0.12,5.18),Vector3(1.45,0.062,0.055),"steel")
	for k in 3:
		var x := width/2-2.7-k*3.8
		_box(Vector3(x,h+0.52,-4.2),Vector3(1.3,1.04,1.05),"stripe",true)
		_box(Vector3(x,h+1.09,-4.2),Vector3(1.55,0.13,1.3),"stone",true)

func _door(pos: Vector3, yaw: float, rooftop: bool) -> void:
	var door := Door.new()
	door.position = pos
	door.rotation.y = yaw
	door.roof = rooftop
	door.lock_profile = "panel12" if floors == 12 else ("panel16" if floors == 16 else "panel9")
	add_child(door)

func _sign(caption: String,pos: Vector3,yaw: float,scale_px: float) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 40
	label.pixel_size = scale_px
	label.modulate = Color("#fff0ce")
	label.outline_size = 2
	label.position = pos
	label.rotation.y = yaw
	label.visibility_range_end = 40
	add_child(label)
