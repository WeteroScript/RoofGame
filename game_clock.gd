extends Node3D
## Shared accelerated clock: 1 real second = 1 game minute.
var minutes := 7.0*60.0
var sun: DirectionalLight3D
var environment: Environment
var sky: ProceduralSkyMaterial
var _update_in := 0.0
var warm_windows: StandardMaterial3D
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
	var day := smoothstep(-0.16,0.24,altitude)
	var twilight := 1.0-smoothstep(0.0,0.43,absf(altitude))
	var noon := smoothstep(0.0,0.80,altitude)
	var daylight := smoothstep(-0.04,0.16,altitude)
	sun.rotation_degrees = Vector3(-maxf(3.0,altitude*70.0),rad_to_deg(angle)+70.0,0)
	sun.light_energy = 0.025+daylight*lerpf(0.76,1.04,noon)
	sun.shadow_enabled = daylight>0.08
	sun.light_color = Color("#98b7ef").lerp(Color("#fff2dd").lerp(Color("#ff9960"),twilight),daylight)
	environment.ambient_light_energy = lerpf(0.32,0.53,day)
	environment.ambient_light_color = Color("#91aada").lerp(Color("#cadffc"),day)
	var horizon := Color("#304463").lerp(Color("#c6e0ef"),day).lerp(Color("#ffac7c"),twilight*0.88)
	sky.sky_top_color = Color("#0a1229").lerp(Color("#397cb8"),day).lerp(Color("#555889"),twilight*0.62)
	sky.sky_horizon_color = horizon
	sky.ground_horizon_color = horizon.darkened(0.12)
	sky.ground_bottom_color = Color("#1b2430").lerp(Color("#776f59"),day)
	sky.sky_cover_modulate = Color("#38486e").lerp(Color("#fff9ed"),day).lerp(Color("#ffc195"),twilight*0.9)
	environment.fog_light_color = horizon
	environment.fog_density = 0.00145+0.0011*twilight
	var lamp_power := 1.0-smoothstep(-0.09,0.14,altitude)
	if warm_windows != null:
		warm_windows.emission_energy_multiplier = lerpf(0.05,1.35,lamp_power)
	for lamp in lamps:
		lamp.visible = lamp_power>0.01
		lamp.light_energy = lamp_power*2.4
