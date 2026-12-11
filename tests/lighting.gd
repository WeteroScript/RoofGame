extends SceneTree

var failed := false

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world = preload("res://world.tscn").instantiate()
	root.add_child(world)
	var clock = world.game_clock
	clock.set_process(false)
	check(clock.sky.sky_cover == preload("res://daylight.gd").cloud_cover(),"Cloud texture reuse")
	clock.minutes = 720
	clock.update_lighting()
	var noon: float = clock.sun.light_energy
	var noon_glow: float = clock.warm_windows.emission_energy_multiplier
	check(clock.sun.shadow_enabled and not clock.lamps[0].visible,"Day lighting")
	clock.minutes = 1080
	clock.update_lighting()
	check(clock.sky.sky_horizon_color.r > clock.sky.sky_horizon_color.b,"Warm sunset")
	clock.minutes = 0
	clock.update_lighting()
	check(not clock.sun.shadow_enabled and clock.lamps[0].visible,"Night lighting")
	check(clock.warm_windows.emission_energy_multiplier > noon_glow,"Window illumination")
	check(clock.sun.light_energy < noon,"Reduced night sun")
	var grounds := world.find_children("Ground_*","MeshInstance3D",false,false)
	check(grounds.size()>0,"Missing ground meshes")
	for ground in grounds:
		var arrays: Array = ground.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for i in points.size():
			check(uv[i].is_equal_approx(Vector2(points[i].x,points[i].z)),"Ground UV mismatch")
		var faces: PackedVector3Array = ground.mesh.get_faces()
		for i in range(0,faces.size(),3):
			check(Plane(faces[i],faces[i+1],faces[i+2]).normal.y>0.99,"Ground faces down")
	var road = world.get_node("Ground_50555a").material_override
	check(road.normal_enabled and road.normal_texture != null,"Missing asphalt relief")
	print("LIGHTING TEST: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
