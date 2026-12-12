extends Control

const UI = preload("res://roof_ui.gd")
const Progress = preload("res://progress.gd")
var profile := Progress.new()
var trail_button: Button
var column := VBoxContainer.new()
var loading := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(column)
	column.add_theme_constant_override("separation",12)
	UI.label(column,"ROOF  /  GAME",56)
	UI.label(column,"О Г Н И   Г О Р О Д А",19,UI.ICE)
	var line := Control.new()
	line.custom_minimum_size.y = 18
	column.add_child(line)
	var race := UI.button(column,"Ночной забег    ›    %d очк." % profile.best,_open.bind("night_run"),true)
	UI.button(column,"Свободный город    •    %d/3 маяков" % profile.count(),_open.bind("world"))
	trail_button = UI.button(column,"",_next_color)
	_show_color()
	UI.label(column,"Цвета следа открываются на крышах города",16,Color("#b9c9e6"))
	UI.button(column,"Выход",get_tree().quit)
	race.grab_focus()
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var k := minf(size.x/1000.0,size.y/650.0)
	column.scale = Vector2.ONE*k
	column.position = Vector2(size.x*0.085,(size.y-450*k)/2)
	column.size = Vector2(410,450)
	queue_redraw()

func _show_color() -> void:
	trail_button.text = "След    •    "+["Бирюза","Янтарь","Малина","Сирень"][profile.trail]+"    ↻"
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		trail_button.add_theme_color_override(state,Color(Progress.COLORS[profile.trail]))

func _next_color() -> void:
	if profile.beacons == 0:
		trail_button.text = "Сначала найди маяк на крыше"
		return
	for i in range(1,5):
		var next := (profile.trail+i)%4
		if profile.unlocked(next):
			profile.trail = next
			profile.save()
			_show_color()
			return

func _open(scene: String) -> void:
	if loading:
		return
	loading = true
	column.hide()
	var hint := UI.label(self,"Загружаем город…" if scene=="world" else "Готовим трассу…",28)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://"+scene+".tscn")

# Draw the skyline only on resize. The menu needs no loaded 3D world.
func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 539
	for i in 96:
		draw_rect(Rect2(0,size.y*i/96,size.x,size.y/96+1),Color("#101835").lerp(Color("#c46988"),pow(i/95.0,1.8)))
	for i in 80:
		draw_circle(Vector2(rng.randf()*size.x,rng.randf()*size.y*0.55),rng.randf_range(0.5,1.5),Color(1,1,1,0.65))
	var sun := size*Vector2(0.75,0.38)
	for i in range(6,0,-1):
		draw_circle(sun,size.y*(0.16+0.025*i),Color(1,0.58,0.42,0.045))
	draw_circle(sun,size.y*0.155,Color("#ffbd86"))
	for layer in 3:
		var x := 0.0
		while x<size.x:
			var width := rng.randf_range(0.04,0.105)*size.x
			var y := (rng.randf_range(0.40,0.73)+0.11*layer)*size.y
			var paint := Color(["#53375c","#292949","#11192f"][layer])
			draw_rect(Rect2(x,y,width+1,size.y-y),paint)
			draw_rect(Rect2(x+width*0.18,y-12,width*0.3,13),paint)
			if layer == 2:
				draw_line(Vector2(x,y),Vector2(x+width,y),UI.ICE,2)
			for row in 12:
				for col in 5:
					if rng.randf()<0.3:
						draw_rect(Rect2(x+width*(0.09+0.18*col),y+9+row*16,width*0.073,6),Color(1,0.77,0.54,0.25+0.18*layer))
			x += width
	draw_rect(Rect2(0,0,size.x*0.51,size.y),Color(0.03,0.06,0.14,0.78))
