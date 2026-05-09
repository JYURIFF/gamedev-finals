extends Node
class_name RelicData

static func all_relics() -> Array:
	return [
		{
			"id": "lucky_die",
			"name": "Lucky Die",
			"icon": "🎲",
			"desc": "Dice always roll high values (4-6).",
		},
		{
			"id": "card_shark",
			"name": "Card Shark",
			"icon": "🃏",
			"desc": "+5 damage per card in your played hand.",
		},
		{
			"id": "iron_heart",
			"name": "Iron Heart",
			"icon": "🛡️",
			"desc": "Start each combat with 12 shield.",
		},
		{
			"id": "gold_rush",
			"name": "Gold Rush",
			"icon": "💰",
			"desc": "All gold rewards are doubled.",
		},
		{
			"id": "ace_sleeve",
			"name": "Ace Up Sleeve",
			"icon": "♠",
			"desc": "Your hand always includes one Ace of Spades.",
		},
		{
			"id": "extra_discard",
			"name": "Pack Rat",
			"icon": "🗑️",
			"desc": "+1 discard per combat.",
		},
		{
			"id": "extra_roll",
			"name": "Loaded Dice",
			"icon": "🎯",
			"desc": "+1 dice roll per combat.",
		},
		{
			"id": "vampiric",
			"name": "Vampiric Fang",
			"icon": "🩸",
			"desc": "Heal 3 HP for every card played.",
		},
		{
			"id": "elemental_ring",
			"name": "Elemental Ring",
			"icon": "💍",
			"desc": "Your element deals +25% bonus damage.",
		},
		{
			"id": "phoenix_feather",
			"name": "Phoenix Feather",
			"icon": "🪶",
			"desc": "Once per run, survive a killing blow at 1 HP.",
		},
		{
			"id": "berserker_axe",
			"name": "Berserker Axe",
			"icon": "🪓",
			"desc": "Deal +15% damage when below 50% HP.",
		},
		{
			"id": "medic_kit",
			"name": "Medic Kit",
			"icon": "💊",
			"desc": "Heal 5 HP after each combat victory.",
		},
	]

static func random_relics(count: int, exclude: Array) -> Array:
	var pool = all_relics().filter(func(r): return not exclude.has(r["id"]))
	pool.shuffle()
	return pool.slice(0, min(count, pool.size()))
