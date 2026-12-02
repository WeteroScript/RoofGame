extends StaticBody3D
## Game-only boarding selector at a station; no access to moving trains.
const Materials = preload("res://surface_materials.gd")
var train: Node3D

func _ready() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.7,1.35,0.5)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.675
	add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = 0.675
	visual.material_override = Materials.surface("painted",Color("#34576a"),false)
	add_child(visual)
	var label := Label3D.new()
	label.position = Vector3(0,1.10,-0.27)
	label.rotation.y = PI
	label.text = "САПСАН\nИГРОВАЯ ПОСАДКА"
	label.font_size = 30
	label.pixel_size = 0.0045
	label.modulate = Color("#d6f1e7")
	add_child(label)

func prompt(_player: Node3D) -> String:
	if is_instance_valid(train) and train.stopped and absf(train.global_position.x-global_position.x)<55.0:
		return "Сапсан · выбрать игровую зону"
	return "Поезд не у платформы"

func interact(player: Node3D) -> void:
	if is_instance_valid(train) and train.stopped and absf(train.global_position.x-global_position.x)<55.0:
		player.call("open_train_menu",train)
