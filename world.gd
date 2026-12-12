extends Node3D

const HOUSES := {
	9: preload("res://buildings/house_9.tscn"),
	12: preload("res://buildings/house_12.tscn"),
	16: preload("res://buildings/house_16.tscn"),
}
const Player = preload("res://player.gd")
const Materials = preload("res://surface_materials.gd")
const GameClock = preload("res://game_clock.gd")
const Railway = preload("res://railway.gd")
var game_clock := GameClock.new()
var city_lights := preload("res://city_lights.gd").new()

enum Surface { PAVEMENT, LAWN, CURB, PATH, PLAYGROUND, ROAD, BUILDING }

var _surfaces: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _geometry := {}
var _primitives := {}
var _materials := {}
var _obstacles := StaticBody3D.new()


var staged := false
var progress: Callable

func _ready() -> void:
	if not staged:
		build_city()

func build_city() -> void:
	_rng.seed = 198609
	_obstacles.name = "CourtyardCollision"
	add_child(_obstacles)
	_daylight()
	if staged: await progress.call(44,"Дворы и освещение")
	_terrain()
	_playground()
	_street_furniture()
	_plantings()
	_surroundings()
	var expansion := preload("res://city_expansion.gd").new()
	await expansion.build(self)
	if staged: await progress.call(77,"Панельные дома")
	_add_house(9, Vector3(-36, 0, 0), PI / 2)
	_add_house(12, Vector3(0, 0, -30), 0)
	_add_house(16, Vector3(36, 0, 0), -PI / 2)
	if staged: await progress.call(81,"Улицы и тротуары")
	_flush_surfaces()
	if staged: await progress.call(85,"Фасады и материалы")
	_flush_geometry()
	if staged: await progress.call(90,"Поезд и железная дорога")
	Railway.new().build(self,game_clock)
	if staged: await progress.call(96,"Персонаж и управление")
	var player := Player.new()
	player.name = "Player"
	player.position = Vector3(0, 0.12, 33)
	player.rotation.y = 0.0
	add_child(player)
	city_lights.player = player
	add_child(city_lights)


func _add_house(floor_count: int, at: Vector3, yaw: float, house_name := "") -> void:
	var scene: PackedScene = HOUSES[floor_count]
	var house := scene.instantiate() as Node3D
	if not house_name.is_empty():
		house.name = house_name
	house.position = at
	house.rotation.y = yaw
	add_child(house)
	if house_name.is_empty():
		city_lights.houses.append(house)
	var footprint := Vector2(house.width,16)
	if absf(sin(yaw)) > 0.5:
		footprint = Vector2(footprint.y,footprint.x)
	_surface(at,footprint,"",Surface.BUILDING)


func _daylight() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_cover = preload("res://daylight.gd").cloud_cover()
	sky_mat.sky_curve = 0.24
	sky_mat.sun_angle_max = 8.0
	sky_mat.sun_curve = 0.09
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.tonemap_white = 4.0
	env.fog_enabled = true
	env.fog_sky_affect = 0.12
	env.fog_sun_scatter = 0.16
	env.fog_aerial_perspective = 0.42
	var horizon := WorldEnvironment.new()
	horizon.environment = env
	add_child(horizon)
	var sunlight := DirectionalLight3D.new()
	sunlight.name = "AfternoonSun"
	sunlight.rotation_degrees = Vector3(-38, 36, 0)
	sunlight.light_color = Color("#ffead6")
	sunlight.light_energy = 0.42
	sunlight.shadow_enabled = true
	sunlight.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sunlight.directional_shadow_split_1 = 0.26
	sunlight.directional_shadow_max_distance = 92
	sunlight.directional_shadow_fade_start = 0.78
	sunlight.shadow_bias = 0.07
	sunlight.shadow_normal_bias = 1.0
	add_child(sunlight)
	game_clock.sun = sunlight
	game_clock.environment = env
	game_clock.sky = sky_mat
	game_clock.warm_windows = Materials.apartment_window("window_lit")
	add_child(game_clock)
	game_clock.update_lighting()


# Batching by primitive and paint keeps the scenery inexpensive even from the roofs.
func _instance(kind: String, paint: String, at: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	var key := kind + ":" + paint
	if not _geometry.has(key):
		_geometry[key] = []
	_geometry[key].append(Transform3D(axes * Basis.from_scale(size), at))


func _box(at: Vector3, size: Vector3, paint: String, solid := false, yaw := 0.0) -> void:
	var axes := Basis(Vector3.UP, yaw)
	_instance("box", paint, at, size, axes)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.transform = Transform3D(axes, at)
		_obstacles.add_child(collision)


func _pole(at: Vector3, height: float, radius: float, paint: String) -> void:
	_instance("tube", paint, at, Vector3(radius * 2, height, radius * 2))


func _rod(a: Vector3, b: Vector3, radius: float, paint: String) -> void:
	var direction := b - a
	var axes := Basis(Quaternion(Vector3.UP, direction.normalized()))
	_instance("tube", paint, (a + b) * 0.5, Vector3(2 * radius, direction.length(), 2 * radius), axes)


func _primitive(kind: String) -> Mesh:
	if not _primitives.has(kind):
		match kind:
			"box":
				_primitives[kind] = BoxMesh.new()
			"tube":
				var tube := CylinderMesh.new()
				tube.height = 1
				tube.top_radius = 0.5
				tube.bottom_radius = 0.5
				tube.radial_segments = 8
				tube.rings = 0
				_primitives[kind] = tube
			"leaves":
				var crown := SphereMesh.new()
				crown.height = 1
				crown.radius = 0.5
				crown.radial_segments = 9
				crown.rings = 4
				# Keep one shared silhouette, with darker undersides and uneven leaf clusters.
				var arrays := crown.get_mesh_arrays()
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var colors := PackedColorArray()
				for i in points.size():
					var point := points[i]
					var lobe := sin(point.x*16.0+point.y*9.0)*cos(point.z*13.0-point.y*7.0)
					points[i] *= 1.0+0.15*lobe
					var light := smoothstep(-0.45,0.40,point.y+0.09*lobe)
					colors.append(Color(0.40,0.53,0.46).lerp(Color(1.0,1.0,0.83),light))
				arrays[Mesh.ARRAY_VERTEX] = points
				arrays[Mesh.ARRAY_COLOR] = colors
				var foliage := ArrayMesh.new()
				foliage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				_primitives[kind] = foliage
	return _primitives[kind]


# Keep explicit semantic groups; do not infer material from brightness.
func _surface_family(paint: String, primitive: String) -> String:
	if primitive == "leaves":
		return "foliage"
	match paint:
		"#50555a","#848580","#555d62":
			return "asphalt"
		"#c9bfab","#cfac87","#b9b6a7","#c4c0af":
			return "paving"
		"#85815f","#b6a17a","#d9bd88","#66635c":
			return "soil"
		"#89905e","#5d774f":
			return "grass"
		"#68685a","#666855":
			return "bark"
		"#b7b6a5","#99988b","#7e8580","#928d80","#a9a69a","#a9a99a","#b0a596","#afad9d","#afa08e","#cbb391","#7e8178":
			return "concrete"
		"#ceab82","#dedbd1","#d2cac0":
			return "plaster"
		"#94614e":
			return "brick"
		"#777974","#ae9374":
			return "porcelain"
		"#d0c8b7","#626667":
			return "stone"
		"#464b50","#424950","#78817a","#616967":
			return "membrane"
		"#90684c","#916c50","#be9762","#664c3d","#654c3d","#79695e":
			return "wood"
		"#705249","#3d4140","#44494b":
			return "rubber"
		"#536671","#77888d","#78949a","#536a73","#547580","#648692","#3b5d71","#42677b","#57768a","#527284","#80929a","#3d708b","#408587","#31556d","#557786","#7198aa","#527675","#34576a":
			return "glass"
		"#505d58","#607065","#535a55","#697375","#4a5355","#465c57","#4d625e","#9ca8a7","#4a626c","#557789","#36434a","#86989b","#b58a54","#636e72","#53616a","#666f6d","#acc6c3","#d0a269":
			return "metal"
		"#316e83","#529ea7":
			return "water"
		"#ffe4b2","#fff0c4","#e5dcc1":
			return "light"
		"#d0ccb4","#d5cdb2","#c4c0ab","#dcd6c6","#dbd8bb","#e4dfc9","#e7b852","#555b59","#353b40","#a9a09a":
			return "plain"
	return "painted"


func _flush_geometry() -> void:
	for key: String in _geometry:
		var parts := key.split(":")
		var paint := parts[1]
		if parts[0] == "ground":
			_ground_mesh(paint,_geometry[key])
			continue
		if not _materials.has(paint):
			var family := _surface_family(paint,parts[0])
			_materials[paint] = Materials.surface(family,Color(paint),family not in ["foliage","glass"])
		var transforms: Array = _geometry[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _primitive(parts[0])
		batch.instance_count = transforms.size()
		for i in transforms.size():
			batch.set_instance_transform(i, transforms[i])
		var prop := MultiMeshInstance3D.new()
		prop.multimesh = batch
		prop.material_override = _materials[paint]
		if paint == "#85815f":
			prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(prop)
	_geometry.clear()


# One indexed mesh per ground paint. Use absolute XZ as UV so adjacent
# rectangles from the clipping pass agree even across a narrow kerb.
func _ground_mesh(paint: String, tiles: Array) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for tile: Transform3D in tiles:
		for corner in [Vector3(-0.5,0,-0.5),Vector3(0.5,0,-0.5),Vector3(0.5,0,0.5),Vector3(-0.5,0,0.5)]:
			var p: Vector3 = tile*corner
			surface.set_normal(Vector3.UP)
			surface.set_tangent(Plane(1,0,0,-1))
			surface.set_uv(Vector2(p.x,p.z))
			surface.add_vertex(p)
		for offset in [0,1,2,0,2,3]:
			surface.add_index(index+offset)
		index += 4
	var ground := MeshInstance3D.new()
	ground.name = "Ground_"+paint.trim_prefix("#")
	ground.mesh = surface.commit()
	ground.material_override = Materials.ground_surface(_surface_family(paint,"ground"),Color(paint))
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _surface(at: Vector3, size: Vector2, paint: String, layer: Surface) -> void:
	var center := Vector2(at.x,at.z)
	_surfaces.append({"rect": Rect2(center-size*0.5,size), "paint": paint, "layer": layer})

func _flush_surfaces() -> void:
	var covered: Array[Rect2] = []
	for layer in range(Surface.BUILDING, Surface.PAVEMENT-1, -1):
		for surface in _surfaces:
			if surface.layer != layer:
				continue
			var rect: Rect2 = surface.rect
			var visible_parts: Array[Rect2] = [rect]
			for mask in covered:
				if not rect.intersects(mask):
					continue
				var next_parts: Array[Rect2] = []
				for part in visible_parts:
					next_parts.append_array(_subtract_surface(part,mask))
				visible_parts = next_parts
				if visible_parts.is_empty():
					break
			if not surface.paint.is_empty():
				for part in visible_parts:
					# Ignore sub-millimetre clipping residue before converting to world vertices.
					if minf(part.size.x,part.size.y)<0.0001:
						continue
					var center := part.get_center()
					_instance("ground",surface.paint,Vector3(center.x,0.0205,center.y),Vector3(part.size.x,1.0,part.size.y))
			covered.append(rect)
	_surfaces.clear()

func _subtract_surface(rect: Rect2, mask: Rect2) -> Array[Rect2]:
	var cut := rect.intersection(mask)
	if not cut.has_area():
		return [rect]
	var pieces: Array[Rect2] = []
	for piece in [
		Rect2(rect.position.x,rect.position.y,rect.size.x,cut.position.y-rect.position.y),
		Rect2(rect.position.x,cut.end.y,rect.size.x,rect.end.y-cut.end.y),
		Rect2(rect.position.x,cut.position.y,cut.position.x-rect.position.x,cut.size.y),
		Rect2(cut.end.x,cut.position.y,rect.end.x-cut.end.x,cut.size.y),
	]:
		if piece.has_area():
			pieces.append(piece)
	return pieces

func _terrain() -> void:
	_box(Vector3(75,-0.28,22),Vector3(555,0.5,372),"#85815f",true)
	_box(Vector3(75,-0.28,342),Vector3(555,0.5,180),"#85815f",true)
	_surface(Vector3(0,0,-1),Vector2(111,101),"#848580",Surface.PAVEMENT)
	# Worn light curbs enclose the lawns, with gaps between islands for footpaths.
	for side in [-1, 1]:
		_lawn(Vector2(18 * side, -10), Vector2(12, 14))
		_lawn(Vector2(18 * side, 10), Vector2(12, 12))
		_lawn(Vector2(40 * side, 29), Vector2(21, 14))
		_lawn(Vector2(38 * side, -31), Vector2(20, 18))
	_lawn(Vector2(0, 29), Vector2(43, 10))
	_surface(Vector3(0,0,41),Vector2(111,8),"#50555a",Surface.ROAD)
	for x in range(-52, 55, 8):
		_box(Vector3(x, 0.015, 41), Vector3(3.4, 0.018, 0.1), "#d0ccb4")
	for z in range(38, 45, 1):
		_box(Vector3(0, 0.017, z), Vector3(3.8, 0.022, 0.42), "#d5cdb2")
	# Outer boundaries leave the whole expanded map connected.
	for z in [-153, 422]:
		_fence(Vector3(-164,0,z),Vector3(316,0,z))
	_fence(Vector3(316,0,-153),Vector3(316,0,422))
	_fence(Vector3(-164,0,-153),Vector3(-164,0,103))
	_fence(Vector3(-164,0,213),Vector3(-164,0,422))


func _lawn(center: Vector2, size: Vector2) -> void:
	var at := Vector3(center.x, 0.028, center.y)
	_surface(at,size,"#89905e",Surface.LAWN)
	for side in [-1, 1]:
		_surface(at+Vector3(side*size.x*0.5,0,0),Vector2(0.17,size.y),"#b7b6a5",Surface.CURB)
		_surface(at+Vector3(0,0,side*size.y*0.5),Vector2(size.x,0.17),"#b7b6a5",Surface.CURB)


func _fence(a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	var along_x := is_equal_approx(a.z, b.z)
	var spans := ceili(length / 2.8)
	for i in spans + 1:
		var p := a.lerp(b, float(i) / spans)
		_box(p + Vector3.UP * 0.8, Vector3(0.14, 1.6, 0.14), "#505d58")
	for height in [0.36, 1.36]:
		var size := Vector3(length, 0.09, 0.07) if along_x else Vector3(0.07, 0.09, length)
		_box((a + b) / 2 + Vector3.UP * height, size, "#607065")
	var barrier := Vector3(length, 2.5, 0.15) if along_x else Vector3(0.15, 2.5, length)
	var fence_shape := BoxShape3D.new()
	fence_shape.size = barrier
	var fence_collision := CollisionShape3D.new()
	fence_collision.position = (a + b) / 2 + Vector3.UP * 1.25
	fence_collision.shape = fence_shape
	_obstacles.add_child(fence_collision)


func _playground(at := Vector3.ZERO, area := Vector2(16,23)) -> void:
	_surface(at,area,"#b6a17a",Surface.PLAYGROUND)
	# A painted Soviet climbing dome, with staggered polygon rings.
	var rings := [Vector2(2.4, 0.1), Vector2(2.05, 1.25), Vector2(1.15, 2.28), Vector2(0.12, 2.62)]
	var hub := at + Vector3(-2.8, 0, -3)
	for level in rings.size() - 1:
		for i in 8:
			var angle := i * TAU / 8 + level * TAU / 16
			var p := hub + Vector3(cos(angle) * rings[level].x, rings[level].y, sin(angle) * rings[level].x)
			for offset in [-1, 1]:
				var angle2: float = angle + offset * TAU / 16
				var q := hub + Vector3(cos(angle2) * rings[level + 1].x, rings[level + 1].y, sin(angle2) * rings[level + 1].x)
				_rod(p, q, 0.044, "#b16b44" if level % 2 == 0 else "#517e84")
			var next := angle + TAU / 8
			_rod(p, hub + Vector3(cos(next) * rings[level].x, rings[level].y, sin(next) * rings[level].x), 0.044, "#d5a45d")
	# Paired A-frames, steel crossbar and rubber swing seats.
	for x in [1.0, 6.2]:
		for z in [2.8, 5.8]:
			_rod(at + Vector3(x, 0, z), at + Vector3(x, 3, 4.3), 0.072, "#578984")
	_rod(at + Vector3(0.85, 3, 4.3), at + Vector3(6.35, 3, 4.3), 0.085, "#ca994b")
	for x in [2.4, 4.8]:
		for dx in [-0.32, 0.32]:
			_rod(at + Vector3(x + dx, 0.57, 4.25), at + Vector3(x + dx, 2.95, 4.3), 0.015, "#535a55")
		_box(at + Vector3(x, 0.55, 4.25), Vector3(0.77, 0.11, 0.38), "#705249", true)
	for z in [4.0, 7.5]:
		_box(at + Vector3(-4.4, 0.17, z), Vector3(4, 0.29, 0.17), "#be9762", true)
	for x in [-6.4, -2.4]:
		_box(at + Vector3(x, 0.17, 5.75), Vector3(0.17, 0.29, 3.65), "#698780", true)
	_box(at + Vector3(-4.4, 0.065, 5.75), Vector3(3.8, 0.09, 3.38), "#d9bd88")


func _street_furniture() -> void:
	for z in [-11.0, 2.0, 13.0]:
		for side in [-1, 1]:
			var x: float = 12.8 * side
			_bench(Vector3(x, 0, z), side * PI / 2)
	for x in [-21, 0, 21]:
		_bench(Vector3(x, 0, 24.8), 0)
	for p in [Vector2(-25, 11), Vector2(-12, -18), Vector2(12, -18), Vector2(25, 11), Vector2(-20, 33), Vector2(20, 33)]:
		var base := Vector3(p.x, 0, p.y)
		_pole(base + Vector3.UP * 2.6, 5.2, 0.095, "#697375")
		_rod(base + Vector3.UP * 5.15, base + Vector3(0.75, 5.4, 0), 0.06, "#697375")
		_box(base + Vector3(0.86, 5.42, 0), Vector3(0.86, 0.16, 0.42), "#4a5355")
		_box(base + Vector3(0.86, 5.32, 0), Vector3(0.63, 0.07, 0.32), "#e5dcc1")
		var lamp := OmniLight3D.new()
		lamp.position = base+Vector3(0.86,5.15,0)
		lamp.omni_range = 9.0
		lamp.light_color = Color("#ffcf90")
		lamp.light_energy = 2.4
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 40.0
		lamp.distance_fade_length = 18.0
		lamp.visible = false
		add_child(lamp)
		game_clock.lamps.append(lamp)
	for i in 6:
		_car(Vector3(-34 + i * 12, 0, 34.6), ["#768a88", "#a87654", "#9c9b82", "#738298", "#aa9474", "#7c8a73"][i])


func _bench(at: Vector3, yaw: float) -> void:
	var axes := Basis(Vector3.UP, yaw)
	for dx in [-0.86, 0.86]:
		_box(at + axes * Vector3(dx, 0.22, 0), Vector3(0.2, 0.44, 0.6), "#99988b", false, yaw)
		_box(at + axes * Vector3(dx, 0.72, 0.2), Vector3(0.07, 0.57, 0.07), "#465c57", false, yaw)
	for z in [-0.2, 0.0, 0.2]:
		_box(at + axes * Vector3(0, 0.47, z), Vector3(2.25, 0.09, 0.16), "#90684c", true, yaw)
	for y in [0.73, 0.93]:
		_box(at + axes * Vector3(0, y, 0.23), Vector3(2.25, 0.15, 0.06), "#916c50", false, yaw)


func _car(at: Vector3, paint: String) -> void:
	_box(at + Vector3.UP * 0.64, Vector3(4.1, 0.71, 1.58), paint, true)
	_box(at + Vector3(-0.15, 1.19, 0), Vector3(2.22, 0.54, 1.42), "#536671", true)
	_box(at + Vector3(-0.15, 1.47, 0), Vector3(2.22, 0.09, 1.45), paint)
	for side in [-1, 1]:
		_box(at + Vector3(-0.2, 1.19, side * 0.715), Vector3(0.12, 0.52, 0.025), paint)
		for x in [-1.28, 1.28]:
			_instance("tube", "#3d4140", at + Vector3(x, 0.34, 0.74 * side), Vector3(0.67, 0.2, 0.67), Basis(Vector3.RIGHT, PI / 2))
		_box(at + Vector3(2.055, 0.74, 0.52 * side), Vector3(0.03, 0.18, 0.35), "#e2d7b0")
		_box(at + Vector3(-2.055, 0.74, 0.53 * side), Vector3(0.03, 0.17, 0.35), "#ab5844")


func _plantings() -> void:
	for side in [-1, 1]:
		for z in [-16.0, -7.0, 9.0, 15.0]:
			_tree(Vector3(side * _rng.randf_range(17.0, 22.0), 0, z), _rng.randf_range(4.6, 6.3))
		for z in [-39, -29, -21, 22, 31]:
			_tree(Vector3(side * _rng.randf_range(43.0, 48.0), 0, z), _rng.randf_range(6.0, 8.0))
	for x in [-17, -9, 8, 18]:
		_tree(Vector3(x, 0, 30), _rng.randf_range(5.4, 6.8))
	for x in range(-49, 50, 7):
		_tree(Vector3(x, 0, 45), _rng.randf_range(5.2, 7.3))


func _tree(at: Vector3, height: float) -> void:
	var whitewash := 1.28
	var trunk_top := height*0.66
	_pole(at+Vector3.UP*(trunk_top+whitewash)*0.5,trunk_top-whitewash,height*0.026,"#68685a")
	_pole(at+Vector3.UP*whitewash*0.5,whitewash,height*0.026,"#cbc8b5")
	var trunk_shape := BoxShape3D.new()
	trunk_shape.size = Vector3(0.25,1.84,0.25)
	var trunk_collision := CollisionShape3D.new()
	trunk_collision.shape = trunk_shape
	trunk_collision.position = at+Vector3.UP*0.92
	_obstacles.add_child(trunk_collision)
	var foliage := ["#76904d", "#81984e", "#6d8b54", "#66834e", "#9a9d55", "#78964e"]
	var paint: String = foliage[_rng.randi_range(0, foliage.size() - 1)]
	for i in 6:
		var angle := i * TAU / 6 + _rng.randf_range(-0.28, 0.28)
		var offset := Vector3(cos(angle), 0, sin(angle)) * height * 0.15
		var center := at + Vector3.UP * height * _rng.randf_range(0.62, 0.82) + offset
		_rod(at + Vector3.UP * height * 0.40, center, height * 0.013, "#666855")
		var scale_factor := _rng.randf_range(0.85, 1.14)
		_instance("leaves", paint, center, Vector3(0.39, 0.54, 0.41) * height * scale_factor, Basis(Vector3.UP, angle))
	_instance("leaves", paint, at + Vector3.UP * height * 0.88, Vector3(0.38, 0.42, 0.37) * height)


func _surroundings() -> void:
	# Distant scenery stays outside the playable city boundary.
	for x in [-210, -160, -105, -55, 5, 60, 120, 173, 228, 285, 340]:
		_background_block(Vector3(x,0,-180-_rng.randf_range(0,15)),_rng.randi_range(4,8))
	for z in [-115,-75,-35,7,36]:
		_background_block(Vector3(-186,0,z),_rng.randi_range(4,8))


func _background_block(at: Vector3, levels: int, solid := false) -> void:
	var height := levels * 2.9
	var paint: String = ["#a9a99a", "#b0a596", "#afad9d"][_rng.randi_range(0, 2)]
	_box(at + Vector3.UP * height * 0.5, Vector3(27, height, 10), paint, solid)
	_box(at + Vector3.UP * height, Vector3(27.4, 0.32, 10.4), "#78817a")
	for level in levels:
		for window in 10:
			for side in [-1, 1]:
				var pos := at + Vector3(-12 + window * 2.67, 1.58 + level * 2.9, side * 5.015)
				_box(pos, Vector3(1.23, 1.32, 0.05), "#77888d")
