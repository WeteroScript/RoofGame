extends Control

const GRID := Vector2i(23,12)
const CELL := 25
var body: Array[Vector2i] = []
var direction := Vector2i.RIGHT
var queued := Vector2i.RIGHT
var food := Vector2i(13,6)
var timer := 0.0
var origin := Vector2.ZERO
var stopped := false

func start() -> void:
	body = [Vector2i(7,6),Vector2i(6,6),Vector2i(5,6)]
	direction = Vector2i.RIGHT
	queued = direction
	food = Vector2i(13,6)
	timer = 0.0
	stopped = false
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var turn := Vector2i.ZERO
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT,KEY_A: turn = Vector2i.LEFT
			KEY_RIGHT,KEY_D: turn = Vector2i.RIGHT
			KEY_UP,KEY_W: turn = Vector2i.UP
			KEY_DOWN,KEY_S: turn = Vector2i.DOWN
			KEY_SPACE: start()
	elif event is InputEventScreenTouch and event.pressed:
		origin = event.position
		if stopped: start()
	elif event is InputEventScreenDrag:
		var v: Vector2 = event.position-origin
		if v.length()>24:
			turn = Vector2i(signf(v.x),0) if absf(v.x)>absf(v.y) else Vector2i(0,signf(v.y))
			origin = event.position
	if turn!=Vector2i.ZERO and turn!=-direction:
		queued = turn
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible or stopped or body.is_empty():
		return
	timer += delta
	if timer<0.145:
		return
	timer = 0
	direction = queued
	var head := (body[0]+direction+GRID)%GRID
	if head!=food:
		body.pop_back()
	if head in body:
		stopped = true
	else:
		body.push_front(head)
		if head==food:
			stopped = body.size()==GRID.x*GRID.y
			while not stopped and food in body:
				food = Vector2i(randi()%GRID.x,randi()%GRID.y)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,575,300),Color("#1c2b43"))
	for i in body.size():
		draw_rect(Rect2(Vector2(body[i]*CELL)+Vector2.ONE,Vector2(23,23)),Color("#cffff4") if i==0 else Color("#56f6df"))
	draw_circle(Vector2(food*CELL)+Vector2(12,12),9,Color("#ffbd58"))
	var text := "Коснись или нажми пробел, чтобы начать заново" if stopped else "Свайпы или стрелки   •   Очки  %d" % (body.size()-3)
	draw_string(ThemeDB.fallback_font,Vector2(0,332),text,HORIZONTAL_ALIGNMENT_CENTER,575,18)
