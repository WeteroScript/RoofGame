extends StaticBody3D

const Materials = preload("res://surface_materials.gd")

# Collectable tools shared by all roof locks.
var item_id := "screwdriver"
var _display := Node3D.new()
var _time := 0.0


func _ready() -> void:
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.52, 0.38, 0.52)
    var collision := CollisionShape3D.new()
    collision.shape = shape
    add_child(collision)

    add_child(_display)
    _part(_display, Vector3(0.38, 0.09, 0.34), Vector3(0, -0.22, 0), Color("#5d6663"))
    if item_id == "screwdriver":
        _part(_display, Vector3(0.23, 0.15, 0.16), Vector3(-0.09, 0.02, 0), Color("#cf903f"))
        _part(_display, Vector3(0.32, 0.045, 0.045), Vector3(0.19, 0.02, 0), Color("#c5d5d9"))
        _part(_display, Vector3(0.08, 0.025, 0.025), Vector3(0.39, 0.02, 0), Color("#eff1e8"))
    else:
        _part(_display, Vector3(0.23, 0.06, 0.09), Vector3(-0.12, -0.01, 0), Color("#647d87"))
        _part(_display, Vector3(0.29, 0.025, 0.025), Vector3(0.12, 0, 0), Color("#d5d9d4"))
        _part(_display, Vector3(0.025, 0.12, 0.025), Vector3(0.265, 0.055, 0), Color("#d5d9d4"))


func _part(parent: Node3D, dimensions: Vector3, offset: Vector3, color: Color) -> void:
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    var family := "rubber" if color in [Color("#cf903f"),Color("#647d87")] else "metal"
    var material := Materials.surface(family,color,false)
    var piece := MeshInstance3D.new()
    piece.mesh = mesh
    piece.material_override = material
    piece.position = offset
    parent.add_child(piece)


func _process(delta: float) -> void:
    _time += delta
    _display.rotation.y += delta * 0.9
    _display.position.y = sin(_time * 2.2) * 0.045


func prompt(_player: Node3D) -> String:
    return "Взять отвёртку" if item_id == "screwdriver" else "Взять отмычку"


func interact(player: Node3D) -> void:
    if player.has_method("acquire_item"):
        player.call("acquire_item", item_id)
        queue_free()
