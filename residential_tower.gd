extends RefCounted

const WIDTH := 22.0
const DEPTH := 19.0
const STOREY := 3.05
const LOBBY_HEIGHT := STOREY * 2
const LIGHT := "#dedbd1"
const BRICK := "#94614e"
const BASE := "#3b4145"
const FRAME := "#36434a"
const GLASS := ["#3b5d71", "#42677b", "#57768a", "#527284"]

var city: RefCounted
var world: Node3D
var origin: Vector3

func build(expansion: RefCounted, at: Vector3, levels: int, number: int) -> void:
	city = expansion
	world = city.world
	origin = at
	var height := levels * STOREY
	var brick_top := STOREY * floorf(levels * 0.63)
	world._surface(at,Vector2(WIDTH,DEPTH),"",world.Surface.BUILDING)
	box(Vector3(0,(height+LOBBY_HEIGHT)*0.5,0),Vector3(WIDTH,height-LOBBY_HEIGHT,DEPTH),BASE,true)
	facade(height,brick_top,levels,number)
	lobby(number)
	roof(height)

func facade(height: float, brick_top: float, levels: int, number: int) -> void:
	for side in [-1,1]:
		var z: float = side*(DEPTH/2+0.07)
		# Two continuous glazed shafts are flanked by broad masonry piers.
		for x in [-9.55,0.0,9.55]:
			box(Vector3(x,(brick_top+LOBBY_HEIGHT)*0.5,z),Vector3(2.42,brick_top-LOBBY_HEIGHT,0.22),BRICK)
			box(Vector3(x,(height+brick_top)*0.5,z),Vector3(2.42,height-brick_top,0.22),LIGHT)
			box(Vector3(x,brick_top,z+side*0.06),Vector3(2.47,0.15,0.25),LIGHT)
		for x in [-5.37,5.37]:
			glazed_shaft(Vector3(x,0,z),side,levels,number)
		var x: float = side*(WIDTH/2+0.07)
		glazed_shaft(Vector3(x,0,0),side,levels,number+1,PI/2)
		for end in [-1,1]:
			var edge: float = end*6.86
			box(Vector3(x,(brick_top+LOBBY_HEIGHT)*0.5,edge),Vector3(0.23,brick_top-LOBBY_HEIGHT,4.9),BRICK)
			box(Vector3(x,(height+brick_top)*0.5,edge),Vector3(0.23,height-brick_top,4.9),LIGHT)
		box(Vector3(0,LOBBY_HEIGHT,z),Vector3(WIDTH,0.31,0.33),BASE)
		box(Vector3(0,height-0.09,z),Vector3(WIDTH+0.12,0.18,0.28),LIGHT)
		box(Vector3(x,height-0.09,0),Vector3(0.29,0.18,DEPTH-0.04),LIGHT)

func glazed_shaft(at: Vector3, side: int, levels: int, variant: int, yaw := 0.0) -> void:
	var local := Basis(Vector3.UP,yaw)
	for row in range(2,levels):
		for pane in 4:
			var tone: String = GLASS[(row+pane*3+variant)%GLASS.size()]
			if (row*7+pane+variant)%17 == 0:
				tone = "#80929a"
			var pane_offset := Vector3((pane-1.5)*1.47,row*STOREY+1.50,0)
			box(at+local*pane_offset,Vector3(1.40,2.88,0.145),tone,false,yaw)
	var shaft_height := (levels-2)*STOREY
	for rail in range(5):
		box(at+local*Vector3((rail-2)*1.47,LOBBY_HEIGHT+shaft_height*0.5,side*0.12),
			Vector3(0.053,shaft_height,0.13),FRAME,false,yaw)

func lobby(number: int) -> void:
	const PANE := "#9daeb4"
	const TILE := "#777974"
	const LINER := "#d2cac0"
	const WARM_LIGHT := "#ffe4b2"
	if not world._materials.has(PANE):
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(0.55,0.69,0.75,0.32)
		glass.roughness = 0.25
		world._materials[PANE] = glass
	box(Vector3(0,-0.071,0),Vector3(WIDTH,0.16,DEPTH),TILE,true)
	for x in range(-10,11,2):
		box(Vector3(x,0.010,0),Vector3(0.026,0.014,DEPTH-0.18),"#555b59")
	for z in range(-8,9,2):
		box(Vector3(0,0.012,z),Vector3(WIDTH-0.18,0.014,0.026),"#555b59")
	box(Vector3(0,3,-9.41),Vector3(WIDTH,6.0,0.18),LINER,true)
	box(Vector3(0,4.7,9.41),Vector3(WIDTH,2.7,0.15),BASE,true)
	for side in [-1,1]:
		box(Vector3(side*10.91,3,0),Vector3(0.18,6.0,DEPTH),BASE,true)
		box(Vector3(side*6.27,1.58,9.43),Vector3(9.27,3.16,0.13),PANE,true)
		box(Vector3(side*1.63,1.57,9.51),Vector3(0.12,3.15,0.22),FRAME)
		for mullion in [3.7,6.0,8.35,10.7]:
			box(Vector3(side*mullion,1.59,9.53),Vector3(0.07,3.19,0.17),FRAME)
		# Side panels form a short glass vestibule around the level entrance.
		box(Vector3(side*1.76,1.36,8.16),Vector3(0.09,2.72,2.29),PANE,true)
		for z in [7.03,9.27]:
			box(Vector3(side*1.76,1.39,z),Vector3(0.14,2.78,0.13),FRAME)
		box(Vector3(side*8.15,1.49,-8.93),Vector3(4.5,2.98,0.25),BRICK)
		box(Vector3(side*7.9,5.89,0),Vector3(0.11,0.07,15.2),WARM_LIGHT)
		box(Vector3(side*2.85,1.7,-8.97),Vector3(1.34,2.74,0.18),FRAME)
		box(Vector3(side*2.85,1.67,-8.85),Vector3(1.17,2.58,0.08),"#727b7d")
		world._bench(origin+Vector3(side*7.5,0.01,3.6),side*PI/2)
	box(Vector3(0,2.77,8.16),Vector3(3.66,0.13,2.32),FRAME)
	box(Vector3(0,3.10,10.25),Vector3(5.5,0.22,2.8),BASE,true)
	box(Vector3(0,2.96,9.94),Vector3(3.1,0.07,0.14),WARM_LIGHT)
	box(Vector3(0,0.018,8.4),Vector3(2.7,0.015,2.2),"#44494b")
	box(Vector3(-5.4,0.54,-3.3),Vector3(3.0,1.08,0.88),LINER,true)
	box(Vector3(-5.4,1.12,-3.3),Vector3(3.05,0.11,0.95),BASE)
	box(Vector3(-5.8,1.29,-3.36),Vector3(0.54,0.28,0.08),FRAME)
	box(Vector3(0,1.56,-8.99),Vector3(2.42,3.12,0.17),FRAME)
	for side in [-1,1]:
		box(Vector3(side*0.52,1.31,-8.87),Vector3(1.015,2.62,0.07),"#727b7d")
	for x in [-4.6,4.6]:
		box(Vector3(x,4.10,-6.8),Vector3(4.0,0.065,0.20),LINER)
		box(Vector3(x,4.05,-6.8),Vector3(3.68,0.042,0.085),WARM_LIGHT)
	for z in [-2.5,2.1]:
		box(Vector3(5.9,0.34,z),Vector3(2.7,0.68,1.02),BRICK,true)
		box(Vector3(5.9,0.73,z-0.38),Vector3(2.7,0.42,0.28),BRICK,true)
	var light := OmniLight3D.new()
	light.position = origin+Vector3(0,4,-1)
	light.light_color = Color(WARM_LIGHT)
	light.light_energy = 1.05
	light.omni_range = 14
	world.add_child(light)
	city.add_sign("КОРПУС %02d" % number,origin+Vector3(0,3.54,10.46),0.012)

func roof(height: float) -> void:
	# Leave the viewing area and paths around the equipment clear.
	for side in [-1,1]:
		box(Vector3(0,height+0.45,side*9.39),Vector3(WIDTH,0.9,0.20),BASE,true)
		box(Vector3(side*10.90,height+0.45,0),Vector3(0.20,0.9,18.55),BASE,true)
		box(Vector3(0,height+0.93,side*9.39),Vector3(WIDTH,0.07,0.27),LIGHT)
	for x in [-6.9,6.9]:
		box(Vector3(x,height+0.74,-4.9),Vector3(3.6,1.48,4.1),LIGHT,true)
		box(Vector3(x,height+1.54,-4.9),Vector3(3.86,0.13,4.32),FRAME)
		for grille in 4:
			box(Vector3(x,height+0.38+grille*0.21,-2.83),Vector3(2.4,0.071,0.042),BASE)
	box(Vector3(0,height+1.2,-4.95),Vector3(4.3,2.4,3.2),BASE,true)
	var landing := origin+Vector3(0,height,4.65)
	var lobby_landing := origin+Vector3(0,0,-5.7)
	city.terminal(lobby_landing+Vector3(0,1.14,-2.15),"Экспресс-лифт · на крышу",landing,"#3c5a60")
	city.terminal(landing+Vector3(0,1.14,-1.55),"Экспресс-лифт · в лобби",lobby_landing,"#3c5a60")
	city.add_sign("ЛИФТЫ",origin+Vector3(0,2.98,-8.97),0.011)

func box(offset: Vector3, size: Vector3, paint: String, solid := false, yaw := 0.0) -> void:
	world._box(origin+offset,size,paint,solid,yaw)
