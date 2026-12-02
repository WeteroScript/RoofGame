extends StaticBody3D
## Fictional station ascent device. It is not part of the real train design.
const Materials = preload("res://surface_materials.gd")
var train: Node3D
var stop_x := 0.0
var zone := 0
var _platform := MeshInstance3D.new()
var _label := Label3D.new()

func _ready() -> void:
	add_to_group("train_access")
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.42,1.30,0.42)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.94,0.65,0)
	add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = collision.position
	visual.material_override = Materials.surface("painted",Color("#34576a"),false)
	add_child(visual)
	var deck := BoxMesh.new()
	deck.size = Vector3(1.35,0.08,1.35)
	_platform.mesh = deck
	_platform.material_override = Materials.surface("light",Color("#46b9ad"),false)
	add_child(_platform)
	_platform.position.y = -0.035
	_label.position = Vector3(0.94,1.12,-0.23)
	_label.rotation.y = PI
	_label.text = "ИГРОВОЙ\nПОДЪЁМНИК %d" % (zone+1)
	_label.font_size = 34
	_label.pixel_size = 0.0045
	_label.modulate = Color("#d6f1e7")
	add_child(_label)

func available() -> bool:
	return is_instance_valid(train) and train.stopped and absf(train.global_position.x-stop_x)<0.1

func prompt(_player: Node3D) -> String:
	return "Начать игровой подъём" if available() else "Поезд не у платформы"

func interact(player: Node3D) -> void:
	if available():
		player.call("begin_train_access",self)

func set_platform_height(height: float) -> void:
	_platform.position.y = height-global_position.y-0.045

func reset_platform() -> void:
	_platform.position.y = -0.035
