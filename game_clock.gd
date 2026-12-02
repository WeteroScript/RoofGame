extends Node3D
## Shared accelerated clock: 1 real second = 1 game minute.
var minutes := 7.0*60.0
var sun: DirectionalLight3D
var environment: Environment
var sky: ProceduralSkyMaterial
var _update_in := 0.0
var lamps: Array[OmniLight3D] = []

func _ready() -> void:
	add_to_group("game_clock")

func _process(delta: float) -> void:
	minutes += delta
	_update_in -= delta
	if _update_in <= 0.0:
		_update_in = 0.25
		update_lighting()

func format_time(value: float) -> String:
	var day_minute := posmod(floori(value),1440)
	return "%02d:%02d" % [day_minute/60,day_minute%60]

func update_lighting() -> void:
	if not is_instance_valid(sun):
		return
	var angle := (fposmod(minutes,1440.0)-360.0)*TAU/1440.0
	var altitude := sin(angle)
	var day := smoothstep(-0.15,0.22,altitude)
	var twilight := (1.0-smoothstep(0.0,0.35,absf(altitude)))*0.65
	sun.rotation_degrees = Vector3(-maxf(3.0,altitude*70.0),rad_to_deg(angle)+70.0,0)
	sun.light_energy = 0.04+day*0.52
	sun.shadow_enabled = day>0.15
	sun.light_color = Color("#ffefd9").lerp(Color("#ffa76f"),twilight)
	environment.ambient_light_energy = lerpf(0.27,0.64,day)
	environment.ambient_light_color = Color("#8399c9").lerp(Color("#dfe8f1"),day)
	sky.sky_top_color = Color("#10192f").lerp(Color("#779fc0"),day)
	sky.sky_horizon_color = Color("#283852").lerp(Color("#d0dce1"),day).lerp(Color("#e49b77"),twilight)
	sky.ground_horizon_color = Color("#202b3d").lerp(Color("#d2ceba"),day)
	sky.ground_bottom_color = Color("#1b2430").lerp(Color("#787968"),day)
	environment.fog_light_color = Color("#24334b").lerp(Color("#abbaaf"),day)
	for lamp in lamps:
		lamp.visible = day<0.7
