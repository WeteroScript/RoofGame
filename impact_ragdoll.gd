extends Node3D
## Short physical game ragdoll, used instead of the animated avatar during impacts.
const Materials = preload("res://surface_materials.gd")
var torso: RigidBody3D
var bodies: Array[RigidBody3D] = []

func build(at: Vector3, yaw: float, motion: Vector3) -> void:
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
	torso.angular_velocity = Vector3(1.7,0.7,1.0)

func _part(at: Vector3, dimensions: Vector3, color: String, motion: Vector3, axes: Basis) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = 3.0
	body.collision_layer = 0
	body.collision_mask = 1
	body.continuous_cd = true
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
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
