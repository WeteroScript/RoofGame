extends AnimatableBody3D

var opened := false
var width := 1.5
var rest_angle := 0.0
var roof := false

func _ready() -> void:
	rest_angle = rotation.y
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#34645e") if not roof else Color("#795642")
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("#a99d81")
	trim.metallic = 0.55
	_part(Vector3(width, 2.13, 0.085), Vector3(width / 2, 1.065, 0), paint)
	_part(Vector3(0.23, 0.045, 0.15), Vector3(width - 0.19, 1.0, 0.0), trim)
	for side in [-1, 1]:
		_part(Vector3(width - 0.18, 0.035, 0.024), Vector3(width / 2, 1.8, side * 0.045), trim)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 2.13, 0.085)
	collider.shape = box
	collider.position = Vector3(width / 2, 1.065, 0)
	add_child(collider)

func _part(size: Vector3, center: Vector3, mat: Material) -> void:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = center
	item.material_override = mat
	add_child(item)

func _physics_process(delta: float) -> void:
	rotation.y = move_toward(rotation.y, rest_angle - (PI * 0.5 if opened else 0.0), delta * 2.3)

func interact(_player) -> void:
	opened = not opened

func prompt(_player) -> String:
	var what := "выход на крышу" if roof else "дверь подъезда"
	return ("Закрыть " if opened else "Открыть ") + what
