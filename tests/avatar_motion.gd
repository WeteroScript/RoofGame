extends SceneTree

var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var avatar := preload("res://player_avatar.gd").new()
	root.add_child(avatar)
	var anim := avatar._anim
	if anim == null or avatar._skeleton == null:
		push_error("Import the animated GLB before testing")
		quit(1)
		return
	avatar.update_motion(0.016,1.65,false,true)
	anim.advance(0.2)
	var phase := anim.current_animation_position/anim.current_animation_length
	avatar.update_motion(0.016,3.6,true,true)
	check(avatar._active=="Run","Run transition")
	check(is_equal_approx(phase,anim.current_animation_position/anim.current_animation_length),"Stride phase")
	avatar.update_motion(0.016,0.36,false,true,false,0.0,true)
	check(avatar._active=="Crawl" and is_equal_approx(anim.speed_scale,0.324),"Crawl cadence")
	avatar.update_motion(0.0,0.0,false,false,true)
	check(avatar._active=="Climb" and anim.speed_scale==0.0,"Paused climb")
	avatar.update_motion(0.016,0.0,false,false,false,2.0)
	check(avatar._active=="Jump" and anim.speed_scale==1.0,"Jump after climb")
	avatar.play_action("Land",0.25)
	avatar.update_motion(0.016,0.0,false,true)
	for frame in 8:
		anim.advance(0.125/8)
	var hips := avatar._skeleton.find_bone("Hips")
	check(avatar._skeleton.get_bone_pose_position(hips).y<0.82,"Landing compression")
	print("AVATAR TEST: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
