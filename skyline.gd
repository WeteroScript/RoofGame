extends RefCounted

const STONE := "#d0c8b7"
const BRASS := "#b58a54"
const DARK := "#243740"
const FLOOR := "#626667"
const WINDOW := "#bfe5ee"
const METAL := "#86989b"

const WEST_AT := Vector3(255,0,-43)
const SPIRAL_AT := Vector3(315,0,-43)
const WEST_ROOF := 242.4 - 2.86
const SPIRAL_ROOF := 246.0 - 2.86
const BRIDGE_TOWER_SCALE := 2.5

var city: RefCounted
var world: Node3D
var origin: Vector3
var footprint_scale := 1.0

func build(expansion: RefCounted) -> void:
	city = expansion
	world = city.world
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.65,0.83,0.88,0.28)
	glass.roughness = 0.21
	world._materials[WINDOW] = glass
	var polished := StandardMaterial3D.new()
	polished.albedo_color = Color(FLOOR)
	polished.roughness = 0.32
	world._materials[FLOOR] = polished
	var luminaire := StandardMaterial3D.new()
	luminaire.albedo_color = Color("#fff0c4")
	luminaire.emission_enabled = true
	luminaire.emission = Color("#ffe4ac")
	luminaire.emission_energy_multiplier = 0.55
	world._materials["#fff0c4"] = luminaire
	tower(WEST_AT,WEST_ROOF,62,"РУБЕЖ","#3d708b",1,1,BRIDGE_TOWER_SCALE)
	tower(SPIRAL_AT,SPIRAL_ROOF,52,"СПИРАЛЬ","#408587",-1,3,BRIDGE_TOWER_SCALE)
	tower(Vector3(330,0,20),374.0-3.53,97,"ПАНОРАМА","#31556d",0,2,2.85)
	tower(Vector3(262,0,20),354.3-2.86,85,"ГОРИЗОНТ","#557786",0,0,2.65)

func tower(at: Vector3, height: float, levels: int, title: String, tint: String, bridge_side: int, profile: int, scale_xz: float) -> void:
	origin = at
	footprint_scale = scale_xz
	lobby(title, height)
	var storey := (height-6.1)/(levels-2)
	# Keep the lobby hollow; stack the exterior shell above its ceiling.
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
		var section_height := storey-0.25 if level == levels - 1 else storey
		part(Vector3(0,deck+section_height/2,0),Vector3(upper_width,section_height,upper_depth),tint,true,yaw)
		part(Vector3(0,deck+0.12,0),Vector3(upper_width+0.10,0.24,upper_depth+0.10),DARK,false,yaw)
		var axes := Basis(Vector3.UP,yaw)
		var mullions := BRASS if profile == 1 else METAL
		for side in [-1,1]:
			for bay in range(1,8):
				var x := (bay/8.0-0.5)*upper_width
				var z := (bay/8.0-0.5)*upper_depth
				part(axes*Vector3(x,deck+storey*0.52,side*(upper_depth/2+0.035)),Vector3(0.067,storey-0.29,0.06),mullions,false,yaw)
				part(axes*Vector3(side*(upper_width/2+0.035),deck+storey*0.52,z),Vector3(0.06,storey-0.29,0.067),mullions,false,yaw)
			if level % 4 == 1:
				part(axes*Vector3(0,deck+storey-0.34,side*(upper_depth/2+0.041)),Vector3(upper_width-0.08,0.22,0.08),"#7198aa",false,yaw)
	roof(height, bridge_side, profile)

func lobby(title: String, height: float) -> void:
	part(Vector3(0,-0.06,0),Vector3(16,0.15,15),FLOOR,true)
	part(Vector3(0,5.97,0),Vector3(16.2,0.24,15.2),STONE,true)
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
	for x in range(-7,8):
		part(Vector3(x,0.017,0),Vector3(0.013,0.012,14.7),"#a9a09a")
	for z in range(-7,8):
		part(Vector3(0,0.022,z),Vector3(15.7,0.012,0.013),"#a9a09a")
	part(Vector3(0,4.45,7.44),Vector3(3.44,2.90,0.13),WINDOW,true)
	part(Vector3(0,3.04,8.05),Vector3(4.5,0.21,1.25),DARK)
	city.add_sign(title, place(Vector3(0,3.48,7.57)),0.018)
	part(Vector3(4.4,0.57,-3.9),Vector3(2.2,1.14,0.9),STONE,true)
	part(Vector3(4.4,0.95,-3.42),Vector3(2.0,0.09,0.05),BRASS)
	lift_portal(-6.75,0.0)
	city.add_sign("СМОТРОВАЯ",place(Vector3(0,2.61,-6.51)),0.011)
	city.terminal(place(Vector3(0,1.14,-6.75))+Vector3.FORWARD*-0.32,"Экспресс-лифт · на крышу",
		place(Vector3(0,height,3.95)),"#216563")

func lift_portal(z: float, y: float) -> void:
	world._box(place(Vector3(0,y+1.23,z)),Vector3(2.45,2.46,0.22),BRASS)
	for side in [-1,1]:
		world._box(place(Vector3(0,y+1.14,z))+Vector3(side*0.49,0,0.14),Vector3(0.965,2.28,0.09),DARK)

func roof(height: float, bridge_side: int, profile: int) -> void:
	part(Vector3(0,height-0.13,0),Vector3(16,0.26,15),FLOOR,true)
	for side in [-1,1]:
		part(Vector3(0,height+0.64,side*7.35),Vector3(15.72,1.28,0.07),WINDOW,true)
		part(Vector3(0,height+1.30,side*7.35),Vector3(15.87,0.055,0.08),METAL)
		for x in [-7.85,-5.24,-2.62,0,2.62,5.24,7.85]:
			part(Vector3(x,height+0.66,side*7.35),Vector3(0.055,1.32,0.082),METAL)
		if side == bridge_side:
			for section in [-1,1]:
				side_rail(side,section*4.37,5.99,height)
		else:
			side_rail(side,0,14.73,height)
		for z in [3.95,6.0]:
			part(Vector3(side*4.55,height+0.018,z),Vector3(0.7,0.036,1.94),"#a18462")
	lift_portal(2.72,height)
	city.terminal(place(Vector3(0,height+1.14,2.72))+Vector3.BACK*0.32,"Экспресс-лифт · в лобби",
		place(Vector3(0,0.015,-4.55)),"#216563")
	if profile == 2:
		gallery(height)
	else:
		part(Vector3(0,height+1.36,-4.6),Vector3(4.6,2.72,3.1),DARK,true)
		for x in [-1.4,0,1.4]:
			part(Vector3(x,height+2.79,-4.6),Vector3(0.82,0.14,1.48),METAL)
		for side in [-1,1]:
			world._bench(place(Vector3(side*5.3,height,-3.3)),side*PI/2)

func side_rail(side: int, z: float, length: float, height: float) -> void:
	var x := side * 7.87
	part(Vector3(x,height+0.64,z),Vector3(0.07,1.28,length),WINDOW,true)
	part(Vector3(x,height+1.30,z),Vector3(0.08,0.055,length),METAL)
	for i in 4:
		part(Vector3(x,height+0.66,z+(i/3.0-0.5)*length),Vector3(0.082,1.32,0.055),METAL)

func gallery(height: float) -> void:
	part(Vector3(0,height+3.44,-3.38),Vector3(14.55,0.18,7.10),DARK,true)
	part(Vector3(0,height+1.67,-6.83),Vector3(14.42,3.34,0.09),WINDOW,true)
	for side in [-1,1]:
		part(Vector3(side*7.19,height+1.67,-3.38),Vector3(0.09,3.34,6.94),WINDOW,true)
		part(Vector3(side*4.68,height+1.67,0.05),Vector3(4.95,3.34,0.09),WINDOW,true)
		for z in [-6.83,-5.05,-3.30,-1.55,0.05]:
			part(Vector3(side*7.16,height+1.67,z),Vector3(0.13,3.34,0.08),METAL)
		world._bench(place(Vector3(side*4.5,height,-3.6)),0.0)
		part(Vector3(side*4.4,height+3.33,-3.3),Vector3(0.08,0.045,5.8),"#fff0c4")
	for x in [-7.16,-5.38,-3.59,-1.79,0,1.79,3.59,5.38,7.16]:
		part(Vector3(x,height+1.67,-6.79),Vector3(0.08,3.34,0.13),METAL)
	light(Vector3(0,height+2.9,-3.3),9.0,0.43)
	city.add_sign("ПАНОРАМНАЯ ГАЛЕРЕЯ",place(Vector3(0,height+3.02,0.13)),0.011)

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
