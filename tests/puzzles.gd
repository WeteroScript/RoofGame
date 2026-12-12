extends SceneTree
var passed := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var scene := Node.new()
	root.add_child(scene)
	current_scene = scene
	for item in ["lockpick","hook","rake","diamond","probe"]:
		var puzzle := preload("res://lock_game.gd").new()
		puzzle.tool = item
		puzzle.stage = 1
		scene.add_child(puzzle)
		puzzle.finished.connect(func(ok: bool):
			if ok: passed += 1)
		match puzzle.mode:
			"memory":
				puzzle._process(3.21)
				for index in puzzle.sequence:
					puzzle._tap(puzzle._tile_rect(index).get_center())
			"pairs":
				for n in range(1,5):
					for i in 8:
						if puzzle.tiles[i]==n:
							puzzle._tap(puzzle._tile_rect(i).get_center())
			"order":
				for n in range(1,10):
					puzzle._tap(puzzle._tile_rect(puzzle.tiles.find(n)).get_center())
			"pulse":
				for frame in 600:
					puzzle._process(1.0/60)
					if puzzle._completed:
						break
					var aim: float = [0.35,0.68,0.25,0.58][puzzle._index]
					if absf(1-absf(puzzle.beat-1)-aim)<0.05:
						puzzle._tap(Vector2(480,270))
			"grid":
				var start := puzzle.tiles.duplicate()
				for mask in 512:
					puzzle.tiles = start.duplicate()
					for i in 9:
						if mask & (1<<i):
							puzzle._flip(i)
					if puzzle.tiles.count(1)==9:
						puzzle.tiles = start.duplicate()
						for i in 9:
							if mask & (1<<i):
								puzzle._tap(puzzle._tile_rect(i).get_center())
						break
		puzzle._process(0.016)
		puzzle._process(0.60)
		puzzle.free()
	await create_timer(0.65).timeout
	print("PUZZLES: ",passed,"/5")
	quit(0 if passed==5 else 1)
