extends RefCounted

const Lift = preload("res://lift.gd")
const Door = preload("res://door.gd")
const Materials = preload("res://surface_materials.gd")
const SERVICE := "#a3a9ae"
const DESK := "#a98b71"
const SEAT := "#48565d"
const OFFICE_FLOOR := "#727d80"
const MEMBRANE := "#424950"
const STONE := "#d0c8b7"
const BRASS := "#b58a54"
const DARK := "#243740"
const FLOOR := "#626667"
const WINDOW := "#bfe5ee"
const METAL := "#86989b"

const WEST_AT := Vector3(155,0,88)
const SPIRAL_AT := Vector3(215,0,88)
const WEST_ROOF := 242.4 - 2.86
const SPIRAL_ROOF := 246.0 - 2.86
const BRIDGE_TOWER_SCALE := 2.5
const BRIDGE_RAIL_Z := 3.35

var city: RefCounted
var world: Node3D
var origin: Vector3
var footprint_scale := 1.0

func build(expansion: RefCounted) -> void:
	city = expansion
	world = city.world
	world._materials[WINDOW] = Materials.glazing(Color(0.69,0.85,0.92,0.24))
	world._materials[FLOOR] = Materials.surface("stone",Color("#90999d"))
	world._materials[STONE] = Materials.surface("stone",Color("#dfd9cf"))
	world._materials[METAL] = Materials.surface("metal",Color("#a9b5b9"))
	world._materials[BRASS] = Materials.surface("metal",Color("#bfa071"))
	world._materials[DARK] = Materials.surface("painted",Color("#334653"))
	world._materials[MEMBRANE] = Materials.surface("membrane",Color("#565e65"))
	world._materials[SERVICE] = Materials.surface("concrete",Color(SERVICE))
	world._materials[DESK] = Materials.surface("wood",Color(DESK))
	world._materials[SEAT] = Materials.surface("fabric",Color(SEAT))
	world._materials[OFFICE_FLOOR] = Materials.surface("fabric",Color(OFFICE_FLOOR))
	world._materials["#fff0c4"] = Materials.surface("light",Color("#fff0c4"))
	if world.staged: await world.progress.call(58,"Деловой центр   1 / 4")
	tower(WEST_AT,WEST_ROOF,62,"РУБЕЖ","#3d708b",1,1,BRIDGE_TOWER_SCALE)
	if world.staged: await world.progress.call(60,"Деловой центр   2 / 4")
	tower(SPIRAL_AT,SPIRAL_ROOF,52,"СПИРАЛЬ","#408587",-1,3,BRIDGE_TOWER_SCALE)
	if world.staged: await world.progress.call(62,"Деловой центр   3 / 4")
	tower(Vector3(230,0,151),374.0-3.53,97,"ПАНОРАМА","#31556d",0,2,2.85)
	if world.staged: await world.progress.call(64,"Деловой центр   4 / 4")
	tower(Vector3(162,0,151),354.3-2.86,85,"ГОРИЗОНТ","#557786",0,0,2.65)

func tower(at: Vector3, height: float, levels: int, title: String, tint: String, bridge_side: int, profile: int, scale_xz: float) -> void:
	origin = at
	footprint_scale = scale_xz
	var storey := (height-6.1)/(levels-2)
	var top_floor := height-storey
	lobby(title)
	# Keep the lobby and the top office level playable. The central lift shaft
	# remains empty through every sealed intermediate storey.
	var upper_width := 16.0
	var upper_depth := 15.0
	for level in range(2,levels):
		var scale_factor := 1.0
		var yaw := 0.0
		match profile:
			1:
				if level >= levels - maxi(5, levels/4):
					scale_factor = 0.86
				# The top deck projects back to the skybridge edge.
			2:
				scale_factor = 1.0 - floorf((level-2)*4.0/(levels-2))*0.065
			3:
				yaw = float(level-2)*2.62/(levels-3)
				scale_factor = 0.78
		upper_width = 16.0 * scale_factor
		upper_depth = 15.0 * scale_factor
		var deck := 6.1+(level-2)*storey
		var axes := Basis(Vector3.UP,yaw)
		if level == levels-1:
			office_shell(deck,storey,upper_width,upper_depth,yaw)
		else:
			var section_height := storey-0.20 if level == levels-2 else storey
			shaft_section(deck+section_height/2,section_height,upper_width,upper_depth,1.0,yaw,tint)
		# Exterior bands are strips, not full solid slabs through the shaft.
		for side in [-1,1]:
			part(axes*Vector3(0,deck+0.12,side*(upper_depth/2+0.03)),Vector3(upper_width+0.10,0.24,0.14),DARK,false,yaw)
			part(axes*Vector3(side*(upper_width/2+0.03),deck+0.12,0),Vector3(0.14,0.24,upper_depth-0.10),DARK,false,yaw)
		var mullions := BRASS if profile == 1 else METAL
		for side in [-1,1]:
			# Express the twist and setbacks with deep edge fins and lit spandrels.
			var accent := BRASS if profile==1 else ("#fff0c4" if profile==3 else METAL)
			var corner := axes*Vector3(side*(upper_width/2+0.08),deck+storey*0.5,side*(upper_depth/2+0.08))
			part(corner,Vector3(0.26,storey,0.26),accent,false,yaw)
			if level%6==profile:
				part(axes*Vector3(0,deck+0.55,side*(upper_depth/2+0.14)),Vector3(upper_width,0.18,0.17),"#fff0c4",false,yaw)
			if level%3==0:
				var lit_x: float =  ((level*7+profile)%6-2.5)*upper_width/8
				part(axes*Vector3(lit_x,deck+storey*0.57,side*(upper_depth/2+0.055)),Vector3(upper_width/8-0.18,storey*0.56,0.024),"#ffe4b2",false,yaw)
			for bay in range(1,8,2):
				var x := (bay/8.0-0.5)*upper_width
				var z := (bay/8.0-0.5)*upper_depth
				part(axes*Vector3(x,deck+storey*0.52,side*(upper_depth/2+0.035)),Vector3(0.067,storey-0.29,0.06),mullions,false,yaw)
				part(axes*Vector3(side*(upper_width/2+0.035),deck+storey*0.52,z),Vector3(0.06,storey-0.29,0.067),mullions,false,yaw)
			if level % 4 == 1:
				part(axes*Vector3(0,deck+storey-0.34,side*(upper_depth/2+0.041)),Vector3(upper_width-0.08,0.22,0.08),"#7198aa",false,yaw)
	office_interior(top_floor,levels)
	roof(height,bridge_side,profile,top_floor)
	var lift := Lift.new()
	lift.name = "OfficeLift_%s" % title
	lift.decor_style = "office"
	lift.floors = 2
	lift.floor_height = top_floor
	lift.express_top_floor = levels
	lift.travel_speed = 8.0
	lift.acceleration = 1.6
	lift.position = origin
	world.add_child(lift)


# Four non-overlapping strips around a centred square opening.
func shaft_section(y: float, thickness: float, w: float, d: float, hole: float, yaw: float, tint: String) -> void:
	var axes := Basis(Vector3.UP,yaw)
	for side in [-1,1]:
		part(axes*Vector3(side*(w/2+hole)/2,y,0),Vector3(w/2-hole,thickness,d),tint,true,yaw)
		part(axes*Vector3(0,y,side*(d/2+hole)/2),Vector3(hole*2,thickness,d/2-hole),tint,true,yaw)


func lobby(title: String) -> void:
	var shaft_half := 1.30/footprint_scale
	shaft_section(-0.075,0.15,16,15,shaft_half,0.0,FLOOR)
	shaft_section(5.97,0.24,16.2,15.2,shaft_half,0.0,STONE)
	part(Vector3(0,2.95,-7.35),Vector3(16,5.9,0.28),STONE,true)
	for side in [-1,1]:
		part(Vector3(side*7.93,2.95,0),Vector3(0.13,5.9,15),WINDOW,true)
		part(Vector3(side*4.85,2.95,7.44),Vector3(6.26,5.9,0.13),WINDOW,true)
		for bay in range(1,8):
			part(Vector3(side*7.85,2.95,bay*1.86-7.45),Vector3(0.13,5.9,0.095),METAL)
		for x in [2.4,4.2,6.0,7.8]:
			part(Vector3(side*x,2.95,7.38),Vector3(0.11,5.9,0.12),METAL)
		for z in [-3.6,2.9]:
			world._pole(place(Vector3(side*4.2,2.95,z)),5.9,0.34,STONE)
			part(Vector3(side*4.2,2.95,z),Vector3(0.45,5.9,0.45),STONE,true)
		for z in [-2.8,2.1]:
			part(Vector3(side*5.7,5.80,z),Vector3(0.18,0.044,3.1),"#fff0c4")
		world._bench(place(Vector3(side*5.55,0.015,3.7)),PI/2)
		part(Vector3(side*6.1,0.32,-1),Vector3(1.05,0.65,1.05),DARK,true)
		world._instance("leaves", "#628476",place(Vector3(side*6.1,1.12,-1)),Vector3(1.25,1.45,1.25))
	light(Vector3(0,5.25,-2.5), 10.0, 0.65)
	# Keep decorative joints out of the moving cabin.
	for x in range(-7,8):
		if x != 0:
			part(Vector3(x,0.008,0),Vector3(0.013,0.012,14.7),"#a9a09a")
		else:
			for side in [-1,1]:
				part(Vector3(0,0.008,side*(7.35+shaft_half)/2),Vector3(0.013,0.012,7.35-shaft_half),"#a9a09a")
	for z in range(-7,8):
		if z != 0:
			part(Vector3(0,0.011,z),Vector3(15.7,0.012,0.013),"#a9a09a")
		else:
			for side in [-1,1]:
				part(Vector3(side*(7.85+shaft_half)/2,0.011,0),Vector3(7.85-shaft_half,0.012,0.013),"#a9a09a")
	part(Vector3(0,4.45,7.44),Vector3(3.44,2.90,0.13),WINDOW,true)
	part(Vector3(0,3.04,8.05),Vector3(4.5,0.21,1.25),DARK)
	city.add_sign(title, place(Vector3(0,3.48,7.57)),0.018)
	part(Vector3(4.4,0.57,-3.9),Vector3(2.2,1.14,0.9),STONE,true)
	part(Vector3(4.4,0.95,-3.42),Vector3(2.0,0.09,0.05),BRASS)
	# Glazed entrance and reception, with a clear route to the lift.
	var edge := 1.72*footprint_scale
	var front := 7.44*footprint_scale
	for side in [-1,1]:
		world._box(origin+Vector3(side*(edge+1.52)/2,1.50,front),Vector3(edge-1.52,3.0,0.13),WINDOW,true)
		var entry := Door.new()
		entry.glazed = true
		entry.position = origin+Vector3(side*1.52,0,front)
		entry.rotation.y = PI if side > 0 else 0.0
		entry.swing_direction = -1.0 if side > 0 else 1.0
		world.add_child(entry)
	world._box(origin+Vector3(0,2.565,front),Vector3(3.04,0.87,0.13),WINDOW,true)
	part(Vector3(0,0.018,5.9),Vector3(2.5,0.035,1.2),DARK)
	city.add_sign("РЕСЕПШЕН",place(Vector3(4.4,1.37,-3.39)),0.008)
	for x in [-2.7,2.7]:
		part(Vector3(x,0.50,2.7),Vector3(0.33,1.0,0.7),METAL,true)
		part(Vector3(x,1.025,2.7),Vector3(0.34,0.05,0.72),DARK)
	lobby_core()
	lift_surround(0.0)
	world._box(origin+Vector3(0,4.3825,1.36),Vector3(2.64,2.935,0.12),STONE,true)
	city.add_sign("СКОРОСТНОЙ ЛИФТ",origin+Vector3(0,3.16,1.43),0.0045)


func lobby_core() -> void:
	# Closed service volumes form a realistic elevator bank around the working lift.
	# All dimensions leave at least 1.50 m from the centre of the lift shaft.
	for side in [-1,1]:
		part(Vector3(side*1.9,2.925,-1.45),Vector3(2.6,5.85,3.90),STONE,true)
		var front := 0.50*footprint_scale
		for bay in [1.35,2.45]:
			var x: float = side*bay*footprint_scale
			world._box(origin+Vector3(x,1.19,front+0.035),Vector3(1.86,2.38,0.07),BRASS)
			for leaf in [-1,1]:
				world._box(origin+Vector3(x+leaf*0.39,1.12,front+0.095),Vector3(0.76,2.20,0.05),METAL)
			world._box(origin+Vector3(x,2.57,front+0.065),Vector3(0.48,0.19,0.08),DARK)
			city.add_sign("—",origin+Vector3(x,2.57,front+0.112),0.004)
		city.add_sign("СЛУЖЕБНЫЕ ЛИФТЫ",place(Vector3(side*1.9,3.25,0.54)),0.0055)
	part(Vector3(0,2.925,-2.0),Vector3(1.2,5.85,2.80),STONE,true)


func lift_surround(y: float) -> void:
	# Trim sits outside the lift's own landing panels and shaft.
	for side in [-1,1]:
		world._box(origin+Vector3(side*1.65,y+1.36,1.29),Vector3(0.66,2.72,0.28),STONE,true)
	world._box(origin+Vector3(0,y+2.82,1.29),Vector3(3.96,0.19,0.28),STONE)


func office_shell(y: float, storey: float, w: float, d: float, yaw: float) -> void:
	shaft_section(y-0.10,0.20,w,d,1.0,yaw,OFFICE_FLOOR)
	# A level trim deck closes the larger rotated shaft opening around the fixed lift.
	shaft_section(y-0.082,0.20,3.0,3.0,1.30/footprint_scale,0.0,FLOOR)
	var axes := Basis(Vector3.UP,yaw)
	var wall_h := storey-0.26
	for side in [-1,1]:
		part(axes*Vector3(0,y+wall_h/2,side*(d/2-0.07)),Vector3(w,wall_h,0.14),WINDOW,true,yaw)
		part(axes*Vector3(side*(w/2-0.07),y+wall_h/2,0),Vector3(0.14,wall_h,d-0.28),WINDOW,true,yaw)
		part(axes*Vector3(0,y+0.30,side*(d/2-0.16)),Vector3(w-0.28,0.60,0.16),DARK,true,yaw)
		part(axes*Vector3(side*(w/2-0.16),y+0.30,0),Vector3(0.16,0.60,d-0.60),DARK,true,yaw)


func office_interior(y: float, levels: int) -> void:
	lift_surround(y)
	city.add_sign("%02d ЭТАЖ · ОФИСЫ" % levels,origin+Vector3(0,y+3.05,1.48),0.008)
	# Meeting room with glass partitions, a central table, seats and display.
	for z in [-2.9,-0.9]:
		part(Vector3(2.3,y+1.35,z),Vector3(0.065,2.70,1.45),WINDOW,true)
		part(Vector3(2.3,y+1.35,z-0.72),Vector3(0.10,2.70,0.065),METAL)
	part(Vector3(3.4,y+1.35,-3.65),Vector3(2.2,2.70,0.08),WINDOW,true)
	part(Vector3(3.4,y+1.35,-0.14),Vector3(2.2,2.70,0.08),WINDOW,true)
	part(Vector3(4.5,y+1.35,-1.895),Vector3(0.08,2.70,3.43),WINDOW,true)
	part(Vector3(3.4,y+0.72,-1.9),Vector3(1.40,0.12,1.04),DESK,true)
	for x in [2.95,3.85]:
		part(Vector3(x,y+0.32,-1.9),Vector3(0.12,0.64,0.75),METAL,true)
	for z in [-2.65,-1.15]:
		for x in [2.95,3.85]:
			part(Vector3(x,y+0.46,z),Vector3(0.36,0.12,0.36),SEAT,true)
			part(Vector3(x,y+0.79,z+signf(z+1.9)*0.16),Vector3(0.36,0.60,0.08),SEAT)
	part(Vector3(3.4,y+1.62,-3.56),Vector3(1.25,0.86,0.06),DARK)
	# Open-plan workstations and a lounge leave the central access corridor clear.
	for x in [-3.0,3.0]:
		for z in [2.10,3.35]:
			part(Vector3(x,y+0.75,z),Vector3(1.18,0.12,0.65),DESK,true)
			for side in [-1,1]:
				part(Vector3(x+side*0.48,y+0.345,z),Vector3(0.08,0.69,0.55),METAL,true)
			part(Vector3(x,y+1.04,z-0.16),Vector3(0.48,0.42,0.07),DARK)
			part(Vector3(x,y+0.42,z+0.67),Vector3(0.38,0.10,0.38),SEAT,true)
		part(Vector3(x,y+3.15,2.9),Vector3(1.6,0.055,0.15),"#fff0c4")
	light(Vector3(0,y+2.95,2.3),12.0,0.85)
	light(Vector3(3.7,y+2.6,-1.9),7.0,0.55)
	city.add_sign("ТЕХНИЧЕСКАЯ ЛЕСТНИЦА",place(Vector3(-2.7,y+2.48,-3.71)),0.007,PI)


func roof(height: float, bridge_side: int, profile: int, top_floor: float) -> void:
	# Preserve the skybridge deck dimensions while leaving a real stair opening.
	for span in [Vector2(-8,-3.25),Vector2(-2.15,8)]:
		part(Vector3((span.x+span.y)/2,height-0.13,0),Vector3(span.y-span.x,0.26,15),MEMBRANE,true)
	for span in [Vector2(-7.5,-3.8),Vector2(-0.3,7.5)]:
		part(Vector3(-2.7,height-0.13,(span.x+span.y)/2),Vector3(1.10,0.26,span.y-span.x),MEMBRANE,true)
	stair_headhouse(top_floor,height)
	# Distinct skyline crowns; keep the bridge approach and stairs free.
	if profile == 2:
		for i in 3:
			var mast := place(Vector3(0.65+i*0.44,height+2.7,-4.4))
			var rise := 22.0-i*5.0
			world._pole(mast+Vector3.UP*rise/2,rise,0.2,METAL)
			world._box(mast+Vector3.UP*rise,Vector3(0.55,0.55,0.55),"#fff0c4")
	elif profile == 1:
		for rib in range(-4,5):
			var rise: float = 6.0+rib*0.85
			part(Vector3(rib*0.95,height+rise/2,-6.84),Vector3(0.14,rise,0.18),BRASS,true)
			part(Vector3(rib*0.95,height+rise,-6.84),Vector3(0.15,0.22,0.2),"#fff0c4")
	elif profile == 3:
		for i in 12:
			var a := i*TAU/12.0
			part(Vector3(0.8+1.8*cos(a),height+3.35,-4.4+1.8*sin(a)),Vector3(0.13,0.45,0.98),"#fff0c4",false,-a)
	else:
		for i in [-1,1]:
			part(Vector3(i*2.0,height+0.38,5.9),Vector3(2.4,0.76,0.94),STONE,true)
			part(Vector3(i*2.0,height+0.94,5.9),Vector3(2.26,0.58,0.83),"#5d774f")
			world._bench(place(Vector3(i*2.0,height,4.35)),0.0)
	for side in [-1,1]:
		part(Vector3(0,height+0.32,side*7.35),Vector3(15.72,0.64,0.14),SERVICE)
		part(Vector3(0,height+0.96,side*7.35),Vector3(15.72,0.64,0.07),WINDOW)
		guard_collision(Vector3(0,height+0.66,side*7.35),Vector3(15.72,1.32,0.14))
		part(Vector3(0,height+1.30,side*7.35),Vector3(15.87,0.055,0.08),METAL)
		for x in [-7.85,-5.24,-2.62,0,2.62,5.24,7.85]:
			part(Vector3(x,height+0.66,side*7.35),Vector3(0.055,1.32,0.082),METAL)
		if side == bridge_side:
			# The bridge connector lies on this exact line, eliminating the
			# offset pocket between the two solid guardrails.
			var opening := (BRIDGE_RAIL_Z-0.10)/footprint_scale
			var outer := 7.365
			for section in [-1,1]:
				side_rail(side,section*(outer+opening)/2,outer-opening,height,8.0-0.42/footprint_scale)
		else:
			side_rail(side,0,14.73,height)
		# Equipment is set back from the edge and the bridge approach.
		for z in [-5.0,5.0]:
			var x: float = side*5.2
			part(Vector3(x,height+0.16,z),Vector3(2.4,0.32,1.65),SERVICE,true)
			part(Vector3(x,height+0.98,z),Vector3(2.18,1.32,1.43),METAL,true)
			part(Vector3(x,height+1.70,z),Vector3(2.28,0.12,1.53),DARK)
			for grille in 6:
				part(Vector3(x,height+0.52+grille*0.17,z+0.73),Vector3(1.88,0.075,0.055),DARK)
		for n in 5:
			part(Vector3(side*6.8+n*0.06,height+0.012,6.65),Vector3(0.032,0.024,0.28),METAL)
	# The path bends around the stair headhouse and meets the bridge at z=0.
	for x in range(-7,8):
		part(Vector3(x,height+0.035,1.95),Vector3(0.94,0.07,0.96),SERVICE)
	for side in [-1,1]:
		for z in [0.0,0.97]:
			part(Vector3(side*7,height+0.035,z),Vector3(0.94,0.07,0.90),SERVICE)
	part(Vector3(-2.7,height+0.035,1.435),Vector3(0.62,0.07,0.07),SERVICE)
	# Service housing above the lift shaft, plus the rear mechanical plant.
	part(Vector3(0,height+0.62,0),Vector3(1.65,1.24,1.65),SERVICE,true)
	part(Vector3(0,height+1.29,0),Vector3(1.77,0.10,1.77),MEMBRANE)
	part(Vector3(0.7,height+1.30,-4.4),Vector3(2.9,2.60,2.75),SERVICE,true)
	part(Vector3(0.7,height+2.67,-4.4),Vector3(3.04,0.14,2.89),MEMBRANE)
	for n in 8:
		part(Vector3(0.7,height+0.55+n*0.19,-3.0),Vector3(2.45,0.075,0.07),DARK)
	if profile == 2:
		part(Vector3(3.2,height+1.15,-3.7),Vector3(0.85,2.30,0.85),METAL,true)
		world._pole(place(Vector3(3.2,height+3.65,-3.7)),2.70,0.09,METAL)
	else:
		part(Vector3(3.4,height+0.65,-3.6),Vector3(1.65,1.30,0.9),DARK,true)
		part(Vector3(3.4,height+1.35,-3.6),Vector3(1.75,0.10,1.0),METAL)
	# Membrane seams, outside the stair opening and the walking strip.
	for x in range(-7,8,2):
		for z in [-6.65,3.0]:
			part(Vector3(x,height+0.005,z),Vector3(0.025,0.012,1.25),DARK)


func stair_headhouse(y: float, height: float) -> void:
	var rise := height-y
	var steps := ceili(rise/0.17)
	var run := 3.5
	for i in steps:
		var step_top := y+rise*(i+1)/steps
		var z := -3.8+run*(i+0.5)/steps
		part(Vector3(-2.7,step_top-0.09,z),Vector3(1.10,0.18,run/steps),SERVICE)
		part(Vector3(-2.7,step_top+0.006,z-run/steps*0.37),Vector3(1.08,0.012,0.035),DARK)
	# Continuous collision ramp aligns with the treads and both floor levels.
	var run_world := run*footprint_scale
	var axes := Basis(Vector3.RIGHT,-atan2(rise,run_world))
	var length := sqrt(rise*rise+run_world*run_world)
	var center := place(Vector3(-2.7,y+rise/2,-2.05))-axes.y*0.10
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.10*footprint_scale,0.20,length)
	collision.shape = shape
	collision.transform = Transform3D(axes,center)
	world._obstacles.add_child(collision)
	for x in [-3.30,-2.10]:
		part(Vector3(x,y+rise/2,-2.05),Vector3(0.10,rise,3.50),SERVICE,true)
		part(Vector3(x,height+1.40,-1.30),Vector3(0.10,2.80,5.30),SERVICE,true)
		world._rod(place(Vector3(x-signf(x+2.7)*0.10,y+0.95,-3.8)),place(Vector3(x-signf(x+2.7)*0.10,height+0.95,-0.3)),0.035,METAL)
	part(Vector3(-2.7,y+rise/2,-0.25),Vector3(1.10,rise,0.10),SERVICE,true)
	part(Vector3(-2.7,height+1.40,-3.95),Vector3(1.30,2.80,0.10),SERVICE,true)
	var door_half := 0.75/footprint_scale
	for side in [-1,1]:
		part(Vector3(-2.7+side*(0.65+door_half)/2,height+1.40,1.35),Vector3(0.65-door_half,2.80,0.10),SERVICE,true)
	part(Vector3(-2.7,height+2.465,1.35),Vector3(door_half*2,0.67,0.10),SERVICE,true)
	part(Vector3(-2.7,height+2.88,-1.30),Vector3(1.44,0.16,5.44),MEMBRANE,true)
	var exit := Door.new()
	exit.roof = true
	exit.lock_profile = "office"
	exit.position = place(Vector3(-2.7,height,1.35))+Vector3.LEFT*0.75
	world.add_child(exit)
	city.add_sign("ВЫХОД НА КРОВЛЮ",place(Vector3(-2.7,height+2.48,1.29)),0.007,PI)
	light(Vector3(-2.7,height+2.45,0.35),5.0,0.65)

func side_rail(side: int, z: float, length: float, height: float, edge_x := 7.87) -> void:
	var x := side * edge_x
	part(Vector3(x,height+0.32,z),Vector3(0.14,0.64,length),SERVICE)
	part(Vector3(x,height+0.96,z),Vector3(0.07,0.64,length),WINDOW)
	guard_collision(Vector3(x,height+0.66,z),Vector3(0.14,1.32,length))
	part(Vector3(x,height+1.30,z),Vector3(0.08,0.055,length),METAL)
	for i in 4:
		part(Vector3(x,height+0.66,z+(i/3.0-0.5)*length),Vector3(0.082,1.32,0.055),METAL)

# One smooth solid per guard instead of a stepped stack of glass and concrete.
func guard_collision(offset: Vector3, dimensions: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = dimensions*Vector3(footprint_scale,1,footprint_scale)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = place(offset)
	world._obstacles.add_child(collider)

func light(at: Vector3, radius: float, energy: float) -> void:
	var fixture := OmniLight3D.new()
	fixture.position = place(at)
	fixture.omni_range = radius
	fixture.light_color = Color("#fff0d6")
	fixture.light_energy = energy
	world.add_child(fixture)

func part(offset: Vector3, dimensions: Vector3, tint: String, solid := false, yaw := 0.0) -> void:
	world._box(place(offset),dimensions*Vector3(footprint_scale,1,footprint_scale),tint,solid,yaw)

func place(offset: Vector3) -> Vector3:
	return origin + offset * Vector3(footprint_scale,1,footprint_scale)
