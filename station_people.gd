extends Node3D
## Decorative travellers. Keep the central aisle, ramps and gates free.
const Materials = preload("res://surface_materials.gd")
const SPOTS := [
	Vector3(-58.6,0.03,122.34), Vector3(-43.8,0.03,122.34),
	Vector3(-56.2,0.03,134.24), Vector3(-66,0.24,151.8),
	Vector3(-35,0.24,151.8)
]
const PALETTE := ["#dc8546","#475d95","#953d55","#3b6a60","#bc9047"]
var visitors: Array[Node3D] = []
var next_check := 0.0

func _process(delta: float) -> void:
	next_check -= delta
	if next_check>0:
		return
	next_check = 0.45
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player==null:
		return
	var near := player.global_position.distance_squared_to(Vector3(-51,0,139))<3600
	if not near and visitors.is_empty():
		return
	if visitors.is_empty():
		for i in SPOTS.size():
			_traveller(i)
	for visitor in visitors:
		var close := near and player.global_position.distance_squared_to(visitor.global_position)<1156
		visitor.visible = close
		visitor.process_mode = Node.PROCESS_MODE_INHERIT if close else Node.PROCESS_MODE_DISABLED

func _traveller(i: int) -> void:
	var model := preload("res://sandbox_npc_animated.glb").instantiate() as Node3D
	model.position = SPOTS[i]
	model.rotation.y = (-0.12+0.07*i) if i!=2 else PI
	model.scale = Vector3.ONE*(0.92+0.036*i)
	add_child(model)
	visitors.append(model)
	var animation := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if animation:
		for clip in animation.get_animation_list():
			if clip.ends_with("Idle"):
				animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				animation.play(clip)
				animation.seek(0.39*i,true)
				break
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bag := MeshInstance3D.new()
	bag.mesh = BoxMesh.new()
	bag.scale = Vector3(0.36,0.46,0.18)
	bag.position = Vector3(0,1.18,-0.23)
	bag.material_override = Materials.surface("fabric",Color(PALETTE[i]),false)
	model.add_child(bag)
