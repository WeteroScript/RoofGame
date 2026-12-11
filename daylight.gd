extends RefCounted

# Bake the upper hemisphere once. Projecting onto a horizontal layer makes
# clouds converge towards the horizon and keeps both ends of the panorama joined.
static var _cover: Texture2D

static func cloud_cover() -> Texture2D:
	if _cover != null:
		return _cover
	const WIDTH := 512
	const HEIGHT := 256
	var noise := FastNoiseLite.new()
	noise.seed = 751
	noise.frequency = 1.65
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.53
	var image := Image.create(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8)
	image.fill(Color(1,1,1,0))
	for x in WIDTH:
		var azimuth := TAU*x/WIDTH
		var axis := Vector2(cos(azimuth),sin(azimuth)*1.45)
		for y in range(HEIGHT/2):
			var angle := PI*y/HEIGHT
			var fade := smoothstep(0.06,0.38,cos(angle))
			if fade <= 0.0:
				break
			var p := axis*tan(angle)
			var n := noise.get_noise_2dv(p)
			var density := smoothstep(-0.04,0.42,n)
			var rim := smoothstep(0.05,0.23,n)*(1.0-density)
			var shade := 0.98-0.18*density+0.12*rim
			image.set_pixel(x,y,Color(shade,shade,1.0-0.12*density,fade*density*0.88))
	image.generate_mipmaps()
	_cover = ImageTexture.create_from_image(image)
	return _cover
