extends Node3D

const Materials = preload("res://surface_materials.gd")
## Visual-only avatar; the player capsule still controls movement and collision.
const MODEL_PATH := "res://sandbox_npc_animated.glb"
var _visual_root := Node3D.new()
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var grip_mask := 0
var grip_wall := false
var _clips: Dictionary = {}
var _active := ""
var _grip: Node3D
var _held := Node3D.new()
var _held_item := ""
var _action := ""
var _action_time := 0.0
var _fallback: Node3D
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _phase := 0.0
var _amount := 0.0

func _ready() -> void:
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)
	process_priority = 20
	if ResourceLoader.exists(MODEL_PATH, "PackedScene"):
		var scene := load(MODEL_PATH) as PackedScene
		if scene != null:
			var model := scene.instantiate() as Node3D
			if model != null:
				_visual_root.add_child(model)
				# The imported character faces +Z; movement convention is -Z.
				model.rotation.y = PI
				var players := model.find_children("*", "AnimationPlayer", true, false)
				if not players.is_empty():
					_anim = players[0] as AnimationPlayer
					for clip in _anim.get_animation_list():
						var name := String(clip).get_slice("/", String(clip).get_slice_count("/")-1)
						if name in ["Idle", "Walk", "Run"]:
							_clips[name] = clip
							_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
					if _clips.size() == 3:
						_correct_stride()
						_install_actions()
						var rigs := model.find_children("*", "Skeleton3D", true, false)
						if not rigs.is_empty():
							var skeleton := rigs[0] as Skeleton3D
							_skeleton = skeleton
							if skeleton.find_bone("Hand_R") >= 0:
								var attachment := BoneAttachment3D.new()
								attachment.bone_name = "Hand_R"
								skeleton.add_child(attachment)
								_grip = attachment
								_grip.add_child(_held)
								_held.position = Vector3(-0.045,0,0.02)
						update_motion(0.0, 0.0, false, true)
						return
				_visual_root.remove_child(model)
				model.queue_free()
				_anim = null
	# Keep third-person usable until the animated GLB is added to the repository.
	_build_fallback()


func update_motion(delta: float, pace: float, running: bool, grounded: bool, climbing := false, vertical_speed := 0.0, crawling := false) -> void:
	_action_time = maxf(0.0,_action_time-delta)
	var prone := crawling and not climbing
	_visual_root.rotation.x = lerpf(_visual_root.rotation.x,-PI/2 if prone else 0.0,minf(1.0,delta*12.0))
	_visual_root.position = _visual_root.position.lerp(Vector3(0,0.30,0.82) if prone else Vector3.ZERO,minf(1.0,delta*12.0))
	var moving := grounded and pace > 0.12
	var name := "Run" if moving and running and pace > 2.1 else ("Walk" if moving else "Idle")
	if climbing:
		name = "Climb"
	elif not grounded:
		name = "Jump" if vertical_speed > 0.0 else "Fall"
	elif _action_time>0.0 and _action=="Exhausted":
		name = "Exhausted"
	elif prone:
		name = "Crawl" if moving else "CrawlIdle"
	elif _action_time > 0.0:
		name = _action
	elif not _held_item.is_empty() and _clips.has(name+"Hold"):
		name += "Hold"
	_held.visible = not climbing and not prone and grip_mask==0 and not _held_item.is_empty()
	if _anim != null:
		if not _clips.has(name):
			name = "Idle"
		var stride := name.begins_with("Walk") or name.begins_with("Run")
		var speed := 1.0
		if stride or name == "Crawl":
			var step := 0.50 if name == "Crawl" else (1.03 if name.begins_with("Run") else 0.72)
			speed = clampf(pace*_anim.get_animation(_clips[name]).length/(2.0*step),0.08,1.45)
		elif climbing and delta<=0.0:
			speed = 0.0
		if _active != name:
			var sync := stride and (_active.begins_with("Walk") or _active.begins_with("Run"))
			var phase := _anim.current_animation_position/_anim.current_animation_length if sync else 0.0
			_active = name
			_anim.play(_clips[name],0.07 if name in ["Land","Jump"] else 0.14)
			if sync:
				_anim.seek(phase*_anim.current_animation_length,true)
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
	var family := "painted"
	if tint in ["#54646c","#343e47"]:
		family = "fabric"
	elif tint in ["#c39b7b","#b48b69","#4c443f"]:
		family = "plain"
	elif tint in ["#c4d2d3","#8c969b","#939fa5"]:
		family = "metal"
	elif parent == _held or tint == "#252b30":
		family = "rubber"
	var mat := Materials.surface(family,Color(tint),false)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	visual.position = at
	parent.add_child(visual)


func _build_fallback() -> void:
	_fallback = Node3D.new()
	_visual_root.add_child(_fallback)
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
	_grip = _joint(_elbows[1],Vector3(0,-0.30,0))
	_grip.add_child(_held)
	_held.rotation.z = PI/2


func play_action(name: String, duration: float) -> void:
	_action = name
	_action_time = duration


func _rot(x: float, y: float, z: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT,deg_to_rad(x))*Quaternion(Vector3.UP,deg_to_rad(y))*Quaternion(Vector3.BACK,deg_to_rad(z))


# The GLB toes face +Z. Positive local X swings a hanging leg backwards.
# Correct private clip copies before producing the equipped variants.
func _correct_stride() -> void:
	var library := AnimationLibrary.new()
	_anim.add_animation_library("stride",library)
	for name in ["Idle","Walk","Run"]:
		var clip := _anim.get_animation(_clips[name]).duplicate() as Animation
		for i in clip.get_track_count():
			var path := clip.track_get_path(i)
			if clip.track_get_type(i) != Animation.TYPE_ROTATION_3D or path.get_subname_count()==0:
				continue
			var bone := String(path.get_subname(path.get_subname_count()-1))
			if not bone.begins_with("UpperLeg") and not bone.begins_with("LowerLeg") and not bone.begins_with("Foot") and not bone.begins_with("LowerArm"):
				continue
			for k in clip.track_get_key_count(i):
				var q: Quaternion = clip.track_get_key_value(i,k)
				clip.track_set_key_value(i,k,Quaternion(-q.x,-q.y,q.z,q.w))
		library.add_animation(name,clip)
		_clips[name] = "stride/"+name


func _pose(legs: Vector4, arms: Vector4, chest := 0.0) -> Dictionary:
	return {
		"UpperLeg_L":_rot(-legs.x,0,0), "LowerLeg_L":_rot(-legs.y,0,0),
		"UpperLeg_R":_rot(-legs.z,0,0), "LowerLeg_R":_rot(-legs.w,0,0),
		"Foot_L":_rot(legs.x+legs.y,0,0), "Foot_R":_rot(legs.z+legs.w,0,0),
		"UpperArm_L":_rot(arms.x,0,-86), "LowerArm_L":_rot(0,-arms.y,0),
		"UpperArm_R":_rot(arms.z,0,86), "LowerArm_R":_rot(0,arms.w,0),
		"Spine":_rot(chest,0,0), "Chest":_rot(0,0,0), "Head":_rot(-chest,0,0),
	}


func _make_clip(library: AnimationLibrary, name: String, duration: float, poses: Array, looped := false) -> void:
	var idle := _anim.get_animation(_clips["Idle"])
	var clip := Animation.new()
	clip.length = duration
	clip.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
	for i in idle.get_track_count():
		var path := idle.track_get_path(i)
		var bone := String(path.get_subname(path.get_subname_count()-1)) if path.get_subname_count()>0 else ""
		if idle.track_get_type(i) == Animation.TYPE_ROTATION_3D and poses[0].has(bone):
			var track := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track,path)
			for k in poses.size():
				clip.rotation_track_insert_key(track,duration*k/float(poses.size()-1),poses[k][bone])
		elif idle.track_get_type(i) == Animation.TYPE_POSITION_3D:
			var track := clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(track,path)
			var rest: Vector3 = idle.track_get_key_value(i,0)
			for k in poses.size():
				var offset := 0.0
				if bone == "Hips" and name == "Land" and k == 1:
					offset = -0.095
				clip.position_track_insert_key(track,duration*k/float(poses.size()-1),rest+Vector3.UP*offset)
	library.add_animation(name,clip)
	_clips[name] = "actions/"+name


func _install_actions() -> void:
	var library := AnimationLibrary.new()
	_anim.add_animation_library("actions",library)
	var rest := _pose(Vector4(1,-2,1,-2),Vector4(0,9,0,9))
	var reach := _pose(Vector4(4,-8,4,-8),Vector4(-12,20,-72,35),-5)
	var up := _pose(Vector4(12,-28,32,-55),Vector4(-43,30,-35,35),-5)
	var fall := _pose(Vector4(6,-15,14,-27),Vector4(-15,20,-28,25),0)
	var crouch := _pose(Vector4(30,-58,30,-58),Vector4(-24,30,-24,30),-8)
	var climb_a := _pose(Vector4(55,-72,8,-20),Vector4(-155,30,-75,65),-8)
	var passing := _pose(Vector4(30,-45,30,-45),Vector4(-112,46,-112,46),-6)
	var climb_b := _pose(Vector4(8,-20,55,-72),Vector4(-75,65,-155,30),-8)
	_make_clip(library,"Reach",0.48,[rest,reach,reach,rest])
	_make_clip(library,"Equip",0.42,[rest,reach,rest])
	_make_clip(library,"Jump",0.30,[crouch,up,up])
	_make_clip(library,"Fall",0.28,[up,fall,fall])
	_make_clip(library,"Land",0.25,[fall,crouch,rest])
	_make_clip(library,"Climb",0.72,[climb_a,passing,climb_b,passing,climb_a],true)
	var ride := _pose(Vector4(22,-38,22,-38),Vector4(-27,38,-27,38),-5)
	_make_clip(library,"Ride",1.0,[ride,ride],true)
	var tired := _pose(Vector4(8,-18,8,-18),Vector4(-8,12,-8,12),12)
	_make_clip(library,"Exhausted",0.30,[ride,tired,tired])
	var crawl_idle := _pose(Vector4(4,-12,4,-12),Vector4(-110,45,-110,45),0)
	var crawl_a := _pose(Vector4(12,-36,3,-8),Vector4(-125,35,-80,60),0)
	var crawl_b := _pose(Vector4(3,-8,12,-36),Vector4(-80,60,-125,35),0)
	_make_clip(library,"CrawlIdle",1.0,[crawl_idle,crawl_idle],true)
	_make_clip(library,"Crawl",0.9,[crawl_a,crawl_b,crawl_a],true)
	# Keep the equipped hand in a comfortable carrying pose during locomotion.
	for name in ["Idle","Walk","Run"]:
		var clip := _anim.get_animation(_clips[name]).duplicate() as Animation
		for i in clip.get_track_count():
			var path := clip.track_get_path(i)
			if clip.track_get_type(i) != Animation.TYPE_ROTATION_3D or path.get_subname_count()==0:
				continue
			var bone := String(path.get_subname(path.get_subname_count()-1))
			if bone not in ["UpperArm_R","LowerArm_R"]:
				continue
			for k in range(clip.track_get_key_count(i)-1,-1,-1):
				clip.track_remove_key(i,k)
			var pose := _rot(-24,0,86) if bone == "UpperArm_R" else _rot(0,48,0)
			clip.rotation_track_insert_key(i,0.0,pose)
			clip.rotation_track_insert_key(i,clip.length,pose)
		library.add_animation(name+"Hold",clip)
		_clips[name+"Hold"] = "actions/"+name+"Hold"


func equip_item(item: String) -> void:
	_held_item = item
	for child in _held.get_children():
		_held.remove_child(child)
		child.queue_free()
	if item.is_empty():
		return
	if item == "rope":
		var coil := TorusMesh.new()
		coil.inner_radius = 0.035
		coil.outer_radius = 0.075
		var visual := MeshInstance3D.new()
		visual.mesh = coil
		visual.material_override = Materials.surface("fabric",Color("#beae8e"),false)
		_held.add_child(visual)
		return
	# All dimensions are local to the hand, not the camera.
	var handles := {"screwdriver":"#d28a3e","hex_key":"#8c969b","bit_driver":"#d6a64c","pliers":"#b44b39","ratchet":"#939fa5","lockpick":"#536875","hook":"#657783","rake":"#64747c","diamond":"#526572","probe":"#517f88"}
	var metal := "#c4d2d3"
	var color: String = handles.get(item,"#536875")
	match item:
		"pliers":
			for side in [-1,1]:
				_box(_held,Vector3(side*0.026,0,-0.035),Vector3(0.035,0.035,0.12),color)
				_box(_held,Vector3(side*0.018,0,0.063),Vector3(0.025,0.034,0.09),metal)
		"hex_key":
			_box(_held,Vector3(0,0,0.045),Vector3(0.026,0.026,0.20),metal)
			_box(_held,Vector3(0.045,0,0.14),Vector3(0.095,0.026,0.026),metal)
		"ratchet":
			_box(_held,Vector3(0,0,0.02),Vector3(0.038,0.035,0.22),color)
			_box(_held,Vector3(0,0,0.13),Vector3(0.08,0.04,0.075),metal)
		_:
			_box(_held,Vector3(0,0,-0.025),Vector3(0.044,0.04,0.12),color)
			_box(_held,Vector3(0,0,0.09),Vector3(0.016,0.016,0.16),metal)
			match item:
				"hook":
					_box(_held,Vector3(0.025,0,0.17),Vector3(0.055,0.016,0.016),metal)
				"rake":
					for i in 3:
						_box(_held,Vector3(0.018,0,0.12+i*0.024),Vector3(0.035,0.016,0.012),metal)
				"diamond":
					_box(_held,Vector3(0,0,0.17),Vector3(0.045,0.018,0.04),metal)
				"bit_driver":
					_box(_held,Vector3(0,0,0.16),Vector3(0.028,0.028,0.05),metal)
				"probe":
					_box(_held,Vector3(0,0,0.19),Vector3(0.012,0.012,0.07),metal)


func _process(_delta: float) -> void:
	if not grip_mask or not is_instance_valid(_skeleton):
		return
	for i in 2:
		if grip_mask & (1<<i):
			var x := -0.26 if i==0 else 0.26
			var at := Vector3(x,1.64,-0.36) if grip_wall else Vector3(x,0.10,-0.93)
			_solve_arm("_L" if i==0 else "_R",to_global(at))

func _solve_arm(suffix: String, point: Vector3) -> void:
	var upper := _skeleton.find_bone("UpperArm"+suffix)
	var lower := _skeleton.find_bone("LowerArm"+suffix)
	var hand := _skeleton.find_bone("Hand"+suffix)
	if upper<0 or lower<0 or hand<0:
		return
	var a := _skeleton.get_bone_global_pose(upper)
	var b := _skeleton.get_bone_global_pose(lower)
	var c := _skeleton.get_bone_global_pose(hand)
	var target := _skeleton.to_local(point)
	var l1 := a.origin.distance_to(b.origin)
	var l2 := b.origin.distance_to(c.origin)
	if minf(l1,l2)<0.001:
		return
	var aim := target-a.origin
	if aim.length()<0.001:
		return
	var direction := aim.normalized()
	var distance := clampf(aim.length(),absf(l1-l2)+0.001,l1+l2-0.001)
	var along := (l1*l1-l2*l2+distance*distance)/(2.0*distance)
	var bend := b.origin-a.origin
	bend -= direction*bend.dot(direction)
	if bend.length_squared()<0.0001:
		bend = direction.cross(Vector3.UP)
		if bend.length_squared()<0.0001:
			bend = Vector3.RIGHT
	var elbow := a.origin+direction*along+bend.normalized()*sqrt(maxf(0.0,l1*l1-along*along))
	var wrist := a.origin+direction*distance
	var upper_rotation := Quaternion((b.origin-a.origin).normalized(),(elbow-a.origin).normalized())
	var lower_rotation := Quaternion((c.origin-b.origin).normalized(),(wrist-elbow).normalized())
	_skeleton.set_bone_global_pose(upper,Transform3D(Basis(upper_rotation)*a.basis,a.origin))
	_skeleton.set_bone_global_pose(lower,Transform3D(Basis(lower_rotation)*b.basis,elbow))
	_skeleton.set_bone_global_pose(hand,Transform3D(Basis(lower_rotation)*c.basis,wrist))
