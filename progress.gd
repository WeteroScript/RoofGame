extends RefCounted

const PATH := "user://roof_progress.cfg"
const COLORS := ["#56f6df","#ffbd58","#ff719b","#b598ff"]
var beacons := 0
var best := 0
var farthest := 0
var trail := 0

var path := PATH

func _init(save_path := PATH) -> void:
	path = save_path
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		beacons = int(cfg.get_value("city","lights",0)) & 7
		best = maxi(0,int(cfg.get_value("run","record",0)))
		farthest = maxi(0,int(cfg.get_value("run","metres",0)))
		trail = clampi(int(cfg.get_value("run","trail",0)),0,3)
		if not unlocked(trail):
			trail = 0

func unlocked(index: int) -> bool:
	return index == 0 or (beacons & (1 << (index-1))) != 0

func count() -> int:
	return (beacons&1)+((beacons>>1)&1)+((beacons>>2)&1)

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("city","lights",beacons)
	cfg.set_value("run","record",best)
	cfg.set_value("run","metres",farthest)
	cfg.set_value("run","trail",trail)
	if cfg.save(path) != OK:
		push_warning("Не удалось сохранить рекорд и маяки")
