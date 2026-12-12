extends SceneTree

var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = preload("res://night_run.tscn").instantiate()
	var path := "user://test_run_%d.cfg" % Time.get_ticks_usec()
	game.profile = game.Progress.new(path)
	game.profile.farthest = 120
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	check(game.card.size.x>350 and game.card.size.y>160,"Start card collapsed")
	check(game.card.get_global_rect().has_point(root.get_visible_rect().get_center()),"Start card off centre")
	game._start()
	game._pause()
	game._physics_process(0.1)
	check(game.distance==0,"Pause should freeze distance")
	game._start()
	game._swipe(Vector2(-90,0),false)
	check(game.lane==-1,"Swipe left")
	game._swipe(Vector2(90,0),false)
	# Exercise the real lane changes and jump timings for over 30 roofs.
	for frame in 5600:
		var n := floori(game.distance/32.0)
		var roof = game.roofs[n%6]
		if roof.position.z<6:
			game._move(signi(roof.clear_lane-game.lane))
		if roof.gap>0 and 32-roof.gap-roof.position.z<game.pace*0.26 and game.runner.position.y==0 and roof.position.z<32-roof.gap:
			game._jump()
		game._physics_process(1.0/60)
		if frame%40==0:
			await process_frame
		if game.state==game.State.OVER:
			break
	check(game.distance>1000 and game.score>game.distance,"Course not traversable")
	check(game.roofs.size()==6 and game.roofs[0].number>6,"Track not recycled")
	check(game.charged,"No shield collected")
	check(not game.flag.visible,"Old record still visible")
	game._fail("test")
	check(not game.charged and game.state==game.State.RUNNING,"Shield not consumed")
	game._fail("test")
	check(game.state==game.State.OVER,"Missing game over")
	var saved = game.Progress.new(path)
	check(saved.best==game.score and saved.farthest==floori(game.distance),"Record not saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game._start()
	check(game.flag.visible,"Missing record gate")
	check(game.distance==0 and game.score==0 and game.chain==0,"Retry didn't reset")
	await create_timer(0.6).timeout
	print("NIGHT RUN: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
