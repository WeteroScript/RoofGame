extends Node3D
## Articulated physics drives the original skinned mesh during an impact.
const Materials = preload("res://surface_materials.gd")
var torso: RigidBody3D
var bodies: Array[RigidBody3D] = []
var _rig: Skeleton3D
var _bone_bodies := {}
var _bone_offsets := {}
var _rest_time := 0.0

func build(at: Vector3, yaw: float, motion: Vector3, avatar: Node3D = null) -> void:
	if avatar!=null and _build_skinned(avatar,motion):
		return
	var axes := Basis(Vector3.UP,yaw)
	torso = _part(at+Vector3.UP*1.17,Vector3(0.42,0.50,0.25),"#303940",motion,axes)
	var head := _part(at+Vector3.UP*1.61,Vector3(0.24,0.27,0.24),"#b48b69",motion,axes)
	_joint(torso,head,at+Vector3.UP*1.43)
	for side in [-1,1]:
		var arm_at := at+axes*Vector3(side*0.30,1.14,0)
		var arm := _part(arm_at,Vector3(0.13,0.57,0.15),"#b48b69",motion,axes)
		_joint(torso,arm,at+axes*Vector3(side*0.23,1.38,0))
		var leg_at := at+axes*Vector3(side*0.11,0.51,0)
		var leg := _part(leg_at,Vector3(0.18,0.83,0.20),"#344e74",motion,axes)
		_joint(torso,leg,at+axes*Vector3(side*0.11,0.90,0))
	torso.angular_velocity = Vector3.ZERO

func _part(at: Vector3, dimensions: Vector3, color: String, motion: Vector3, axes: Basis, draw_mesh := true) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = 3.0
	body.collision_layer = 0
	body.collision_mask = 1
	body.continuous_cd = true
	body.linear_damp = 0.55
	body.angular_damp = 1.8
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.85
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	if draw_mesh:
		var mesh := BoxMesh.new()
		mesh.size = dimensions
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		visual.material_override = Materials.surface("plain",Color(color),false)
		body.add_child(visual)
	add_child(body)
	body.global_transform = Transform3D(axes,at)
	body.linear_velocity = motion
	bodies.append(body)
	return body

func _joint(a: RigidBody3D,b: RigidBody3D,at: Vector3) -> void:
	var joint := PinJoint3D.new()
	add_child(joint)
	joint.global_position = at
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)
	joint.exclude_nodes_from_collision = true


func _build_skinned(avatar: Node3D, motion: Vector3) -> bool:
	var original := avatar.get_node_or_null("VisualRoot") as Node3D
	if original==null:
		return false
	var rigs := original.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():
		return false
	var source := rigs[0] as Skeleton3D
	var links := {
		"Spine":["Chest",0.30],
		"Chest":["Head",0.32],
		"Head":["",0.23],
		"UpperArm_L":["LowerArm_L",0.13],"LowerArm_L":["Hand_L",0.12],
		"UpperArm_R":["LowerArm_R",0.13],"LowerArm_R":["Hand_R",0.12],
		"UpperLeg_L":["LowerLeg_L",0.18],"LowerLeg_L":["Foot_L",0.15],
		"UpperLeg_R":["LowerLeg_R",0.18],"LowerLeg_R":["Foot_R",0.15]
	}
	if source.find_bone("Spine")<0 or source.find_bone("Chest")<0:
		return false
	var visual := original.duplicate(0) as Node3D
	add_child(visual)
	visual.global_transform = original.global_transform
	visual.show()
	for animation in visual.find_children("*","AnimationPlayer",true,false):
		animation.stop()
		animation.active = false
	for attachment in visual.find_children("*","BoneAttachment3D",true,false):
		attachment.hide()
	var copies := visual.find_children("*","Skeleton3D",true,false)
	_rig = copies[0] as Skeleton3D
	for i in source.get_bone_count():
		_rig.set_bone_pose(i,source.get_bone_pose(i))
	var poses := {}
	for i in source.get_bone_count():
		poses[i] = source.global_transform*source.get_bone_global_pose(i)
	for name in links:
		var id := source.find_bone(name)
		if id<0:
			continue
		var pose: Transform3D = poses[id]
		var child := source.find_bone(links[name][0])
		var endpoint: Vector3 = (poses[child] as Transform3D).origin if child>=0 else pose.origin+pose.basis.y.normalized()*0.22
		var axis := endpoint-pose.origin
		var length := clampf(axis.length(),0.12,0.65)
		if axis.length_squared()<0.0001:
			axis = Vector3.UP
		var up := axis.normalized()
		var reference := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT))<0.92 else Vector3.FORWARD
		var z := reference.cross(up).normalized()
		var basis := Basis(up.cross(z).normalized(),up,z)
		var width: float = links[name][1]
		var body := _part(pose.origin+axis*0.5,Vector3(width,length,width*0.85),"#000000",motion,basis,false)
		_bone_bodies[id] = body
		_bone_offsets[id] = body.global_transform.affine_inverse()*pose
		if name=="Spine":
			torso = body
	# Join each segment to the nearest physically simulated ancestor.
	for id in _bone_bodies:
		var parent := source.get_bone_parent(id)
		while parent>=0 and not _bone_bodies.has(parent):
			parent = source.get_bone_parent(parent)
		if parent>=0:
			_joint(_bone_bodies[parent],_bone_bodies[id],(poses[id] as Transform3D).origin)
		elif _bone_bodies[id]!=torso:
			_joint(torso,_bone_bodies[id],(poses[id] as Transform3D).origin)
	# Carry the pelvis/root with the torso so the skin does not stretch back
	# toward the original standing position.
	var root_id := source.get_bone_parent(source.find_bone("Spine"))
	while root_id>=0 and not _bone_bodies.has(root_id):
		_bone_bodies[root_id] = torso
		_bone_offsets[root_id] = torso.global_transform.affine_inverse()*(poses[root_id] as Transform3D)
		root_id = source.get_bone_parent(root_id)
	return true

func _process(_delta: float) -> void:
	if not is_instance_valid(_rig):
		return
	var inverse := _rig.global_transform.affine_inverse()
	for id in _rig.get_bone_count():
		if _bone_bodies.has(id):
			var body: RigidBody3D = _bone_bodies[id]
			_rig.set_bone_global_pose(id,inverse*body.global_transform*_bone_offsets[id])

func settled(delta: float) -> bool:
	for body in bodies:
		if not body.sleeping and (body.linear_velocity.length()>0.22 or body.angular_velocity.length()>0.35):
			_rest_time = 0.0
			return false
	_rest_time += delta
	return _rest_time>=1.0
