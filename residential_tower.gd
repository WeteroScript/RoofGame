extends RefCounted

const Lift = preload("res://lift.gd")
const Door = preload("res://door.gd")
const Materials = preload("res://surface_materials.gd")
const TREAD := "#9da5a9"
const UPHOLSTERY := "#987c68"
const SERVICE_PAVER := "#b0b3b0"
const WIDTH := 22.0
const DEPTH := 19.0
const STOREY := 3.05
const LOBBY_HEIGHT := STOREY * 2
const LIGHT := "#dedbd1"
const BRICK := "#94614e"
const BASE := "#3b4145"
const FRAME := "#36434a"
const GLASS := ["#3b5d71", "#42677b", "#57768a", "#527284"]
const TILE := "#777974"
const LINER := "#d2cac0"
const WARM_LIGHT := "#ffe4b2"
const ROOF := "#464b50"
const CORE_HALF := 4.8
const STAIR_LEFT := -3.55
const STAIR_RIGHT := -1.50
const STAIR_FRONT := -0.7
const STAIR_BACK := -5.7
const STAIR_REAR := -7.3
const HALL_END := 3.2

var city: RefCounted
var world: Node3D
var origin: Vector3

func build(expansion: RefCounted, at: Vector3, levels: int, number: int) -> void:
	city = expansion
	world = city.world
	origin = at
	world._materials[LIGHT] = Materials.surface("plaster",Color("#e9e4dc"))
	world._materials[BRICK] = Materials.surface("brick",Color("#b57860"))
	world._materials[BASE] = Materials.surface("concrete",Color("#60676b"))
	world._materials[LINER] = Materials.surface("plaster",Color("#e2dbd1"))
	world._materials[TILE] = Materials.surface("porcelain",Color("#a3a4a0"))
	world._materials[TREAD] = Materials.surface("terrazzo",Color(TREAD))
	world._materials[UPHOLSTERY] = Materials.surface("fabric",Color(UPHOLSTERY))
	world._materials[SERVICE_PAVER] = Materials.surface("concrete",Color(SERVICE_PAVER))
	var height := levels * STOREY
	var brick_top := STOREY * floorf(levels * 0.63)
	world._surface(at,Vector2(WIDTH,DEPTH),"",world.Surface.BUILDING)
	shell(height)
	facade(height,brick_top,levels,number)
	lobby(number)
	circulation(levels,number)
	roof(height)
	_terrace(height,number)

func facade(height: float, brick_top: float, levels: int, number: int) -> void:
	var trim: String = [FRAME,UPHOLSTERY,LIGHT][number%3]
	for side in [-1,1]:
		var z: float = side*(DEPTH/2+0.07)
		# Projecting loggias flank the full height glazing on alternating wings.
		for floor_index in range(2,levels):
			var wing := -1.0 if (floor_index/4+number)%2==0 else 1.0
			var x0 := wing*5.36
			var y := floor_index*STOREY
			box(Vector3(x0,y,z+side*0.91),Vector3(5.96,0.17,1.66),LIGHT)
			box(Vector3(x0,y+0.55,z+side*1.68),Vector3(5.93,0.97,0.09),GLASS[number%4])
			box(Vector3(x0,y+1.07,z+side*1.68),Vector3(6,0.08,0.14),trim)
			box(Vector3(x0+wing*2.9,y+STOREY/2,z+side*0.95),Vector3(0.13,STOREY,1.61),trim)
		box(Vector3(0,height+0.22,z),Vector3(WIDTH+0.65,0.27,0.84),trim)

		# Two continuous glazed shafts are flanked by broad masonry piers.
		for x in [-9.55,0.0,9.55]:
			box(Vector3(x,(brick_top+LOBBY_HEIGHT)*0.5,z),Vector3(2.42,brick_top-LOBBY_HEIGHT,0.22),BRICK)
			box(Vector3(x,(height+brick_top)*0.5,z),Vector3(2.42,height-brick_top,0.22),LIGHT)
			box(Vector3(x,brick_top,z+side*0.06),Vector3(2.47,0.15,0.25),LIGHT)
		for x in [-5.37,5.37]:
			glazed_shaft(Vector3(x,0,z),side,levels,number)
		# Deep vertical reveals between the brick piers and curtain wall.
		for reveal in [-8.35,-2.39,2.39,8.35]:
			box(Vector3(reveal,(height+LOBBY_HEIGHT)/2,z+side*0.18),
				Vector3(0.14,height-LOBBY_HEIGHT,0.42),LIGHT)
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
	if not world._materials.has(PANE):
		world._materials[PANE] = Materials.glazing(Color(0.65,0.78,0.84,0.25))
	# Leave the shaft clear of both the lobby slab and its tile joints.
	lobby_floor(-WIDTH/2,0.8,-DEPTH/2,DEPTH/2)
	lobby_floor(3.4,WIDTH/2,-DEPTH/2,DEPTH/2)
	lobby_floor(0.8,3.4,-DEPTH/2,-3.3)
	lobby_floor(0.8,3.4,-0.7,DEPTH/2)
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
		world._bench(origin+Vector3(side*7.5,0.01,3.6),side*PI/2)
		apartment_door(Vector3(side*10.81,0,0.5),-side*PI/2)
	box(Vector3(0,2.83,8.16),Vector3(3.66,0.13,2.32),FRAME)
	box(Vector3(0,3.10,10.25),Vector3(5.5,0.22,2.8),BASE,true)
	box(Vector3(0,3.38,11.61),Vector3(5.52,0.60,0.12),FRAME)
	for side in [-1,1]:
		for fin in 5:
			box(Vector3(side*(1.87+fin*0.18),1.49,9.76),Vector3(0.08,2.98,0.38),UPHOLSTERY)
		box(Vector3(side*2.25,2.97,10.77),Vector3(0.075,0.04,1.49),WARM_LIGHT)
	box(Vector3(0,2.96,9.94),Vector3(3.1,0.07,0.14),WARM_LIGHT)
	box(Vector3(0,0.018,8.4),Vector3(2.7,0.015,2.2),"#44494b")
	box(Vector3(-7.1,0.54,-3.3),Vector3(3.0,1.08,0.88),LINER,true)
	box(Vector3(-7.1,1.12,-3.3),Vector3(3.05,0.11,0.95),BASE)
	box(Vector3(-7.5,1.29,-3.36),Vector3(0.54,0.28,0.08),FRAME)
	# Two operable glazed doors, not an open hole in the facade.
	for z in [9.43,7.03]:
		for side in [-1,1]:
			box(Vector3(side*1.22,1.065,z),Vector3(0.94,2.13,0.13),PANE,true)
			box(Vector3(side*0.78,1.065,z+0.07),Vector3(0.06,2.13,0.15),FRAME)
		box(Vector3(0,2.445,z),Vector3(3.38,0.63,0.13),PANE,true)
		box(Vector3(0,2.145,z),Vector3(3.38,0.08,0.18),FRAME)
		door(Vector3(-0.75,0,z),false,true)
	box(Vector3(0,2.965,9.43),Vector3(3.38,0.41,0.13),PANE,true)
	# Mailboxes and a parcel shelf beside the reception area.
	for row in 4:
		for col in 6:
			var p := Vector3(-9.0+col*0.35,0.83+row*0.27,-8.67)
			box(p,Vector3(0.33,0.25,0.23),FRAME)
			box(p+Vector3(0,0.065,0.125),Vector3(0.24,0.025,0.02),LINER)
	box(Vector3(-7.9,0.60,-8.45),Vector3(2.3,0.10,0.65),LIGHT,true)
	city.add_sign("ПОЧТА",origin+Vector3(-8.1,2.05,-8.52),0.007)
	city.add_sign("ЛИФТ →",origin+Vector3(0.15,2.53,-0.59),0.0038)
	for x in [-4.6,4.6]:
		box(Vector3(x,4.10,-6.8),Vector3(4.0,0.065,0.20),LINER)
		box(Vector3(x,4.05,-6.8),Vector3(3.68,0.042,0.085),WARM_LIGHT)
	for z in [-2.5,2.1]:
		box(Vector3(5.9,0.34,z),Vector3(2.7,0.68,1.02),UPHOLSTERY,true)
		box(Vector3(5.9,0.73,z-0.38),Vector3(2.7,0.42,0.28),UPHOLSTERY,true)
	var light := OmniLight3D.new()
	light.position = origin+Vector3(0,4,-1)
	light.light_color = Color(WARM_LIGHT)
	light.light_energy = 1.05
	light.omni_range = 14
	world.add_child(light)
	city.add_sign("КОРПУС %02d" % number,origin+Vector3(0,3.38,11.69),0.012)

func lobby_floor(x0: float, x1: float, z0: float, z1: float) -> void:
	box(Vector3((x0+x1)/2,-0.08,(z0+z1)/2),Vector3(x1-x0,0.16,z1-z0),TILE,true)
	for x in range(-10,11,2):
		if x > x0+0.02 and x < x1-0.02:
			box(Vector3(x,0.010,(z0+z1)/2),Vector3(0.026,0.014,z1-z0),"#555b59")
	for z in range(-8,9,2):
		if z > z0+0.02 and z < z1-0.02:
			box(Vector3((x0+x1)/2,0.012,z),Vector3(x1-x0,0.014,0.026),"#555b59")


func shell(height: float) -> void:
	# Apartment wings remain closed, but the circulation core is hollow.
	var upper_height := height-LOBBY_HEIGHT-0.20
	for side in [-1,1]:
		box(Vector3(side*7.9,LOBBY_HEIGHT+upper_height/2,0),Vector3(6.2,upper_height,DEPTH),BASE,true)
		# The first-floor core sits inside the double-height lobby.
		box(Vector3(side*4.8,STOREY*1.5,-2.05),Vector3(0.18,STOREY,10.5),LINER,true)
	# Close the unused apartment volume behind a compact landing on every upper floor.
	box(Vector3(0,LOBBY_HEIGHT+upper_height/2,(HALL_END-0.09+DEPTH/2)/2),Vector3(9.6,upper_height,DEPTH/2-HALL_END+0.09),LINER,true)
	box(Vector3(0,STOREY*1.5,HALL_END),Vector3(9.6,STOREY,0.18),LINER,true)
	# Fill only the service volumes around the staircase and elevator.
	var shaft_height := height-0.20
	box(Vector3(0.15,shaft_height/2,-5.10),Vector3(1.30,shaft_height,8.8),LINER,true)
	box(Vector3(4.10,shaft_height/2,-5.10),Vector3(1.40,shaft_height,8.8),LINER,true)
	box(Vector3(2.10,shaft_height/2,-6.40),Vector3(2.60,shaft_height,6.20),BASE,true)
	box(Vector3(-2.65,shaft_height/2,-8.40),Vector3(4.30,shaft_height,2.20),LINER,true)
	# Seal the strips between the flights and walls, leaving both turning landings open.
	for span in [Vector2(-4.8,STAIR_LEFT-0.9),Vector2(STAIR_LEFT+0.9,STAIR_RIGHT-0.9),Vector2(STAIR_RIGHT+0.9,-0.5)]:
		var wall_height := height+1.05 if span.x > STAIR_LEFT and span.y < STAIR_RIGHT else height
		box(Vector3((span.x+span.y)/2,wall_height/2,(STAIR_FRONT+STAIR_BACK)/2),Vector3(span.y-span.x,wall_height,STAIR_FRONT-STAIR_BACK),LINER,true)
	# Ceiling over the double-height reception and seating areas.
	for side in [-1,1]:
		box(Vector3(side*7.9,LOBBY_HEIGHT-0.10,0),Vector3(6.2,0.20,DEPTH),LINER,true)


func circulation(levels: int, number: int) -> void:
	var lift := Lift.new()
	lift.name = "ResidentialLift%d" % number
	lift.decor_style = "residential"
	lift.floors = levels
	lift.floor_height = STOREY
	lift.position = origin+Vector3(2.1,0,-2.0)
	world.add_child(lift)
	for i in levels:
		var y := i*STOREY
		if i > 0:
			box(Vector3(0,y-0.10,(HALL_END+STAIR_FRONT)/2),Vector3(9.6,0.20,HALL_END-STAIR_FRONT),TILE,true)
			city.add_sign("%02d ЭТАЖ" % (i+1),origin+Vector3(-2.30,y+2.55,HALL_END-0.13),0.006,PI)
			# Four closed apartment entrances face the landing; no apartment interiors.
			for x in [-3.45,-1.15,1.15,3.45]:
				apartment_door(Vector3(x,y,HALL_END-0.10),PI)
			var wall_x := 4.71 if i == 1 else CORE_HALF
			for side in [-1,1]:
				box(Vector3(side*(wall_x-0.04),y+0.10,1.20),Vector3(0.08,0.20,3.6),FRAME)
				apartment_door(Vector3(side*(wall_x-0.005),y,1.45),-side*PI/2)
				box(Vector3(side*2.35,y+2.94,1.35),Vector3(2.40,0.045,0.13),WARM_LIGHT)
			# Short divider separates the two apartment alcoves without blocking circulation.
			box(Vector3(0,y+1.425,HALL_END-0.70),Vector3(0.18,2.85,1.20),LINER,true)
		# Stairs continue one storey beyond the passenger lift.
		var half := STOREY/2.0
		box(Vector3(-2.65,y+half-0.10,(STAIR_BACK+STAIR_REAR)/2),Vector3(4.30,0.20,STAIR_BACK-STAIR_REAR),TILE,true)
		flight(STAIR_LEFT,y,STAIR_FRONT,STAIR_BACK)
		flight(STAIR_RIGHT,y+half,STAIR_BACK,STAIR_FRONT)
		box(Vector3(-2.53,y+half+0.46,-5.80),Vector3(0.065,0.92,0.20),FRAME,true)
		# The sign on the final residential landing points to the extra stair.
		if i == levels-1:
			city.add_sign("НА КРОВЛЮ ↑",origin+Vector3(0.15,y+2.53,-0.59),0.0036)


func apartment_door(at: Vector3, yaw: float) -> void:
	var axes := Basis(Vector3.UP,yaw)
	# Decorative fixed doors against solid walls: frame, leaf, handle and peephole.
	box(at+axes*Vector3(0,1.10,0.045),Vector3(1.12,2.20,0.09),FRAME,false,yaw)
	box(at+axes*Vector3(0,1.055,0.115),Vector3(0.96,2.10,0.06),"#79695e",false,yaw)
	box(at+axes*Vector3(0.33,1.03,0.19),Vector3(0.19,0.055,0.09),LIGHT,false,yaw)
	box(at+axes*Vector3(0,1.60,0.155),Vector3(0.055,0.055,0.025),FRAME,false,yaw)


func flight(x: float, y: float, start_z: float, end_z: float) -> void:
	var rise := STOREY/2.0
	var run := end_z-start_z
	var count := 10
	for step in count:
		var top := y+rise*(step+1)/count
		var z := start_z+run*(step+0.5)/count
		box(Vector3(x,top-0.09,z),Vector3(1.8,0.18,absf(run)/count),TREAD)
		box(Vector3(x,top+0.008,z-signf(run)*0.20),Vector3(1.76,0.016,0.06),LIGHT)
	# Smooth collision ramp below the visual treads, as in the older houses.
	var axes := Basis(Vector3.RIGHT,-atan2(rise,run) if run>0 else atan2(rise,-run))
	var center := Vector3(x,y+rise/2,(start_z+end_z)/2)-axes.y*0.10
	var length := sqrt(rise*rise+run*run)
	world._instance("box",TREAD,origin+center-axes.y*0.13,Vector3(1.76,0.20,length-0.04),axes)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8,0.20,length)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = Transform3D(axes,origin+center)
	world._obstacles.add_child(collision)
	# Metal handrails on both sides; keep the half-landing clear for turning.
	for side in [-1,1]:
		var rail_x: float = x+side*0.87
		var a := Vector3(rail_x,y+0.94,start_z)
		var b := Vector3(rail_x,y+rise+0.94,end_z)
		world._rod(origin+a,origin+b,0.035,FRAME)
		world._rod(origin+a-Vector3.UP*0.40,origin+b-Vector3.UP*0.40,0.018,FRAME)
		for n in 5:
			var p := a.lerp(b,n/4.0)
			box(p-Vector3.UP*0.45,Vector3(0.045,0.90,0.045),FRAME)
		# A thin sloped guard prevents the player from falling through the rails.
		var guard := CollisionShape3D.new()
		var guard_shape := BoxShape3D.new()
		guard_shape.size = Vector3(0.07,0.86,length)
		guard.shape = guard_shape
		guard.transform = Transform3D(axes,origin+(a+b)/2-Vector3.UP*0.43)
		world._obstacles.add_child(guard)


func roof(height: float) -> void:
	if not world._materials.has(ROOF):
		world._materials[ROOF] = Materials.surface("membrane",Color("#5a6167"))
	# Split the roof slab around the staircase, never across its opening.
	for span in [Vector2(-WIDTH/2,-CORE_HALF),Vector2(-0.5,WIDTH/2)]:
		box(Vector3((span.x+span.y)/2,height-0.10,0),Vector3(span.y-span.x,0.20,DEPTH),ROOF,true)
	for span in [Vector2(-DEPTH/2,STAIR_REAR),Vector2(STAIR_FRONT,DEPTH/2)]:
		box(Vector3(-2.65,height-0.10,(span.x+span.y)/2),Vector3(4.30,0.20,span.y-span.x),ROOF,true)
	# Stair headhouse with a physical door onto the flat roof.
	var room_front := 1.65
	var room_depth := room_front-STAIR_REAR
	for x in [-4.8,-0.5]:
		box(Vector3(x,height+1.32,(room_front+STAIR_REAR)/2),Vector3(0.18,2.64,room_depth),LINER,true)
	box(Vector3(-2.65,height+1.32,STAIR_REAR),Vector3(4.30,2.64,0.18),LINER,true)
	for span in [Vector2(-4.8,-4.2),Vector2(-2.7,-0.5)]:
		box(Vector3((span.x+span.y)/2,height+1.32,room_front),Vector3(span.y-span.x,2.64,0.18),LINER,true)
	box(Vector3(-3.45,height+2.385,room_front),Vector3(1.5,0.51,0.18),LINER,true)
	box(Vector3(-2.65,height+2.74,(room_front+STAIR_REAR)/2),Vector3(4.68,0.20,room_depth+0.36),ROOF,true)
	door(Vector3(-4.2,height,room_front),true)
	city.add_sign("ВЫХОД НА КРОВЛЮ",origin+Vector3(-3.45,height+2.38,room_front-0.10),0.0038,PI)
	city.add_sign("ЛЕСТНИЦА",origin+Vector3(-3.45,height+2.38,room_front+0.10),0.005)
	# Protect the unused side of the opening at roof level.
	box(Vector3(-3.70,height+0.51,STAIR_FRONT),Vector3(2.0,1.02,0.07),FRAME,true)
	box(Vector3(-2.65,height+2.60,0.5),Vector3(1.7,0.045,0.13),WARM_LIGHT)
	var fixture := OmniLight3D.new()
	fixture.position = origin+Vector3(-2.65,height+2.4,0.5)
	fixture.light_color = Color(WARM_LIGHT)
	fixture.omni_range = 5.0
	fixture.light_energy = 0.7
	world.add_child(fixture)
	# Parapet, raised metal caps, membrane seams and service walkway.
	for side in [-1,1]:
		box(Vector3(0,height+0.55,side*9.39),Vector3(WIDTH,1.10,0.20),BASE,true)
		box(Vector3(side*10.90,height+0.55,0),Vector3(0.20,1.10,18.55),BASE,true)
		box(Vector3(0,height+1.13,side*9.39),Vector3(WIDTH,0.07,0.30),LIGHT)
		box(Vector3(side*10.90,height+1.13,0),Vector3(0.30,0.07,18.55),LIGHT)
	for x in range(-9,11,2):
		box(Vector3(x,height+0.005,5.5),Vector3(0.035,0.012,7.4),"#353b40")
	for i in 12:
		box(Vector3(-5.3+i*0.78,height+0.035,3.2),Vector3(0.74,0.07,1.15),SERVICE_PAVER)
	for i in 7:
		box(Vector3(4.1,height+0.035,2.3-i*0.78),Vector3(1.15,0.07,0.74),SERVICE_PAVER)
	# Lift overrun, ventilation housings, louvers, and drain grates.
	box(Vector3(2.1,height+0.98,-2.0),Vector3(3.0,1.96,2.9),BASE,true)
	box(Vector3(2.1,height+2.02,-2.0),Vector3(3.24,0.12,3.14),ROOF)
	for x in [-7.3,7.3]:
		box(Vector3(x,height+0.16,-5.4),Vector3(2.9,0.32,2.9),TILE,true)
		box(Vector3(x,height+0.97,-5.4),Vector3(2.55,1.30,2.55),LINER,true)
		box(Vector3(x,height+1.68,-5.4),Vector3(2.75,0.12,2.75),FRAME,true)
		for grille in 6:
			box(Vector3(x,height+0.51+grille*0.17,-4.10),Vector3(2.1,0.075,0.05),FRAME)
		for k in 5:
			box(Vector3(x-0.24+k*0.12,height+0.014,7.8),Vector3(0.07,0.025,0.45),FRAME)
	for x in [6.4,8.0]:
		world._pole(origin+Vector3(x,height+0.52,-0.8),1.04,0.13,FRAME)
		box(Vector3(x,height+1.06,-0.8),Vector3(0.44,0.10,0.44),LIGHT)


func door(at: Vector3, rooftop: bool, glazed := false) -> void:
	var entry := Door.new()
	entry.position = origin+at
	entry.roof = rooftop
	entry.lock_profile = "residential"
	entry.glazed = glazed
	world.add_child(entry)


func box(offset: Vector3, size: Vector3, paint: String, solid := false, yaw := 0.0) -> void:
	world._box(origin+offset,size,paint,solid,yaw)

func _terrace(height: float, number: int) -> void:
	var at := Vector3(0,height,6.35)
	for side in [-1,1]:
		var p := at+Vector3(side*3.85,0,0)
		if number%2==0:
			box(p+Vector3.UP*0.36,Vector3(3.45,0.72,1.34),UPHOLSTERY,true)
			box(p+Vector3.UP*0.86,Vector3(3.21,0.54,1.23),"#5d774f")
		else:
			world._bench(origin+p,PI)
			for dx in [-1.62,1.62]:
				box(p+Vector3(dx,1.32,0),Vector3(0.13,2.64,0.13),FRAME,true)
			for rib in 7:
				box(p+Vector3(0,2.66,rib*0.38-1.14),Vector3(3.64,0.12,0.21),UPHOLSTERY)
