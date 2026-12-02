extends AnimatableBody3D
const Materials = preload("res://surface_materials.gd")
const GameAudio = preload("res://game_audio.gd")
var opened := false
var _remaining := 0.0
var _bar := MeshInstance3D.new()
var _collision := CollisionShape3D.new()

func _ready() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0,0.12,0.10)
	_bar.mesh = mesh
	_bar.position = Vector3(0.50,0.98,0)
	_bar.material_override = Materials.surface("metal",Color("#9aaab0"),false)
	add_child(_bar)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0,1.8,0.15)
	_collision.shape = shape
	_collision.position = Vector3(0.50,0.9,0)
	add_child(_collision)

func prompt(_player: Node3D) -> String:
	return "Турникет открыт" if opened else "Пройти через турникет"

func interact(_player: Node3D) -> void:
	if not opened:
		opened = true
		_remaining = 4.0
		_collision.set_deferred("disabled",true)
		GameAudio.play_at(self,"success",-12.0)

func _physics_process(delta: float) -> void:
	_bar.rotation.z = move_toward(_bar.rotation.z,PI/2 if opened else 0.0,delta*3.0)
	_bar.position = Vector3(cos(_bar.rotation.z)*0.50,0.98+sin(_bar.rotation.z)*0.50,0)
	if not opened:
		return
	_remaining -= delta
	if _remaining>0:
		return
	for p in get_tree().get_nodes_in_group("player"):
		if p.global_position.distance_to(global_position+Vector3(0.5,0,0))<1.6:
			return
	opened = false
	_collision.set_deferred("disabled",false)
	GameAudio.play_at(self,"click",-15.0)
