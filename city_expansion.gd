extends RefCounted

const Interaction = preload("res://district_interaction.gd")
const Skyline = preload("res://skyline.gd")
const Tools = preload("res://lock_tools.gd")

var world: Node3D

func build(target: Node3D) -> void:
	world = target
	# Roads link the Soviet courtyard, the shop and both new districts.
	road(Vector3(61,-0.009,-13), Vector3(12,0.048,110))
	road(Vector3(22,0,-53), Vector3(111,0.05,10))
	road(Vector3(126,-0.004,-12), Vector3(125,0.05,10))
	for z in range(-65,40,5):
		world._box(Vector3(61,0.035,z),Vector3(0.13,0.012,2.4),"#d0ccb4")
	for x in [9,40,82]:
		for z in range(-57,-48):
			world._box(Vector3(x,0.037,z),Vector3(3.0,0.014,0.39),"#deddd1")

	district("НОВЫЕ ЖК", Vector3(10,0,-77), Vector2(102,34))
	for x in [-25,12,46]:
		residential_block(Vector3(x,0,-79), 7 + int(x == 12) * 2)
	for x in [-38,-7,26,54]:
		world._tree(Vector3(x,0,-66),5.0)
		world._bench(Vector3(x,0,-63),0.0)

	district("НЕБОСКРЁБЫ", Vector3(132,0,-12), Vector2(121,110))
	Skyline.new().build(self)
	bridge()
	for x in [81,115,143,184]:
		world._bench(Vector3(x,0,-5),0.0)
		world._tree(Vector3(x,0,-4),4.8)
	shop(Vector3(65,0,-39))
	station()

func road(at: Vector3, dimensions: Vector3) -> void:
	world._box(at,dimensions,"#50555a")

func district(title: String, at: Vector3, size: Vector2) -> void:
	world._box(at + Vector3.DOWN * 0.02,Vector3(size.x,0.073,size.y),"#b7b6a5")
	add_sign(title, at + Vector3(0,2.8,size.y/2-2), 0.019)

func residential_block(at: Vector3, levels: int) -> void:
	var height := levels * 3.05
	var width := 23.0
	var depth := 15.0
	var frame := "#c9c4af"
	var glazing := "#487574"
	var lobby_height := 6.1
	world._box(at + Vector3(0,(height+lobby_height)/2,0),
		Vector3(width,height-lobby_height,depth),frame,true)
	residential_lobby(at, width, depth, lobby_height)
	for side in [-1,1]:
		for level in range(2,levels):
			var y := 1.65 + level * 3.05
			world._box(at + Vector3(0,y,side*7.52),Vector3(width-0.8,2.5,0.06),glazing)
			world._box(at + Vector3(side*(width/2+0.02),y,0),Vector3(0.06,2.5,depth-0.8),glazing)
		for bay in range(1,8):
			world._box(at + Vector3((bay/8.0-0.5)*width,(height+lobby_height)/2,side*7.57),Vector3(0.09,height-lobby_height,0.045),frame)
		world._box(at + Vector3(0,height+0.40,side*7.43),Vector3(width,0.8,0.14),frame,true)
		world._box(at + Vector3(side*(width/2-0.07),height+0.40,0),Vector3(0.14,0.8,depth),frame,true)
	world._box(at + Vector3(0,height+1.15,-3.6),Vector3(5,2.3,3.8),frame,true)
	for vent in [-4,3]:
		world._box(at + Vector3(vent,height+0.36,0),Vector3(1.34,0.72,1.3),"#83908f",true)
	# The existing lift interaction is now inside the entrance hall.
	var lobby := at + Vector3(0,0,-3.65)
	var roof := at + Vector3(0,height,3.95)
	terminal(lobby + Vector3(0,1.14,-1.30), "Экспресс-лифт · на крышу", roof, "#216563")
	terminal(roof + Vector3(0,1.14,-0.9), "Экспресс-лифт · в лобби", lobby, "#216563")
	world._box(roof+Vector3(0,0.012,-0.25),Vector3(2.4,0.025,1.8),"#bd9b58")
	add_sign("ЛИФТ", lobby + Vector3(0,2.48,-1.32),0.010)

func residential_lobby(at: Vector3, width: float, depth: float, height: float) -> void:
	var stone := "#82766b"
	var wood := "#895e41"
	var dark := "#383331"
	var warm := "#ffdb9d"
	var window := "#dbf4fa"
	if not world._materials.has(window):
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(0.76,0.87,0.89,0.25)
		world._materials[window] = glass
	world._box(at+Vector3(0,-0.075,0),Vector3(width,0.16,depth),dark,true)
	world._box(at+Vector3(0,height/2,-7.40),Vector3(width,height,0.2),stone,true)
	for side in [-1,1]:
		world._box(at+Vector3(side*(width/2-0.1),height/2,0),Vector3(0.2,height,depth),stone,true)
		var pane_width := width/2-1.6
		world._box(at+Vector3(side*(1.6+pane_width/2),height/2,7.44),
			Vector3(pane_width,height,0.11),window,true)
		for bay in range(5):
			world._box(at+Vector3(side*(1.64+bay*2.39),height/2,7.50),Vector3(0.12,height,0.15),dark)
		world._box(at+Vector3(side*4.85,1.43,-6.76),Vector3(5.5,2.86,0.16),wood)
		for slat in range(18):
			world._box(at+Vector3(side*(2.25+slat*0.30),1.43,-6.661),
				Vector3(0.035,2.85,0.026),"#a17350")
		world._box(at+Vector3(side*4.85,2.92,-6.64),Vector3(5.5,0.07,0.08),warm)
		world._box(at+Vector3(side*7,4.2,0),Vector3(0.06,0.04,9.5),warm)
	world._box(at+Vector3(0,4.41,7.44),Vector3(3.21,3.38,0.11),window,true)
	world._box(at+Vector3(0,2.70,7.53),Vector3(3.26,0.10,0.15),dark)
	world._box(at+Vector3(-4.3,0.57,-1.5),Vector3(3.5,1.14,0.86),dark,true)
	world._box(at+Vector3(-4.3,0.13,-1.045),Vector3(3.4,0.075,0.048),warm)
	for depth_offset in [-1.4,1.8]:
		world._box(at+Vector3(5.7,0.31,depth_offset),Vector3(2.5,0.62,0.93),wood,true)
		world._box(at+Vector3(5.7,0.68,depth_offset+0.38),Vector3(2.5,0.62,0.25),wood,true)
	world._box(at+Vector3(5.7,0.21,0.25),Vector3(1.02,0.42,0.7),dark,true)
	world._box(at+Vector3(0,1.16,-5.27),Vector3(2.29,2.33,0.21),stone)
	for side in [-1,1]:
		world._box(at+Vector3(side*0.49,1.11,-5.13),Vector3(0.97,2.22,0.08),dark)
	var lamp := OmniLight3D.new()
	lamp.position = at+Vector3(0,4.5,-1)
	lamp.light_color = Color(warm)
	lamp.light_energy = 1.15
	lamp.omni_range = 14
	world.add_child(lamp)


func bridge() -> void:
	var half_width := 8.0 * Skyline.BRIDGE_TOWER_SCALE
	var left := Skyline.WEST_AT + Vector3(half_width,Skyline.WEST_ROOF,0)
	var right := Skyline.SPIRAL_AT + Vector3(-half_width,Skyline.SPIRAL_ROOF,0)
	var span := right - left
	var basis := Basis(Vector3.BACK,atan2(span.y,span.x))
	var deck := (left+right)*0.5
	sloped_box(deck-basis.y*0.16,Vector3(span.length()+0.06,0.32,6.84),"#636e72",basis)
	for side in [-1,1]:
		sloped_box(deck+basis.y*0.56+Vector3(0,0,side*3.35),Vector3(span.length()+0.06,1.12,0.12),"#34576a",basis)


func shop(at: Vector3) -> void:
	world._box(at+Vector3(0,3.8,0),Vector3(17,0.35,11),"#ad6332",true)
	world._box(at+Vector3(0,-0.02,0),Vector3(16,0.10,10),"#ae9374")
	world._box(at+Vector3(0,1.85,-5.1),Vector3(17,3.7,0.22),"#ceab82",true)
	for side in [-1,1]:
		world._box(at+Vector3(side*8.34,1.85,0),Vector3(0.28,3.7,10),"#ceab82",true)
		world._box(at+Vector3(side*4.85,1.48,5),Vector3(6.8,2.95,0.18),"#527675",true)
	world._box(at+Vector3(0,3.13,5.08),Vector3(16.7,0.62,0.3),"#ad6332")
	add_sign("МАГАЗИН ИНСТРУМЕНТОВ",at+Vector3(0,3.16,5.27),0.015)
	var catalog := Tools.COVER.keys() + Tools.LOCK.keys()
	for i in catalog.size():
		var item: String = catalog[i]
		var title := Tools.label_for(item)
		var stage_label := "Защита замка" if i < Tools.COVER.size() else "Механизм замка"
		var x := -6.0 + (i % 5) * 3.0
		var z := -3.1 if i < 5 else 0.9
		var stand := at+Vector3(x,0.72,z)
		world._box(stand+Vector3(0,-0.36,0),Vector3(1.9,0.72,0.78),"#664c3d",true)
		var display := terminal(stand+Vector3(0,0.38,0),title+" · "+stage_label,Vector3.ZERO,"#365c59")
		var sample_color := "#d0a269" if i % 2 == 0 else "#acc6c3"
		world._box(stand+Vector3(0,0.75,0),Vector3(0.18+0.08*(i%4),0.17,0.18),sample_color)
		if i in [0,1,2,6,9]:
			world._box(stand+Vector3(0,0.87,0),Vector3(0.48,0.085,0.12),"#666f6d")
		display.tool = item
		add_sign(title,stand+Vector3(0,0.40,0.22),0.007)
	var light := OmniLight3D.new()
	light.position = at+Vector3(0,3.3,0)
	light.omni_range = 14
	light.light_energy = 0.65
	world.add_child(light)

func station() -> void:
	world._box(Vector3(-7,0.004,-89),Vector3(4,0.07,29),"#c9bfab")
	world._box(Vector3(1,0.007,-103),Vector3(19,0.07,4),"#c9bfab")
	var at := Vector3(9,0,-108)
	world._box(at+Vector3(0,0.01,2),Vector3(35,0.06,25),"#b7b6a5")
	world._box(at+Vector3(0,3.9,0),Vector3(30,0.34,10),"#4c6871",true)
	for x in [-14,14]:
		world._box(at+Vector3(x,1.9,0),Vector3(0.32,3.8,9),"#d4ccb9",true)
	for x in [-10,-5,5,10]:
		for z in [-4,4]:
			world._box(at+Vector3(x,1.9,z),Vector3(0.32,3.8,0.32),"#d4ccb9",true)
	add_sign("ЖЕЛЕЗНОДОРОЖНАЯ СТАНЦИЯ",at+Vector3(0,3.9,5.03),0.018)
	for z in [-119,-130]:
		world._box(Vector3(9,0.01,z),Vector3(110,0.075,3),"#66635c")
		for side in [-1,1]:
			world._box(Vector3(9,0.09,z+side*0.76),Vector3(110,0.07,0.065),"#9ca8a7")
		for x in range(-45,64,2):
			world._box(Vector3(x,0.058,z),Vector3(0.155,0.035,2.25),"#654c3d")
	for z in [-115,-125]:
		world._box(Vector3(9,0.105,z),Vector3(94,0.27,4.4),"#c4c0af",true)
		world._box(Vector3(9,0.251,z-2.02),Vector3(93,0.022,0.19),"#e7b852")
		for x in [-25,-9,4,23,39]:
			world._box(Vector3(x,1.65,z),Vector3(0.14,2.8,0.14),"#4a626c",true)
			world._bench(Vector3(x+2,0.24,z+0.6),0.0)
		world._box(Vector3(7,3.03,z),Vector3(68,0.18,3.45),"#557789",true)
	# Ramps meet the raised platform and the crossing deck at their edges.
	platform_ramp(Vector3(9,0.105,-111.8))
	platform_ramp(Vector3(52,0.10,-111.8))
	# Level pedestrian crossing at the east end of the platforms.
	world._box(Vector3(52,0.105,-120),Vector3(4,0.25,14.4),"#8c8981",true)
	for x in [-13,0,13,26]:
		world._tree(Vector3(x,0,-98),4.7)

func platform_ramp(at: Vector3) -> void:
	var basis := Basis(Vector3.RIGHT, atan2(0.27, 2.0))
	sloped_box(at-basis.y*0.06,Vector3(3.6,0.12,2.02),"#a9a69a",basis)

func sloped_box(center: Vector3, dimensions: Vector3, tint: String, basis: Basis) -> void:
	world._instance("box", tint, center, dimensions, basis)
	var body := StaticBody3D.new()
	body.position = center
	body.basis = basis
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	world.add_child(body)


func terminal(at: Vector3, caption: String, destination: Vector3, tint: String) -> StaticBody3D:
	var button := Interaction.new()
	button.caption = caption
	button.destination = destination
	button.position = at
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.65,0.55,0.35)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	button.add_child(collider)
	world.add_child(button)
	world._box(at, shape.size,tint)
	return button

func add_sign(caption: String, at: Vector3, text_size: float) -> void:
	var label := Label3D.new()
	label.position = at
	label.text = caption
	label.pixel_size = text_size
	label.font_size = 36
	label.outline_size = 6
	label.modulate = Color("#fff4d8")
	label.no_depth_test = false
	world.add_child(label)
