extends RefCounted
## Shared, seamless stylized material bank. One generated albedo per surface family.
## All surfaces use standard mesh UVs for Android renderer compatibility.
static var _textures: Dictionary = {}
static var _materials: Dictionary = {}

const PROFILES := {
	"concrete": [0.55,0.93,256],
	"panel": [0.50,0.92,256],
	"plaster": [0.80,0.90,256],
	"asphalt": [0.65,0.98,256],
	"paving": [0.50,0.86,512],
	"soil": [0.70,0.98,256],
	"grass": [0.70,0.97,256],
	"foliage": [0.65,0.94,256],
	"bark": [1.0,0.96,256],
	"brick": [1.0,0.91,512],
	"tile": [0.50,0.66,512],
	"terrazzo": [0.75,0.77,512],
	"porcelain": [0.65,0.44,512],
	"stone": [0.45,0.48,512],
	"membrane": [0.50,0.97,512],
	"wood": [0.80,0.66,512],
	"painted": [0.85,0.64,256],
	"metal": [0.80,0.37,256],
	"rubber": [1.25,0.94,256],
	"fabric": [1.0,0.93,256],
	"glass": [1.0,0.19,256],
	"water": [0.30,0.24,256],
	"plain": [1.0,0.80,0],
	"light": [1.0,0.48,0],
}

static func surface(kind: String, tint: Color, world_space := true) -> StandardMaterial3D:
	var key := kind+":"+tint.to_html()+":"+str(world_space)
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	var profile: Array = PROFILES.get(kind,PROFILES["plain"])
	mat.roughness = float(profile[1])
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if int(profile[2]) > 0:
		match kind:
			"asphalt":
				mat.albedo_texture = preload("res://textures/asphalt.jpg")
			"concrete":
				mat.albedo_texture = preload("res://textures/concrete.jpg")
			"membrane":
				mat.albedo_texture = preload("res://textures/bitumen.jpg")
			_:
				mat.albedo_texture = _texture(kind)
		# Use ordinary mesh UVs on every renderer. World triplanar mapping
		# on scaled MultiMesh instances loses the intended colours on some phones.
		if world_space and kind != "glass":
			var repeats := 6.0
			match kind:
				"asphalt","grass","soil":
					repeats = 48.0
				"paving","membrane","brick":
					repeats = 12.0
				"painted","metal","wood","fabric","rubber":
					repeats = 3.0
			mat.uv1_scale = Vector3(repeats,repeats,1.0)
		else:
			mat.uv1_scale = Vector3.ONE
	match kind:
		"foliage":
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.94
		"metal":
			mat.metallic = 0.50
		"painted":
			mat.metallic = 0.10
		"glass":
			mat.metallic = 0.20
			mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		"water":
			mat.metallic = 0.12
		"light":
			mat.emission_enabled = true
			mat.emission = tint
			mat.emission_energy_multiplier = 0.40
	_materials[key] = mat
	return mat


static func glazing(tint: Color) -> StandardMaterial3D:
	var key := "transparent:"+tint.to_html()
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = tint
	mat.roughness = 0.17
	mat.metallic = 0.08
	_materials[key] = mat
	return mat


static func _noise_data(size: int, seed: int, frequency: float) -> PackedByteArray:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = frequency
	noise.fractal_octaves = 3
	var image := noise.get_seamless_image(size,size)
	image.convert(Image.FORMAT_L8)
	return image.get_data()


static func _texture(kind: String) -> Texture2D:
	if _textures.has(kind):
		return _textures[kind] as Texture2D
	var size: int = PROFILES[kind][2]
	var seed: int = 1024+kind.hash()%100000
	var broad := _noise_data(size,seed,0.018)
	var fine := _noise_data(size,seed+43,0.19)
	var pixels := PackedByteArray()
	pixels.resize(size*size*4)
	var inv := 1.0/float(size)
	for y in size:
		var v := y*inv
		for x in size:
			var u := x*inv
			var i := y*size+x
			var n := float(broad[i])/255.0
			var f := float(fine[i])/255.0
			var value := 0.87+(n-0.5)*0.20+(f-0.5)*0.12
			var warmth := 0.0
			match kind:
				"concrete","panel":
					value = 0.86+(n-0.5)*0.25+(f-0.5)*0.14
					if f>0.86:
						value -= 0.08
				"plaster":
					value = 0.95+(n-0.5)*0.10+(f-0.5)*0.07
				"asphalt","soil":
					value = 0.84+(n-0.5)*0.13+(f-0.5)*0.34
					if f>0.80:
						value += 0.08
				"grass","foliage":
					var blades := sin(TAU*(u*39.0+v*13.0+n*0.8)) if kind == "grass" else 0.0
					value = 0.83+(n-0.5)*0.24+(f-0.5)*0.24+0.025*blades
					warmth = (n-0.5)*0.05
				"paving","tile":
					var columns := 4.0
					var rows := 4.0
					var row := floori(v*rows)
					var sx := fposmod(u*columns+(0.5*(row%2) if kind=="paving" else 0.0),1.0)
					var sy := fposmod(v*rows,1.0)
					var edge := minf(minf(sx,1.0-sx),minf(sy,1.0-sy))
					var tile_noise := sin(float(floori(u*columns+(0.5*(row%2) if kind=="paving" else 0.0)))*7.0+float(row)*11.0)
					value = 0.91+tile_noise*0.055+(n-0.5)*0.10+(f-0.5)*0.08
					if edge<0.022:
						value = 0.55+(f-0.5)*0.10
					elif edge<0.045:
						value *= 0.86+edge*2.9
				"brick":
					var row := floori(v*12.0)
					var bx := u*4.0+float(row%2)*0.5
					var sx := fposmod(bx,1.0)
					var sy := fposmod(v*12.0,1.0)
					var tone := sin(float(floori(bx))*8.1+float(row)*2.7)
					value = 0.87+tone*0.085+(n-0.5)*0.16+(f-0.5)*0.12
					if minf(sx,1.0-sx)<0.018 or minf(sy,1.0-sy)<0.055:
						value = 0.53+(f-0.5)*0.08
						warmth = -0.035
				"terrazzo","porcelain":
					value = 0.91+(n-0.5)*0.14
					if f>0.75 or f<0.25:
						value += (f-0.5)*0.38
					if kind == "porcelain":
						value = 0.93+(n-0.5)*0.12+(f-0.5)*0.08
				"stone":
					var vein := absf(sin(TAU*(u*2.0+v*3.0+(n-0.5)*0.72)))
					value = 0.94+(n-0.5)*0.13+(f-0.5)*0.05
					if vein<0.16:
						value -= (0.16-vein)*0.72
					warmth = (n-0.5)*0.035
				"membrane":
					var seam := minf(v,1.0-v)
					value = 0.84+(n-0.5)*0.15+(f-0.5)*0.28
					if seam<0.012:
						value *= 0.70
					elif seam<0.026:
						value *= 1.06
				"wood","bark":
					var grain := sin(TAU*(u*23.0+sin(TAU*v)*0.12+(n-0.5)*0.65))
					value = 0.90+0.045*grain+(n-0.5)*0.12+(f-0.5)*0.07
					if kind=="bark":
						value -= 0.13*pow(absf(grain),8.0)
					warmth = 0.035*grain
				"metal":
					var brush := sin(TAU*(v*96.0+f*0.14))
					value = 0.94+0.025*brush+(n-0.5)*0.06
				"painted":
					value = 0.95+(n-0.5)*0.08+(f-0.5)*0.06
				"rubber","fabric":
					value = 0.86+(f-0.5)*0.18
					if kind=="fabric":
						value += 0.05*sin(TAU*u*64.0)*sin(TAU*v*64.0)
				"glass":
					value = 0.91+0.075*cos(TAU*v*2.0)+(n-0.5)*0.04
				"water":
					value = 0.86+0.08*sin(TAU*(v*13.0+sin(TAU*u*2.0)*0.42))+(n-0.5)*0.08
			var j := i*4
			pixels[j] = roundi(clampf(value+warmth,0,1)*255)
			pixels[j+1] = roundi(clampf(value,0,1)*255)
			pixels[j+2] = roundi(clampf(value-warmth,0,1)*255)
			pixels[j+3] = 255
	var image := Image.create_from_data(size,size,false,Image.FORMAT_RGBA8,pixels)
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_textures[kind] = texture
	return texture

# One opaque, mipmapped facade card per lighting variant. No alpha sorting.
static func apartment_window(style: String) -> StandardMaterial3D:
	if _materials.has(style):
		return _materials[style]
	var lit := style == "window_lit"
	var sky := Color("#ffd996") if lit else Color("#92b6c8" if style == "window_sky" else "#627f93")
	var shade := Color("#ad693f") if lit else Color("#243541")
	var image := Image.create(128,128,false,Image.FORMAT_RGB8)
	for y in 128:
		var v := y/128.0
		for x in 128:
			var u := x/128.0
			var edge := mini(mini(x,127-x),mini(y,127-y))
			var bar := mini(abs(x-78),abs(y-36) if x>78 else 128)
			var color := sky.lerp(shade,smoothstep(0.0,0.94,v))
			if lit and (x<26 or x>105):
				color = color.darkened(0.18+0.07*cos(x*0.68))
			elif not lit and absf(u+0.46*v-0.65)<0.12:
				color = color.lightened(0.09)
			if edge<2:
				color = Color("#474846")
			elif edge<7 or bar<=2:
				color = Color("#dfd9c8")
			elif edge<9 or bar<=4 or y<14:
				color = color.darkened(0.45)
			image.set_pixel(x,y,color)
	image.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(image)
	mat.roughness = 0.32
	if lit:
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission = Color.WHITE
		mat.emission_energy_multiplier = 0.45
	_materials[style] = mat
	return mat

# Ground is in metres. Only materials used on horizontal surfaces need relief.
static var _relief: Dictionary = {}
static func ground_surface(kind: String, tint: Color) -> StandardMaterial3D:
	var key := "ground:"+kind+tint.to_html()
	if _materials.has(key):
		return _materials[key]
	var mat := surface(kind,tint,false).duplicate() as StandardMaterial3D
	var metres: float = {"asphalt":3.5,"paving":1.8,"grass":2.8,"soil":2.0}.get(kind,2.4)
	mat.uv1_scale = Vector3(1.0/metres,1.0/metres,1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if kind in ["asphalt","paving","concrete"]:
		if not _relief.has(kind):
			var height := mat.albedo_texture.get_image()
			height.clear_mipmaps()
			height.bump_map_to_normal_map(1.8 if kind=="paving" else 0.9)
			height.generate_mipmaps()
			_relief[kind] = ImageTexture.create_from_image(height)
		mat.normal_enabled = true
		mat.normal_texture = _relief[kind]
		mat.normal_scale = 0.68
	_materials[key] = mat
	return mat
