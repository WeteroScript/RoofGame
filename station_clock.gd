extends Node3D
# A shared game clock drives the station dial. Local +Z faces the square.
var clock: Node
var hour: MeshInstance3D
var minute: MeshInstance3D
var last := -1

func _ready() -> void:
	var face := CylinderMesh.new()
	face.height = 0.13
	face.top_radius = 1.68
	face.bottom_radius = 1.68
	face.radial_segments = 40
	face.rings = 0
	var dial := MeshInstance3D.new()
	dial.mesh = face
	dial.rotation.x = PI/2
	dial.material_override = preload("res://surface_materials.gd").surface("plain",Color("#15293e"))
	add_child(dial)
	var marks := MultiMesh.new()
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.mesh = BoxMesh.new()
	marks.instance_count = 12
	for i in 12:
		var rot := Basis(Vector3.BACK,-TAU*i/12)
		var size := Vector3(0.095,0.28 if i%3==0 else 0.15,0.045)
		marks.set_instance_transform(i,Transform3D(rot*Basis.from_scale(size),rot*Vector3(0,1.42,0.09)))
	var ticks := MultiMeshInstance3D.new()
	ticks.multimesh = marks
	ticks.material_override = preload("res://surface_materials.gd").surface("light",Color("#ffdd96"))
	add_child(ticks)
	hour = _hand(0.85,0.13,"#ffb456")
	minute = _hand(1.25,0.085,"#fff4d8")

func _hand(length: float, width: float, tint: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width,length,0.04)
	var hand := MeshInstance3D.new()
	hand.mesh = mesh
	hand.material_override = preload("res://surface_materials.gd").surface("light",Color(tint))
	add_child(hand)
	return hand

func _process(_delta: float) -> void:
	var now := floori(clock.minutes)
	if now==last:
		return
	last = now
	hour.rotation.z = -TAU*(now%720)/720.0
	minute.rotation.z = -TAU*(now%60)/60.0
	hour.position = hour.basis.y*0.425+Vector3.BACK*0.13
	minute.position = minute.basis.y*0.625+Vector3.BACK*0.19
