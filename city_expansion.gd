extends RefCounted

const Interaction = preload("res://district_interaction.gd")
const Skyline = preload("res://skyline.gd")
const ResidentialTower = preload("res://residential_tower.gd")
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
	add_sign("ВОКЗАЛ ←   СКВЕР →",Vector3(69,2.5,53),0.014)
	district("НОВЫЕ ЖК",Vector3(194,0,-77),Vector2(192,102))
	for i in 3:
		var x := 125.0 + i*66.0
		ResidentialTower.new().build(self,Vector3(x,0,-101),23+int(i == 1)*3,i*2+1)
		ResidentialTower.new().build(self,Vector3(x,0,-49),21-int(i == 1)*3,i*2+2)
		walkway(Vector3(x+18,0,-76),Vector2(4,104))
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
	fill_city_blocks()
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

func fill_city_blocks() -> void:
	# Leave the station approach open and fill the plots on either side of it.
	for x in [-110,-2]:
		walkway(Vector3(x,0,75),Vector2(4,58))
		world._lawn(Vector2(x+13,81),Vector2(24,22))
		world._playground(Vector3(x+13,0,81),Vector2(17,21))
	infill_house(Vector3(-112,0,58),5,Vector2(25,11))
	infill_house(Vector3(-6,0,59),6,Vector2(28,12))
	infill_house(Vector3(-122,0,136),4,Vector2(18,14))
	infill_house(Vector3(-122,0,164),5,Vector2(18,14))
	walkway(Vector3(-130,0,149),Vector2(3.2,69))
	world._bench(Vector3(-122,0,152),0.0)

	# Small buildings and a play garden in the strip beside the modern quarter.
	walkway(Vector3(72,0,-70),Vector2(3.1,100))
	for z in [-107,-79,-39]:
		infill_house(Vector3(85,0,z),4+int(z == -79),Vector2(16,12))
		walkway(Vector3(80,0,z+8),Vector2(17,3))
	world._lawn(Vector2(84,-57),Vector2(19,22))
	world._playground(Vector3(84,0,-57),Vector2(16,18))
	for z in [-115,-67,-28]:
		world._tree(Vector3(92,0,z),4.3)
	infill_house(Vector3(38,0,-99),6,Vector2(22,12))
	infill_house(Vector3(38,0,-66),5,Vector2(22,12))
	walkway(Vector3(51,0,-81),Vector2(3.5,71))
	walkway(Vector3(26,0,-115),Vector2(51,3.8))

	# A landscaped edge separates the business quarter from the perimeter road.
	walkway(Vector3(283,0,109),Vector2(3.9,130))
	for z in [64,97,145,172]:
		infill_house(Vector3(270,0,z),4+int(z == 97),Vector2(19,12))
		walkway(Vector3(277,0,z+8),Vector2(15,3))
	for z in [80,119,158]:
		world._tree(Vector3(273,0,z),5.2)
	for x in [-96,-21,115,199,258]:
		infill_house(Vector3(x,0,280),3,Vector2(28,12))
		walkway(Vector3(x,0,268),Vector2(4,21))
	world._lawn(Vector2(159,276),Vector2(35,25))
	world._playground(Vector3(159,0,276),Vector2(22,22))
	walkway(Vector3(159,0,259),Vector2(5,9))

func infill_house(at: Vector3, levels: int, size: Vector2) -> void:
	var height := levels*2.85
	var half_depth := size.y*0.5
	world._surface(at,size,"",world.Surface.BUILDING)
	world._box(at+Vector3.UP*height*0.5,Vector3(size.x,height,size.y),"#afa08e",true)
	world._box(at+Vector3.UP*(height+0.12),Vector3(size.x+0.38,0.28,size.y+0.38),"#616967")
	for side in [-1,1]:
		var z: float = side*(half_depth+0.035)
		for level in levels:
			for window in range(1,7):
				var x := (window/7.0-0.5)*size.x
				var tint := "#78949a" if (window+level)%4 == 0 else "#536a73"
				world._box(at+Vector3(x,1.58+level*2.85,z),Vector3(1.37,1.32,0.12),tint)
	world._box(at+Vector3(0,1.08,half_depth+0.05),Vector3(1.16,2.16,0.17),"#45564e")
	world._box(at+Vector3(0,2.35,half_depth+0.51),Vector3(2.42,0.18,1.11),"#7e8178")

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
	var surface := Vector2(length+10,10) if horizontal else Vector2(10,length+10)
	world._surface(Vector3(center.x,0,center.y),surface,"#50555a",world.Surface.ROAD)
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
	world._surface(at,size,"#c9bfab",world.Surface.PATH)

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
	world._box(span,Vector3(16,0.34,44.08),"#555d62",true)
	for side in [-1,1]:
		var x: float = 61+side*7.7
		world._box(Vector3(x,0.49,230),Vector3(0.17,1.0,43.8),"#4d625e",true)
		world._box(Vector3(61+side*6.4,0.022,230),Vector3(2.4,0.044,43.8),"#b9b6a7")
	avenue(Vector2(61,253),Vector2(61,283))

func district(title: String, at: Vector3, size: Vector2) -> void:
	world._surface(at,size,"#b7b6a5",world.Surface.PAVEMENT)
	add_sign(title, at + Vector3(0,2.8,size.y/2-2), 0.019)

func bridge() -> void:
	var half_width := 8.0 * Skyline.BRIDGE_TOWER_SCALE
	var left := Skyline.WEST_AT + Vector3(half_width,Skyline.WEST_ROOF,0)
	var right := Skyline.SPIRAL_AT + Vector3(-half_width,Skyline.SPIRAL_ROOF,0)
	var span := right - left
	var basis := Basis(Vector3.BACK,atan2(span.y,span.x))
	var deck := (left+right)*0.5
	# Extend the deck beneath the roof edges, with no foot-sized gaps.
	sloped_box(deck-basis.y*0.16,Vector3(span.length()+0.24,0.32,6.84),"#636e72",basis)
	for side in [-1,1]:
		var z: float = side*Skyline.BRIDGE_RAIL_Z
		# The continuous sloping rail meets flat connectors on both roofs.
		sloped_box(deck+basis.y*0.65+Vector3(0,0,z),Vector3(span.length()+0.08,1.30,0.20),"#34576a",basis)
		for end in [-1,1]:
			var edge: Vector3 = left if end == -1 else right
			var join := edge+Vector3(end*0.32,0.65,z)
			world._box(join,Vector3(1.04,1.30,0.22),"#34576a",true)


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
		var stage_label := "Уже в инвентаре"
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
