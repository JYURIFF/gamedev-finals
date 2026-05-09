extends Node
class_name EnemyData

# Enemy definitions
# intent types: "attack", "defend", "buff", "debuff"
static func get_enemy(type: String, floor: int) -> Dictionary:
	match type:
		"combat":    return _combat_enemy(floor)
		"elite":     return _elite_enemy(floor)
		"miniboss":  return _miniboss_enemy(floor)
		"boss":      return _boss_enemy(floor)
		_:           return _combat_enemy(floor)

static func _scale(base: int, floor: int) -> int:
	return int(base * (1.0 + floor * 0.12))

static func _combat_enemy(floor: int) -> Dictionary:
	var pool = [
		{
			"name": "Goblin",
			"max_hp": _scale(28, floor),
			"element": "none",
			"icon": "👺",
			"pattern": ["attack","attack","defend"],
			"attack_dmg": _scale(8, floor),
			"block_amt": _scale(6, floor),
			"reward_gold": [8,14],
			"description": "A sneaky little menace."
		},
		{
			"name": "Skeleton",
			"max_hp": _scale(22, floor),
			"element": "none",
			"icon": "💀",
			"pattern": ["attack","attack","attack"],
			"attack_dmg": _scale(10, floor),
			"block_amt": 0,
			"reward_gold": [6,12],
			"description": "Rattles ominously."
		},
		{
			"name": "Fire Wisp",
			"max_hp": _scale(18, floor),
			"element": "fire",
			"icon": "🔥",
			"pattern": ["attack","buff","attack"],
			"attack_dmg": _scale(12, floor),
			"block_amt": 0,
			"reward_gold": [10,16],
			"description": "Burns with elemental fury."
		},
		{
			"name": "Ice Golem",
			"max_hp": _scale(40, floor),
			"element": "ice",
			"icon": "🧊",
			"pattern": ["defend","attack","defend","attack"],
			"attack_dmg": _scale(7, floor),
			"block_amt": _scale(12, floor),
			"reward_gold": [10,18],
			"description": "Slow but hits hard and blocks often."
		},
		{
			"name": "Storm Crow",
			"max_hp": _scale(24, floor),
			"element": "lightning",
			"icon": "⚡",
			"pattern": ["attack","attack","debuff"],
			"attack_dmg": _scale(11, floor),
			"block_amt": 0,
			"reward_gold": [9,15],
			"description": "Debuffs your next hand."
		},
	]
	var enemy = pool[floor % pool.size()].duplicate(true)
	enemy["hp"] = enemy["max_hp"]
	enemy["shield"] = 0
	enemy["pattern_index"] = 0
	return enemy

static func _elite_enemy(floor: int) -> Dictionary:
	var pool = [
		{
			"name": "Dark Knight",
			"max_hp": _scale(65, floor),
			"element": "none",
			"icon": "🗡️",
			"pattern": ["attack","defend","attack","buff"],
			"attack_dmg": _scale(16, floor),
			"block_amt": _scale(14, floor),
			"reward_gold": [20,30],
			"description": "A formidable warrior in dark armor."
		},
		{
			"name": "Pyromancer",
			"max_hp": _scale(50, floor),
			"element": "fire",
			"icon": "🔥",
			"pattern": ["buff","attack","attack"],
			"attack_dmg": _scale(20, floor),
			"block_amt": 0,
			"reward_gold": [22,32],
			"description": "Buffs itself then unleashes fire."
		},
		{
			"name": "Frost Witch",
			"max_hp": _scale(55, floor),
			"element": "ice",
			"icon": "❄️",
			"pattern": ["debuff","attack","defend","attack"],
			"attack_dmg": _scale(15, floor),
			"block_amt": _scale(10, floor),
			"reward_gold": [20,30],
			"description": "Freezes your cards before striking."
		},
	]
	var enemy = pool[floor % pool.size()].duplicate(true)
	enemy["hp"] = enemy["max_hp"]
	enemy["shield"] = 0
	enemy["pattern_index"] = 0
	return enemy

static func _miniboss_enemy(floor: int) -> Dictionary:
	var pool = [
		{
			"name": "The Colossus",
			"max_hp": _scale(120, floor),
			"element": "none",
			"icon": "🗿",
			"pattern": ["defend","attack","attack","buff","attack"],
			"attack_dmg": _scale(22, floor),
			"block_amt": _scale(20, floor),
			"reward_gold": [35,50],
			"description": "An ancient stone giant. Tough as nails."
		},
		{
			"name": "Inferno Drake",
			"max_hp": _scale(100, floor),
			"element": "fire",
			"icon": "🐉",
			"pattern": ["attack","attack","buff","attack","debuff"],
			"attack_dmg": _scale(25, floor),
			"block_amt": 0,
			"reward_gold": [38,52],
			"description": "A young dragon with scorching breath."
		},
		{
			"name": "Blizzard Lich",
			"max_hp": _scale(90, floor),
			"element": "ice",
			"icon": "☠️",
			"pattern": ["debuff","debuff","attack","defend"],
			"attack_dmg": _scale(20, floor),
			"block_amt": _scale(15, floor),
			"reward_gold": [36,50],
			"description": "Layers debuffs before the killing blow."
		},
	]
	var idx = floor / 5
	var enemy = pool[idx % pool.size()].duplicate(true)
	enemy["hp"] = enemy["max_hp"]
	enemy["shield"] = 0
	enemy["pattern_index"] = 0
	return enemy

static func _boss_enemy(_floor: int) -> Dictionary:
	var enemy = {
		"name": "The Void King",
		"max_hp": 600,
		"element": "none",
		"icon": "👑",
		"pattern": ["buff","attack","attack","defend","debuff","attack"],
		"attack_dmg": 45,
		"block_amt": 30,
		"reward_gold": [100,100],
		"description": "Master of all elements. The final trial.",
		"hp": 600,
		"shield": 0,
		"pattern_index": 0
	}
	return enemy
