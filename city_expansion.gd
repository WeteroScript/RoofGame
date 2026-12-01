extends RefCounted

const Interaction = preload("res://district_interaction.gd")
const Skyline = preload("res://skyline.gd")
const Tools = preload("res://lock_tools.gd")

var world: Node3D

func build(target: Node3D) -> void:
	world = target
	# Four districts meet at a cross-town boulevard and a tree-lined avenue.
	avenue(Vector2(-141,-130),Vector2(295,-130))
	avenue(Vector2(-141,41),Vector2(-55,41))
	avenue(Vector2(55,41),Vector2(295,41))
	avenue(Vector2(-141,41),Vector2(-141,-130))
	avenue(Vector2(-141,41),Vector2(-141,190))
	avenue(Vector2(61,-130),Vector2(61,205))
	avenue(Vector2(295,-130),Vector2(295,190))
	avenue(Vector2(-141,190),Vector2(295,190))
	avenue(Vector2(95,-17),Vector2(295,-17))
	for junction in [Vector2(61,41),Vector2(-141,41),Vector2(295,41),Vector2(61,190)]:
		crossing(junction)

	add_sign("СОВЕТСКИЙ КВАРТАЛ",Vector3(24,2.1,34),0.015)
	add_sign("ВОКЗАЛ ←   СКВЕР →",Vector3(60,2.5,53),0.014)
	district("НОВЫЕ ЖК",Vector3(194,0,-77),Vector2(192,102))
	for x in [125,191,257]:
		residential_block(Vector3(x,0,-101),16 + int(x == 191)*5)
		residential_block(Vector3(x,0,-49),12 + int(x == 125)*4)
		walkway(Vector3(x+18,0.026,-76),Vector2(4,104))
		world._lawn(Vector2(x,-76),Vector2(31,26))
		world._playground(Vector3(x,0.038,-76))
	for z in [-91,-60,-34]:
		walkway(Vector3(193,0.027,z),Vector2(180,3.8))
		for x in [109,150,175,216,240,279]:
			world._tree(Vector3(x,0,z-2.5),4.8)
			world._bench(Vector3(x,0,z+2.6),0.0)

	district("ДЕЛОВОЙ КВАРТАЛ",Vector3(192,0,120),Vector2(131,116))
	Skyline.new().build(self)
	bridge()
	for x in [141,175,203,244]:
		world._bench(Vector3(x,0,124),0.0)
		world._tree(Vector3(x,0,128),4.8)
	shop(Vector3(109,0,17))
	civic_square()
	neighborhood_blocks()
	station()
	riverfront()

func neighborhood_blocks() -> void:
	# Two planted courtyard blocks sit between the old center and the western avenue.
	for i in 2:
		var center := Vector3(-98,0,-75+i*65)
		soviet_court(center,i)
		walkway(center+Vector3(-18,0.025,30),Vector2(39,3.6))
		walkway(center+Vector3(0,0.083,23),Vector2(2.7,17))
		walkway(center+Vector3(26,0.024,0),Vector2(27,3.6))
	walkway(Vector3(-57,0.027,-34),Vector2(3.8,125))

	sports_ground(Vector3(-7,0,-82))

func sports_ground(at: Vector3) -> void:
	world._lawn(Vector2(at.x,at.z),Vector2(57,46))
	world._box(at+Vector3.UP*0.069,Vector3(43,0.07,29),"#5d774f")
	for side in [-1,1]:
		world._box(at+Vector3(0,0.111,side*13.4),Vector3(40,0.012,0.13),"#dbd8bb")
		world._box(at+Vector3(side*19.95,0.111,0),Vector3(0.13,0.012,26.8),"#dbd8bb")
		var x: float = side*20.55
		for z in [-2.4,2.4]:
			world._box(at+Vector3(x,1.05,z),Vector3(0.095,2.1,0.095),"#e4dfc9",true)
		world._box(at+Vector3(x,2.09,0),Vector3(0.095,0.095,4.87),"#e4dfc9")
		world._bench(at+Vector3(side*12,0,17),0.0)
	world._box(at+Vector3.UP*0.113,Vector3(0.13,0.012,26.8),"#dbd8bb")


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

func civic_square() -> void:
	var center := Vector3(97,0,85)
	world._lawn(Vector2(center.x,center.z),Vector2(49,62))
	for yaw in [-0.65,0.65]:
		world._box(center+Vector3.UP*0.085,Vector3(3.2,0.045,61),"#cfac87",false,yaw)
	world._box(center+Vector3.UP*0.095,Vector3(49,0.038,3.6),"#cfac87")
	world._pole(center+Vector3.UP*0.32,0.53,4.4,"#9caaa8")
	world._pole(center+Vector3.UP*0.60,0.066,4.05,"#529ea7")
	world._pole(center+Vector3.UP*1.03,0.89,0.22,"#bdd8d9")
	for x in [-17,17]:
		for z in [-24,-13,13,24]:
			world._tree(center+Vector3(x,0,z),5.8)
		for z in [-18,18]:
			world._bench(center+Vector3(x,0,z),PI/2)
	walkway(Vector3(70,0.028,85),Vector2(12,4))
	add_sign("ЦЕНТРАЛЬНЫЙ СКВЕР",center+Vector3(0,2.25,28),0.013)

func riverfront() -> void:
	world._box(Vector3(75,-2.0,230),Vector3(555,0.15,44),"#316e83")
	for z in [207.3,252.7]:
		world._box(Vector3(75,-0.65,z),Vector3(550,1.30,1.3),"#7e8580",true)
		walkway(Vector3(75,0.026,z+( -3.2 if z < 230 else 3.2)),Vector2(550,5))
	for x in range(-130,290,15):
		for z in [199,264]:
			world._tree(Vector3(x,0,z),5.7)
		if x % 2 == 0:
			world._bench(Vector3(x,0,201),0.0)
	var span := Vector3(61,-0.17,230)
	world._box(span,Vector3(16,0.34,48),"#555d62",true)
	for side in [-1,1]:
		var x: float = 61+side*7.7
		world._box(Vector3(x,0.49,230),Vector3(0.17,1.0,47),"#4d625e",true)
		world._box(Vector3(61+side*6.4,0.022,230),Vector3(2.4,0.044,48),"#b9b6a7")
	avenue(Vector2(61,253),Vector2(61,283))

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
	# Recessed white bands and projecting brick bays separate the residential facade.
	for side in [-1,1]:
		for bay in [-8.0,-3.3,3.3,8.0]:
			world._box(at+Vector3(bay,(height+lobby_height)/2,side*7.61),
				Vector3(0.32,height-lobby_height,0.28),"#e0d9c8")
		for x in [-9.6,9.6]:
			world._box(at+Vector3(x,(height+lobby_height)/2,side*7.72),
				Vector3(1.7,height-lobby_height,0.32),"#9c735d")
		world._box(at+Vector3(0,6.17,side*7.64),Vector3(width,0.28,0.34),"#ded8c9")
	for x in [-7.2,7.2]:
		world._box(at+Vector3(x,height+0.74,-3.9),Vector3(3.4,1.48,3.5),"#ded8c9",true)
		world._box(at+Vector3(x,height+1.53,-3.9),Vector3(3.62,0.12,3.76),"#778482")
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
	var at := Vector3(-51,0,128)
	district("ПРИВОКЗАЛЬНАЯ ПЛОЩАДЬ",at+Vector3(0,0,-20),Vector2(129,27))
	walkway(Vector3(-51,0.026,81),Vector2(8,80))
	# New terminal model: a tall central concourse and two stone wings.
	var stone := "#cbb391"
	var roof := "#53616a"
	for side in [-1,1]:
		var wing := at+Vector3(side*25,0,0)
		world._box(wing+Vector3(0,3.45,0),Vector3(30,6.9,17),stone,true)
		world._box(wing+Vector3(0,7.10,0),Vector3(31,0.38,18),roof)
		for bay in range(-2,3):
			world._box(wing+Vector3(bay*5.25,3.65,-8.56),Vector3(2.65,4.3,0.14),"#547580")
	world._box(at+Vector3(0,9.25,0),Vector3(23,0.44,19),roof,true)
	world._box(at+Vector3(0,6.0,0),Vector3(7,5.8,0.36),"#648692")
	# Glass above the central ground-level passage.
	world._box(at+Vector3(0,5.5,-8.68),Vector3(16,5.2,0.18),"#547580",true)
	for x in [-9,-6,-3,3,6,9]:
		world._box(at+Vector3(x,4.0,-8.86),Vector3(0.34,8,0.34),stone,true)
	world._box(at+Vector3(0,9.85,-0.8),Vector3(8.5,1.1,7.2),stone)
	add_sign("ВОКЗАЛ",at+Vector3(0,8.3,-8.81),0.030,PI)
	walkway(Vector3(-51,0.027,141),Vector2(6,23))
	for x in [-108,15]:
		walkway(Vector3(x,0.028,142),Vector2(4,52))
		world._bench(Vector3(x,0,109),0.0)
		world._tree(Vector3(x,0,104),5.2)
	for z in [158,174]:
		world._box(Vector3(-51,0.01,z),Vector3(132,0.075,3),"#66635c")
		for side in [-1,1]:
			world._box(Vector3(-51,0.09,z+side*0.76),Vector3(132,0.07,0.065),"#9ca8a7")
		for x in range(-115,14,2):
			world._box(Vector3(x,0.058,z),Vector3(0.155,0.035,2.25),"#654c3d")
	for z in [151,166]:
		world._box(Vector3(-51,0.105,z),Vector3(111,0.27,5),"#c4c0af",true)
		world._box(Vector3(-51,0.251,z+2.25),Vector3(109,0.022,0.19),"#e7b852")
		for x in [-91,-74,-61,-39,-20,-7]:
			world._box(Vector3(x,1.65,z),Vector3(0.15,2.8,0.15),"#4a626c",true)
			world._bench(Vector3(x+2,0.24,z+0.6),0.0)
		world._box(Vector3(-51,3.12,z),Vector3(91,0.23,4.2),"#557789",true)
	platform_ramp(Vector3(-51,0.105,147.5))
	platform_ramp(Vector3(2,0.105,147.5))
	world._box(Vector3(2,0.10,158),Vector3(3.8,0.26,20),"#928d80",true)

func platform_ramp(at: Vector3) -> void:
	var basis := Basis(Vector3.RIGHT, -atan2(0.27, 2.0))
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

func add_sign(caption: String, at: Vector3, text_size: float, yaw := 0.0) -> void:
	var label := Label3D.new()
	label.position = at
	label.rotation.y = yaw
	label.text = caption
	label.pixel_size = text_size
	label.font_size = 36
	label.outline_size = 6
	label.modulate = Color("#fff4d8")
	label.no_depth_test = false
	world.add_child(label)
