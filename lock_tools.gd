extends RefCounted

# Tuning values are timing-bar speed or seconds to memorize the game sequence.
const COVER := {
	"screwdriver": ["Отвёртка", 85.0],
	"hex_key": ["Шестигранник", 78.0],
	"bit_driver": ["Битодержатель", 71.0],
	"pliers": ["Пассатижи", 64.0],
	"ratchet": ["Трещотка", 57.0],
}
const LOCK := {
	"lockpick": ["Отмычка", 2.2],
	"hook": ["Крючок", 2.5],
	"rake": ["Гребёнка", 2.8],
	"diamond": ["Ромб", 3.1],
	"probe": ["Щуп", 3.4],
}

static func stage_for(item: String) -> int:
	if COVER.has(item):
		return 0
	if LOCK.has(item):
		return 1
	return -1

static func label_for(item: String) -> String:
	return COVER[item][0] if COVER.has(item) else LOCK[item][0]
