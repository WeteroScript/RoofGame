extends Node3D
## Visual-only avatar; the player capsule still controls movement and collision.
const MODEL_PATH := "res://sandbox_npc_animated.glb"
var _anim: AnimationPlayer
var _clips: Dictionary = {}
var _active := ""
var _fallback := Node3D.new()
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _phase := 0.0
var _amount := 0.0

func _ready() -> void:
	if ResourceLoader.exists(MODEL_PATH, "PackedScene"):
		var scene := load(MODEL_PATH) as PackedScene
		if scene != null:
			var model := scene.instantiate() as Node3D
			if model != null:
				add_child(model)
				var players := model.find_children("*", "AnimationPlayer", true, false)
				if not players.is_empty():
					_anim = players[0] as AnimationPlayer
					for clip in _anim.get_animation_list():
						var name := String(clip).get_slice("/", String(clip).get_slice_count("/")-1)
						if name in ["Idle", "Walk", "Run"]:
							_clips[name] = clip
							_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
					if _clips.size() == 3:
						update_motion(0.0, 0.0, false, true)
						return
				remove_child(model)
				model.queue_free()
				_anim = null
	# Keep third-person usable until the animated GLB is added to the repository.
	_build_fallback()


func update_motion(delta: float, pace: float, running: bool, grounded: bool) -> void:
	var moving := grounded and pace > 0.12
	var name := "Run" if moving and running and pace > 2.1 else ("Walk" if moving else "Idle")
	if _anim != null:
		var speed := clampf(pace / (3.6 if name == "Run" else 1.65), 0.65, 1.35) if moving else 1.0
		if _active != name:
			_active = name
			_anim.play(_clips[name], 0.15)
		_anim.speed_scale = speed
		return
	if _legs.size() != 2:
		return
	_amount = move_toward(_amount, 1.0 if moving else 0.0, delta*7.0)
	var cycle := 0.57 if name == "Run" else 0.86
	if moving:
		_phase = fmod(_phase+delta*TAU/cycle*clampf(pace/(3.6 if name == "Run" else 1.65),0.65,1.35), TAU)
	var run := name == "Run"
	for i in 2:
		var angle := _phase + i*PI
		var wave := sin(angle)
		_legs[i].rotation.x = wave*_amount*(0.68 if run else 0.44)
		_knees[i].rotation.x = -maxf(0.0,cos(angle))*_amount*(1.15 if run else 0.66)
		_arms[i].rotation.x = -wave*_amount*(0.56 if run else 0.33)
		_elbows[i].rotation.x = 0.10+_amount*(0.95 if run else 0.24)
	_fallback.position.y = -0.02*_amount+absf(cos(_phase))*0.035*_amount


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
	return pivot


func _box(parent: Node3D, at: Vector3, size: Vector3, tint: String) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = 0.9
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	visual.position = at
	parent.add_child(visual)


func _build_fallback() -> void:
	add_child(_fallback)
	_box(_fallback,Vector3(0,1.18,0),Vector3(0.42,0.50,0.24),"#54646c")
	_box(_fallback,Vector3(0,0.89,0),Vector3(0.34,0.19,0.23),"#343e47")
	_box(_fallback,Vector3(0,1.48,0),Vector3(0.12,0.15,0.13),"#b48b69")
	_box(_fallback,Vector3(0,1.64,-0.01),Vector3(0.24,0.28,0.24),"#c39b7b")
	_box(_fallback,Vector3(0,1.77,0.015),Vector3(0.25,0.07,0.24),"#4c443f")
	for side in [-1,1]:
		var arm := _joint(_fallback,Vector3(side*0.25,1.38,0))
		_arms.append(arm)
		_box(arm,Vector3(0,-0.15,0),Vector3(0.13,0.31,0.14),"#54646c")
		var elbow := _joint(arm,Vector3(0,-0.30,0))
		_elbows.append(elbow)
		_box(elbow,Vector3(0,-0.12,0),Vector3(0.12,0.25,0.13),"#54646c")
		_box(elbow,Vector3(0,-0.30,0),Vector3(0.11,0.14,0.11),"#c39b7b")
		var leg := _joint(_fallback,Vector3(side*0.105,0.87,0))
		_legs.append(leg)
		_box(leg,Vector3(0,-0.185,0),Vector3(0.17,0.38,0.18),"#343e47")
		var knee := _joint(leg,Vector3(0,-0.38,0))
		_knees.append(knee)
		_box(knee,Vector3(0,-0.18,0),Vector3(0.15,0.36,0.15),"#343e47")
		_box(knee,Vector3(0,-0.425,-0.045),Vector3(0.16,0.13,0.26),"#252b30")
