extends StaticBody3D

const GameAudio = preload("res://game_audio.gd")

var lift: Node3D
var floor_index := -1
var button_type := "floor"  # floor, call, open, close
var face: MeshInstance3D
var _lit := false


func set_face(mesh: MeshInstance3D) -> void:
    face = mesh
    # Each button gets its own material so indicator lights are independent.
    face.material_override = face.material_override.duplicate() as Material


func _process(_delta: float) -> void:
    if face == null or lift == null:
        return
    var active := false
    match button_type:
        "floor", "call":
            active = lift.call("has_request", floor_index)
        "open":
            active = lift.get("phase") == 1
        "close":
            active = lift.get("phase") == 3
    if active == _lit:
        return
    _lit = active
    var material := face.material_override as StandardMaterial3D
    material.albedo_color = Color("#ffd379") if _lit else Color("#d5d4bd")
    material.emission_enabled = _lit
    material.emission = Color("#b66c20")


func prompt(_player: Node3D) -> String:
    match button_type:
        "call":
            return "Вызвать лифт"
        "open":
            return "Открыть двери"
        "close":
            return "Закрыть двери"
        _:
            return "Этаж %d" % (floor_index + 1)


func interact(_player: Node3D) -> void:
    GameAudio.play_at(self, "click", -9.0)
    match button_type:
        "open":
            lift.call("open_doors")
        "close":
            lift.call("close_doors")
        _:
            lift.call("request_floor", floor_index)
