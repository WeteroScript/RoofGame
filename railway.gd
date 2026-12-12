extends RefCounted
const Train = preload("res://sapsan.gd")
const Gate = preload("res://station_gate.gd")
const Materials = preload("res://surface_materials.gd")

func build(world: Node3D, clock: Node) -> void:
	var dial := preload("res://station_clock.gd").new()
	dial.clock = clock
	dial.position = Vector3(-51,5.68,119.04)
	dial.rotation.y = PI
	world.add_child(dial)
	world.add_child(preload("res://station_people.gd").new())
	# Entrance gates on the existing concourse, clear of the terminal walls.
	for i in 6:
		var x := -51.0+(i-2.5)*1.8
		world._box(Vector3(x,0.65,144),Vector3(0.65,1.30,1.10),"#86989b",true)
		world._box(Vector3(x,1.31,143.80),Vector3(0.38,0.04,0.38),"#243740")
		if i==5:
			break
		var gate := Gate.new()
		gate.position = Vector3(x+0.33,0,144)
		world.add_child(gate)
	# Fixed barriers between the lanes and the sides of the concourse.
	for x in [-58.25,-43.75]:
		world._box(Vector3(x,0.60,144),Vector3(4.85,1.20,0.12),"#34576a",true)
	for x in [-55.2,-46.8]:
		world._box(Vector3(x,2.1,147.2),Vector3(0.18,4.2,0.20),"#36434a",true)
	world._box(Vector3(-51,3.55,147.2),Vector3(8.35,1.65,0.20),"#243740")
	var board := Label3D.new()
	board.position = Vector3(-51,3.55,147.08)
	board.rotation.y = PI
	board.font_size = 54
	board.pixel_size = 0.0065
	board.modulate = Color("#ffd487")
	board.outline_size = 3
	world.add_child(board)
	world._flush_geometry()
	# Short scenic route beyond the city; keep the track clear of scenery.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7832
	for chunk in 13:
		var east := -117.0-chunk*190.0
		var west := east-190.0
		var middle := (east+west)*0.5
		# The original city's ground already reaches x=-202.5.
		var terrain_east := minf(east,-202.5)
		if terrain_east>west:
			world._box(Vector3((terrain_east+west)*0.5,-0.28,158),Vector3(terrain_east-west,0.50,110),"#89905e",true)
		world._box(Vector3(middle,0.01,158),Vector3(190.0,0.075,3.0),"#66635c")
		for side in [-1,1]:
			world._box(Vector3(middle,0.09,158+side*0.76),Vector3(190.0,0.07,0.065),"#9ca8a7")
		for i in 95:
			world._box(Vector3(west+1.0+i*2.0,0.058,158),Vector3(0.155,0.035,2.25),"#654c3d")
		if chunk<3:
			for side in [-1,1]:
				world._box(Vector3(middle,0.02,158+side*17),Vector3(190,0.08,7),"#50555a")
				for i in 6:
					var height := rng.randf_range(8,19)
					var x := west+16+i*30
					var z: float = 158+side*32
					if x>-202.5:
						continue
					world._box(Vector3(x,height*0.5,z),Vector3(18,height,13),"#b7b6a5",true)
					for level in floori(height/3.0):
						for bay in [-5,0,5]:
							world._box(Vector3(x+bay,1.7+level*3,z-side*6.53),Vector3(2.0,1.4,0.09),"#536a73")
		else:
			for i in 55:
				var x := rng.randf_range(west+2,east-2)
				var side := -1.0 if i%2==0 else 1.0
				var z := 158+side*rng.randf_range(6.5,50.0)
				var height := rng.randf_range(5.5,11.0)
				world._pole(Vector3(x,height*0.32,z),height*0.64,0.16,"#68685a")
				world._instance("leaves","#66834e" if i%3==0 else "#76904d",Vector3(x,height*0.73,z),Vector3(height*0.48,height*0.61,height*0.48))
		# Flush each chunk separately so frustum and distance culling stay useful.
		var before := world.get_child_count()
		world._flush_geometry()
		for i in range(before,world.get_child_count()):
			var batch := world.get_child(i) as MultiMeshInstance3D
			if batch!=null:
				batch.visibility_range_end = 750.0
	# A simple terminus with a safe game exit platform.
	world._box(Vector3(Train.END_X,0.12,151),Vector3(110,0.28,5),"#c4c0af",true)
	world._flush_geometry()
	var train := Train.new()
	train.name = "Sapsan"
	train.clock = clock
	train.board = board
	var hall_board := board.duplicate() as Label3D
	hall_board.position = Vector3(-51,6.1,132.88)
	world._box(Vector3(-51,6.1,133.0),Vector3(8.35,1.65,0.20),"#243740")
	world._flush_geometry()
	world.add_child(hall_board)
	train.hall_board = hall_board
	world.add_child(train)
