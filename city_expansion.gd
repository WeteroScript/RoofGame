extends RefCounted

const Interaction = preload("res://district_interaction.gd")
const Skyline = preload("res://skyline.gd")
const Tools = preload("res://lock_tools.gd")

var world: Node3D

func build(target: Node3D) -> void:
	world = target
	# The ring of avenues and sidewalks connects distinct city blocks.
	avenue(Vector2(-141,-115),Vector2(350,-115))
	avenue(Vector2(-141,41),Vector2(-55,41))
	avenue(Vector2(55,41),Vector2(221,41))
	avenue(Vector2(-141,41),Vector2(-141,-220))
	avenue(Vector2(61,41),Vector2(61,-115))
	avenue(Vector2(221,41),Vector2(221,-115))
	avenue(Vector2(12,-115),Vector2(12,-174))
	avenue(Vector2(-76,-174),Vector2(105,-174))
	avenue(Vector2(221,-12),Vector2(362,-12))
	avenue(Vector2(362,-12),Vector2(362,54))
	avenue(Vector2(221,54),Vector2(362,54))
	avenue(Vector2(221,41),Vector2(221,54))
	for junction in [Vector2(61,-115), Vector2(12,-115), Vector2(221,-115), Vector2(-141,-115)]:
		crossing(junction)

	add_sign("← СТАНЦИЯ    ↑ НОВЫЕ ЖК    ДЕЛОВОЙ КВАРТАЛ →",Vector3(49,2.4,-104),0.010)
	add_sign("ТОРГОВАЯ ПЛОЩАДЬ →",Vector3(58,2.2,-67),0.012)

	add_sign("СОВЕТСКИЙ КВАРТАЛ",Vector3(49,2.1,42),0.015)
	district("НОВЫЕ ЖК", Vector3(12,0,-227), Vector2(174,89))
	for x in [-48,12,72]:
		residential_block(Vector3(x,0,-209),7 + int(x == 12) * 2)
		residential_block(Vector3(x,0,-255),8)
		walkway(Vector3(x,0.024,-189),Vector2(3.8,24))
		walkway(Vector3(x+15,0.026,-227),Vector2(4,77))
		world._lawn(Vector2(x,-230),Vector2(26,22))
		world._playground(Vector3(x,0.038,-230))
	for z in [-244,-219,-191]:
		walkway(Vector3(12,0.027,z),Vector2(161,3.8))
		for x in [-67,-32,-12,32,52,93]:
			world._tree(Vector3(x,0,z-2.5),4.8)
			world._bench(Vector3(x,0,z+3.2),0.0)

	district("ДЕЛОВОЙ КВАРТАЛ", Vector3(292,0,-12), Vector2(121,110))
	Skyline.new().build(self)
	bridge()
	for x in [241,275,303,344]:
		world._bench(Vector3(x,0,-5),0.0)
		world._tree(Vector3(x,0,-4),4.8)
	walkway(Vector3(229,0.027,-58),Vector2(4,92))
	commercial_square()
	neighborhood_blocks()
	station()

func neighborhood_blocks() -> void:
	# Two planted courtyard blocks sit between the old center and the western avenue.
	for i in 2:
		var center := Vector3(-98,0,-75+i*65)
		soviet_court(center,i)
		walkway(center+Vector3(-18,0.025,30),Vector2(39,3.6))
		walkway(center+Vector3(0,0.083,23),Vector2(2.7,17))
		walkway(center+Vector3(26,0.024,0),Vector2(27,3.6))
	walkway(Vector3(-57,0.027,-34),Vector2(3.8,125))
	# A long promenade runs along the south of the city.
	walkway(Vector3(113,0.023,76),Vector2(473,5))
	for x in range(-96,356,16):
		world._tree(Vector3(x,0,81),5.5)
		if x % 32 == 0:
			world._bench(Vector3(x,0,72),PI)
	for x in [-130,55,225,349]:
		walkway(Vector3(x,0.025,60),Vector2(4,32))

func soviet_court(center: Vector3, index: int) -> void:
	world._lawn(Vector2(center.x,center.z),Vector2(67,59))
	for z in [-22.0,22.0]:
		for x in [-15.0,15.0]:
			world._background_block(center+Vector3(x,0,z),5+int(z > 0),true)
	for direction in [-1,1]:
		walkway(center+Vector3(0,0.078,direction*15.3),Vector2(62,3.1))
		for x in [-17,17]:
			world._tree(center+Vector3(x,0,direction*11.4),5.2)
			world._bench(center+Vector3(x,0,direction*9.0),0.0 if direction == -1 else PI)
	walkway(center+Vector3(0,0.079,0),Vector2(3.5,31))
	walkway(center+Vector3(0,0.081,0),Vector2(63,3.5))
	world._playground(center+Vector3(9,0.037,-5.5),Vector2(13,17))
	var height := 9 if index == 0 else 12
	world._add_house(height,center+Vector3(-23,0,0),PI/2,"CourtyardHouse%d" % (index+1))
	add_sign("ДВОР %d" % (index+1),center+Vector3(0,1.9,14),0.012)

func avenue(first: Vector2, last: Vector2) -> void:
	var center := (first+last)*0.5
	var horizontal := is_equal_approx(first.y,last.y)
	var length := first.distance_to(last)
	var surface := Vector3(length+10,0.044,10) if horizontal else Vector3(10,0.040,length+10)
	world._box(Vector3(center.x,0,center.y),surface,"#50555a")
	var pavement := Vector2(length,3.8) if horizontal else Vector2(3.8,length)
	var across := Vector3.BACK if horizontal else Vector3.RIGHT
	var along := Vector3.RIGHT if horizontal else Vector3.BACK
	for side in [-1,1]:
		walkway(Vector3(center.x,0.025,center.y)+across*side*6.9,pavement)
	for marker in range(1,floori(length/8.0)):
		var origin := Vector3(minf(first.x,last.x),0.025,minf(first.y,last.y))
		var at := origin+along*(marker*8.0)
		var dash := Vector3(3.0,0.012,0.125) if horizontal else Vector3(0.125,0.012,3.0)
		world._box(at,dash,"#c4c0ab")

func crossing(junction: Vector2) -> void:
	for stripe in range(-4,5):
		world._box(Vector3(junction.x+stripe,0.034,junction.y+8.0),
			Vector3(0.38,0.016,3.0),"#dcd6c6")
		world._box(Vector3(junction.x+8.0,0.034,junction.y+stripe),
			Vector3(3.0,0.016,0.38),"#dcd6c6")

func walkway(at: Vector3, size: Vector2) -> void:
	world._box(at,Vector3(size.x,0.026,size.y),"#c9bfab")

func commercial_square() -> void:
	var square := Vector3(84,0,-88)
	district("ТОРГОВАЯ ПЛОЩАДЬ",square,Vector2(35,38))
	shop(Vector3(84,0,-93))
	walkway(Vector3(74,0.024,-73),Vector2(26,3.7))
	for x in [73,93]:
		world._tree(Vector3(x,0,-78),5.2)
		world._bench(Vector3(x,0,-76),0.0)
	# A park gives the walk between the shop and offices its own landmarks.
	for x in [127,175]:
		world._lawn(Vector2(x,-69),Vector2(37,58))
		for z in [-91,-76,-61,-46]:
			world._tree(Vector3(x-10,0,z),6.2)
			world._tree(Vector3(x+10,0,z),5.1)
		world._bench(Vector3(x,0,-52),0.0)
	walkway(Vector3(151,0.025,-73),Vector2(6,84))
	walkway(Vector3(151,0.027,-69),Vector2(130,4.4))
	add_sign("СКВЕР",Vector3(151,2.1,-38),0.015)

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
	var offset := Vector3(-150,0,-130)
	walkway(offset+Vector3(9,0.008,-97),Vector2(8,21))
	district("ПРИВОКЗАЛЬНЫЙ РАЙОН",offset+Vector3(9,0,-101),Vector2(65,23))
	var at := offset+Vector3(9,0,-108)
	world._box(at+Vector3(0,0.01,2),Vector3(35,0.06,25),"#b7b6a5")
	world._box(at+Vector3(0,3.9,0),Vector3(30,0.34,10),"#4c6871",true)
	for x in [-14,14]:
		world._box(at+Vector3(x,1.9,0),Vector3(0.32,3.8,9),"#d4ccb9",true)
	for x in [-10,-5,5,10]:
		for z in [-4,4]:
			world._box(at+Vector3(x,1.9,z),Vector3(0.32,3.8,0.32),"#d4ccb9",true)
	add_sign("ЖЕЛЕЗНОДОРОЖНАЯ СТАНЦИЯ",at+Vector3(0,3.9,5.03),0.018)
	for z in [-119,-130]:
		world._box(offset+Vector3(9,0.01,z),Vector3(110,0.075,3),"#66635c")
		for side in [-1,1]:
			world._box(offset+Vector3(9,0.09,z+side*0.76),Vector3(110,0.07,0.065),"#9ca8a7")
		for x in range(-45,64,2):
			world._box(offset+Vector3(x,0.058,z),Vector3(0.155,0.035,2.25),"#654c3d")
	for z in [-115,-125]:
		world._box(offset+Vector3(9,0.105,z),Vector3(94,0.27,4.4),"#c4c0af",true)
		world._box(offset+Vector3(9,0.251,z-2.02),Vector3(93,0.022,0.19),"#e7b852")
		for x in [-25,-9,4,23,39]:
			world._box(offset+Vector3(x,1.65,z),Vector3(0.14,2.8,0.14),"#4a626c",true)
			world._bench(offset+Vector3(x+2,0.24,z+0.6),0.0)
		world._box(offset+Vector3(7,3.03,z),Vector3(68,0.18,3.45),"#557789",true)
	# Ramps meet the raised platform and the crossing deck at their edges.
	platform_ramp(offset+Vector3(9,0.105,-111.8))
	platform_ramp(offset+Vector3(52,0.10,-111.8))
	# Level pedestrian crossing at the east end of the platforms.
	world._box(offset+Vector3(52,0.105,-120),Vector3(4,0.25,14.4),"#8c8981",true)
	for x in [-15,-5,23,33]:
		world._tree(offset+Vector3(x,0,-98),4.7)

	for x in [-170,-111]:
		world._bench(Vector3(x,0,-224),0.0)
		world._tree(Vector3(x,0,-227),5.3)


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
