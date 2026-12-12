extends SceneTree

func _initialize() -> void:
	call_deferred("_measure")

func _measure() -> void:
	var total := 0
	var failed := false
	for model in ["buildings/house_9.tscn","buildings/house_12.tscn","buildings/house_16.tscn","sapsan.gd"]:
		var resource = load("res://"+model)
		var node: Node3D = resource.instantiate() if resource is PackedScene else resource.new()
		root.add_child(node)
		var triangles := 0
		var batches := 0
		var meshes := node.get_children()
		if model=="sapsan.gd":
			for bank in node._doors:
				meshes.append_array(bank.get_children())
		for child in meshes:
			if child is MultiMeshInstance3D:
				triangles += child.multimesh.mesh.get_faces().size()/3 * child.multimesh.instance_count
				batches += 1
			elif child is MeshInstance3D:
				triangles += child.mesh.get_faces().size()/3
				batches += 1
		print(model," triangles=",triangles," batches=",batches)
		total += triangles
		if triangles == 0 or (model == "sapsan.gd" and triangles > 4500):
			failed = true
		node.free()
	print("Total triangles: ",total)
	quit(1 if failed or total > 65000 else 0)
