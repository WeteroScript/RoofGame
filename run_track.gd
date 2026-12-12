extends Node3D
## The runner stays at the origin. Recycle six roofs instead of extending the map.
const SPAN := 32.0
const LANE := 2.35
const HAZARD := 14.0
const PICKUPS := [9.0,14.0,19.0]
static var paints := {}
static var cube := BoxMesh.new()
var number := 0
var gap := 0.0
var clear_lane := 0
var blocked := 0
var shield := false

var tokens: Array[Node3D] = []
var units: Array[Node3D] = []
var deck := Node3D.new()
var trim := Node3D.new()
var accent := Color.WHITE

static func material(color: Color, glow: bool) -> StandardMaterial3D:
	var key := color.to_html()+str(glow)
	if not paints.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		if glow:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paints[key] = mat
	return paints[key]

func box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = cube
	part.material_override = material(color,glow)
	part.position = at
	part.scale = dimensions
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func build(color: Color) -> void:
	accent = color
	add_child(deck)
	add_child(trim)
	box(deck,Vector3(0,-7,-0.5),Vector3(8,14,1),Color("#394660"))
	for side in [-1,1]:
		box(deck,Vector3(side*3.94,0.015,-0.5),Vector3(0.10,0.03,1),accent,true)
		box(deck,Vector3(side*LANE/2,0.008,-0.5),Vector3(0.032,0.01,1),Color("#8493ac"))
	for i in 7:
		box(deck,Vector3(0,0.006,-(i+0.5)/7),Vector3(7.7,0.01,0.002),Color("#222e43"))
	for i in 3:
		box(trim,Vector3(0,0.025,0.14+i*0.36),Vector3(7.7,0.03,0.13),Color("#ffb459"),true)
	for lane in range(-1,2):
		var unit := Node3D.new()
		add_child(unit)
		unit.position = Vector3(lane*LANE,0,-HAZARD)
		units.append(unit)
		box(unit,Vector3(0,1.12,0),Vector3(1.95,2.24,1.8),Color("#182638"))
		box(unit,Vector3(0,2.22,0),Vector3(2.04,0.14,1.91),Color("#7e8898"))
		for sign_x in [-1,1]:
			box(unit,Vector3(sign_x*0.89,1.12,0.93),Vector3(0.075,2.1,0.05),Color("#ff526c"),true)
			var slash := box(unit,Vector3(0,1.18,0.94),Vector3(1.42,0.13,0.06),Color("#ff526c"),true)
			slash.rotation.z = sign_x*PI/4
		var token := box(self,Vector3.ZERO,Vector3(0.46,0.46,0.46),Color("#ffcf56"),true)
		token.rotation.z = PI/4
		tokens.append(token)

	# Near facades slide past the camera while the distant skyline stays fixed.
	var street := Node3D.new()
	add_child(street)
	for side in [-1,1]:
		var z: float = -16+side*7
		box(street,Vector3(side*13,-9,z),Vector3(8,24,12),Color("#253153"))
		for floor_index in 5:
			for window in 5:
				if (floor_index*7+window*3+side)%4:
					box(street,Vector3(side*8.98,1.8-2.7*floor_index,z+2.25*(window-2)),Vector3(0.08,1.21,1.31),Color("#ffb982"),true)
		box(street,Vector3(side*11,4.7,z),Vector3(0.10,3.4,0.10),Color("#253153"))
		box(street,Vector3(side*11,6.45,z),Vector3(0.23,0.23,0.23),Color("#ff526c"),true)
	for group in [street,deck,trim]+units:
		_batch_boxes(group)

# Collapse repeated boxes into a single draw per paint in each movable group.
func _batch_boxes(group: Node3D) -> void:
	var batches := {}
	for item in group.get_children():
		var paint: Material = item.material_override
		if not batches.has(paint):
			batches[paint] = []
		batches[paint].append(item)
	for paint in batches:
		var items: Array = batches[paint]
		if items.size()<2:
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = cube
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i,items[i].transform)
			items[i].free()
		var prop := MultiMeshInstance3D.new()
		prop.multimesh = batch
		prop.material_override = paint
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(prop)

func configure(index: int, seed_value: int) -> void:
	number = index
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value+index*1597
	gap = 0.0 if index%3==0 else minf(3.6,2.2+index*0.08)
	deck.scale.z = SPAN-gap
	trim.position.z = gap-SPAN
	trim.visible = gap>0
	clear_lane = rng.randi_range(-1,1) if index>0 else 0
	blocked = 7 ^ (1<<(clear_lane+1))
	if index<4:
		blocked &= ~(1<<(rng.randi_range(0,2)))
	if index==0:
		blocked = 0
	shield = index%5==2
	for i in 3:
		units[i].visible = (blocked & (1<<i)) != 0
		tokens[i].visible = true
		tokens[i].position = Vector3(clear_lane*LANE,1,-PICKUPS[i])
		tokens[i].material_override = material(Color("#56eeff") if shield and i==1 else Color("#ffcf56"),true)

func animate(t: float) -> void:
	for i in 3:
		if tokens[i].visible:
			tokens[i].rotation.y = t*2.7+i*0.6
			tokens[i].position.y = 1.0+0.09*sin(4*t+i)

# Repeated towers and window lights use two draw batches for the whole skyline.
static func skyline(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	var shells: Array[Transform3D] = []
	var lights: Array[Transform3D] = []
	for side in [-1,1]:
		for i in 28:
			var width := rng.randf_range(6,14)
			var h := rng.randf_range(-6,21)
			var x: float = side*rng.randf_range(16,54)
			var z := rng.randf_range(-129,0)
			shells.append(Transform3D(Basis.from_scale(Vector3(width,h+36,9)),Vector3(x,(h-36)*0.5,z)))
			for row in 9:
				for col in 4:
					if rng.randf()<0.42:
						lights.append(Transform3D(Basis.from_scale(Vector3(width*0.12,0.8,0.06)),Vector3(x+(col-1.5)*width*0.22,h-1.8-row*2.8,z+4.52)))
	for group in [shells,lights]:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = cube
		batch.instance_count = group.size()
		for j in group.size():
			batch.set_instance_transform(j,group[j])
		var towers := MultiMeshInstance3D.new()
		towers.multimesh = batch
		towers.material_override = material(Color("#19213b") if group==shells else Color("#ffc18c"),group==lights)
		parent.add_child(towers)
