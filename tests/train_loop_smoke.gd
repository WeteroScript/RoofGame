extends SceneTree
# Deterministic train state-machine integration with a simulated support contact.
const Train = preload("res://sapsan.gd")
const Clock = preload("res://game_clock.gd")
const STEP := 1.0/60.0

class Rider extends Node3D:
	var ride_train: Node3D

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("TRAIN LOOP TEST: "+message)
		failed = true

func _run() -> void:
	var clock := Clock.new()
	root.add_child(clock)
	clock.set_process(false)
	var train := Train.new()
	train.clock = clock
	root.add_child(train)
	train.set_physics_process(false)
	var rider := Rider.new()
	rider.add_to_group("player")
	root.add_child(rider)

	clock.minutes = train.departure
	var previous_departure: float = train.departure
	train._physics_process(STEP)
	check(train.stopped and train.departure>previous_departure, "Empty train waits before initial departure")
	rider.ride_train = train
	clock.minutes = train.departure
	train._physics_process(STEP)
	check(not train.stopped and train.speed>0.0, "Rider starts scheduled departure")
	var max_speed := 0.0
	var turns := 0
	var departed_at: float = train.departure
	var last_direction: float = train.direction
	for i in 14500:
		train._physics_process(STEP)
		max_speed = maxf(max_speed,train.speed)
		if train.direction!=last_direction:
			turns += 1
			last_direction = train.direction
			check(not train.stopped and train.departure==departed_at, "Turnaround does not schedule another departure")
			train._physics_process(STEP)
			check(train.speed>0.0, "Train starts the return leg immediately")
		if turns>=4:
			break
	check(turns==4, "Train loops repeatedly while the rider stays aboard")
	check(is_equal_approx(max_speed*3.6,270.0), "Train reaches 270 km/h")
	for i in 2000:
		train._physics_process(STEP)
		if train.speed>=Train.TOP_SPEED*0.9:
			break
	# A brief contact gap represents an ordinary jump, not a fall.
	rider.ride_train = null
	var before_jump: float = train.speed
	for i in 42:
		train._physics_process(STEP)
	check(not train.stopped and train.speed>=before_jump, "Short jump does not trigger a fall stop")
	rider.ride_train = train
	train._physics_process(STEP)
	check(is_zero_approx(train._contact_lost_for), "Landing clears contact-loss timer")
	# A longer gap applies the stronger brake without moving the train abruptly.
	rider.ride_train = null
	for i in 65:
		train._physics_process(STEP)
	check(train._run_phase==Train.RunPhase.FALL_BRAKING, "Sustained rider loss engages braking")
	var during_brake: float = train.speed
	var brake_x: float = train.position.x
	train._physics_process(STEP)
	check(train.speed<during_brake and absf(train.position.x-brake_x)<=Train.TOP_SPEED*STEP, "Brake decelerates at the current position")
	rider.ride_train = train
	train._physics_process(STEP)
	check(train._run_phase==Train.RunPhase.RIDING, "Regained support cancels automatic braking")
	rider.ride_train = null
	var saw_hold := false
	var saw_return := false
	for i in 5400:
		var old_x: float = train.position.x
		train._physics_process(STEP)
		saw_hold = saw_hold or train._run_phase==Train.RunPhase.RESET_HOLD
		saw_return = saw_return or train._run_phase==Train.RunPhase.EMPTY_RETURN
		check(absf(train.position.x-old_x)<=Train.TOP_SPEED*STEP+0.05, "Recovery never teleports the train")
		if saw_return and train.stopped and train._run_phase==Train.RunPhase.WAITING:
			break
	check(saw_hold and saw_return, "Train stops after a fall, then returns empty")
	check(train.stopped and is_equal_approx(train.position.x,Train.STATION_X) and train.departure>clock.minutes, "Train reopens the initial boarding platform")

	train.queue_free()
	clock.queue_free()
	rider.queue_free()
	await process_frame
	print("TRAIN LOOP TEST: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
