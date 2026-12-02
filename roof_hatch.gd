extends StaticBody3D

const GameAudio = preload("res://game_audio.gd")
const Materials = preload("res://surface_materials.gd")

# Origin is the centre of the clear opening at roof level.
var opened := false
var _angle := 0.0
var _lid := Lid.new()
var _brace: MeshInstance3D

func _ready() -> void:
	# Raised flashing covers the slab joints around the opening.
	for side in [-1, 1]:
		_part(self, Vector3(side * 0.79, 0.040, 0), Vector3(0.292, 0.060, 1.86), "#4c5653")
		_part(self, Vector3(0, 0.040, side * 0.79), Vector3(1.286, 0.060, 0.292), "#4c5653")
	for side in [-1, 1]:
		_part(self, Vector3(side * 0.69, 0.1575, 0), Vector3(0.08, 0.175, 1.46), "#656d69")
		_part(self, Vector3(0, 0.1575, side * 0.69), Vector3(1.30, 0.175, 0.08), "#656d69")
		_part(self, Vector3(side * 0.31, -1.42, -0.54), Vector3(0.045, 3.15, 0.055), "#967a51")
	for i in 11:
		_part(self, Vector3(0, -2.82 + i * 0.28, -0.54), Vector3(0.65, 0.035, 0.055), "#ac9b74")
	# Keep the interaction surface within the visible rails.
	_collision(self, Vector3(0,-1.42,-0.54), Vector3(0.68,3.15,0.10))
	_lid.position = Vector3(0, 0.32, -0.74)
	add_child(_lid)
	for x in [-0.48, 0.48]:
		_part(self, Vector3(x,0.27,-0.79), Vector3(0.20,0.10,0.13), "#89938f")
	for side in [-1,1]:
		_part(_lid, Vector3(side*0.68,-0.064,0.73), Vector3(0.045,0.016,1.365), "#333b37")
		_part(_lid, Vector3(0,-0.064,0.73+side*0.66), Vector3(1.315,0.016,0.045), "#333b37")
	_part(_lid, Vector3(0,0,0.73), Vector3(1.52,0.11,1.48), "#566962")
	for x in [-0.48,0.48]:
		_part(_lid, Vector3(x,-0.086,0.73), Vector3(0.045,0.06,1.31), "#88928b")
	for y in [-0.11,0.11]:
		_part(_lid, Vector3(0,y,1.22), Vector3(0.30,0.04,0.05), "#b0b4a2")
		for x in [-0.13,0.13]:
			_part(_lid, Vector3(x,y*0.68,1.22), Vector3(0.04,0.10,0.05), "#a5aa9a")
	_collision(_lid, Vector3(0,0,0.73), Vector3(1.52,0.11,1.48))
	_brace = _part(self, Vector3.ZERO, Vector3(0.035,0.035,1), "#b3b8a7")
	_brace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _part(parent: Node3D, at: Vector3, dimensions: Vector3, tint: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var family := "painted" if tint in ["#4c5653","#656d69","#566962","#333b37"] else "metal"
	var material := Materials.surface(family,Color(tint),false)
	mesh.material = material
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = at
	parent.add_child(item)
	return item

func _collision(parent: Node3D, at: Vector3, dimensions: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	parent.add_child(collision)

func _physics_process(delta: float) -> void:
	_angle = move_toward(_angle, 1.65 if opened else 0.0, delta * 1.7)
	_lid.rotation.x = -_angle
	var foot := Vector3(0.59,0.08,-0.20)
	var end := _lid.position + Basis(Vector3.RIGHT,-_angle) * Vector3(0.59,-0.09,0.96)
	_brace.visible = _angle > 0.04
	_brace.transform = Transform3D(Basis.looking_at((end-foot).normalized()).scaled_local(Vector3(1,1,end.distance_to(foot))), (foot+end)*0.5)

func prompt(player: Node3D) -> String:
	if not opened:
		return "Поднять крышку люка"
	if _angle < 1.64:
		return ""
	return "Спуститься по лестнице" if to_local(player.global_position).y > -0.5 else "Подняться в надстройку"

func set_lid_open(value: bool) -> void:
	if opened == value:
		return
	opened = value
	GameAudio.play_at(self, "door_open" if opened else "door_close", -8.0, 0.85)

func interact(player: Node3D) -> void:
	if not opened:
		set_lid_open(true)
		return
	if _angle < 1.64:
		return
	var bottom := to_global(Vector3(0,-3,0.16))
	var top := to_global(Vector3(0,0.34,0.16))
	var ledge := to_global(Vector3(0,0.34,1.18))
	var path: Array[Vector3]
	if to_local(player.global_position).y > -0.5:
		path = [ledge, top, bottom]
	else:
		path = [bottom, top, ledge]
	player.call("climb", path, -global_transform.basis.z)

class Lid extends AnimatableBody3D:
	func prompt(player: Node3D) -> String:
		if not get_parent().opened:
			return "Поднять крышку люка"
		var pos: Vector3 = get_parent().to_local(player.global_position)
		if absf(pos.x) < 0.9 and absf(pos.z) < 0.9 and pos.y >= -1.85:
			return ""
		return "Опустить крышку люка"

	func interact(player: Node3D) -> void:
		if not prompt(player).is_empty():
			get_parent().call("set_lid_open", not get_parent().opened)
