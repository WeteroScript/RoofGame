extends RefCounted

# Each building profile requires a distinct pair of inventory items.
# The challenges are abstract game puzzles, not real lock mechanisms.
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
	if item == "rope":
		return "Верёвка"
	return COVER[item][0] if COVER.has(item) else LOCK[item][0]

const PROFILES := {
	"panel9": ["Навесной замок", "screwdriver", "lockpick"],
	"panel12": ["Кассетный замок", "hex_key", "hook"],
	"panel16": ["Дисковый замок", "bit_driver", "rake"],
	"residential": ["Защитный модуль ЖК", "pliers", "diamond"],
	"office": ["Электронный модуль башни", "ratchet", "probe"],
}

const GAMES := {
	"screwdriver": "pressure", "lockpick": "pressure",
	"hex_key": "points", "hook": "points",
	"bit_driver": "discs", "rake": "discs",
	"pliers": "load", "diamond": "load",
	"ratchet": "scan", "probe": "scan",
}

static func item_ids() -> Array:
	return COVER.keys() + LOCK.keys() + ["rope"]

static func required(profile: String, stage: int) -> String:
	return PROFILES[profile][stage+1]

static func profile_name(profile: String) -> String:
	return PROFILES[profile][0]

static func game_for(item: String) -> String:
	return GAMES[item]
