extends AnimatableBody3D

# A steel service hatch across the last flight, before the locked roof door.
var opened := false
var _rest_angle := 0.0
const WIDTH := 2.0


func _ready() -> void:
    _rest_angle = rotation.y
    _part(Vector3(WIDTH, 2.14, 0.09), Vector3(WIDTH * 0.5, 1.07, 0), Color("#55655f"))
    _part(Vector3(WIDTH - 0.16, 0.055, 0.13), Vector3(WIDTH * 0.5, 1.95, 0.05), Color("#8eaaa4"))
    _part(Vector3(WIDTH - 0.16, 0.055, 0.13), Vector3(WIDTH * 0.5, 0.22, 0.05), Color("#8eaaa4"))
    for offset in [0.29, 0.64, 0.99, 1.34, 1.69]:
        _part(Vector3(0.028, 1.55, 0.055), Vector3(offset, 1.08, 0.067), Color("#718680"))
    _part(Vector3(0.13, 0.34, 0.18), Vector3(1.75, 1.02, 0.13), Color("#b2b9ae"))

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(WIDTH, 2.14, 0.09)
    collision.shape = shape
    collision.position = Vector3(WIDTH * 0.5, 1.07, 0)
    add_child(collision)


func _part(dimensions: Vector3, offset: Vector3, color: Color) -> void:
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.62
    material.metallic = 0.45
    var item := MeshInstance3D.new()
    item.mesh = mesh
    item.material_override = material
    item.position = offset
    add_child(item)


func _physics_process(delta: float) -> void:
    rotation.y = move_toward(rotation.y, _rest_angle - (PI * 0.5 if opened else 0.0), delta * 2.1)


func prompt(_player: Node3D) -> String:
    return "Закрыть люк" if opened else "Открыть люк"


func interact(_player: Node3D) -> void:
    opened = not opened
