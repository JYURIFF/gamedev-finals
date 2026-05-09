extends Node
class_name ShopData

static func get_shop_items(gold: int) -> Array:
	var all = [
		{"id": "hp_potion",    "name": "Health Potion",   "icon": "❤️",  "cost": 25, "desc": "Restore 25 HP."},
		{"id": "max_hp_up",   "name": "Vital Tonic",     "icon": "💖",  "cost": 40, "desc": "+20 Max HP and heal 20."},
		{"id": "extra_discard","name": "Extra Discard",   "icon": "🗑️", "cost": 30, "desc": "+1 discard for this run."},
		{"id": "extra_roll",   "name": "Extra Roll",      "icon": "🎲",  "cost": 35, "desc": "+1 dice roll for this run."},
		{"id": "relic_choice", "name": "Relic Scroll",    "icon": "📜",  "cost": 60, "desc": "Choose 1 of 2 relics."},
		{"id": "remove_limit", "name": "Wild Card",       "icon": "🃏",  "cost": 50, "desc": "+1 discard AND +1 roll this run."},
		{"id": "full_heal",    "name": "Elixir of Life",  "icon": "✨",  "cost": 80, "desc": "Fully restore HP."},
		{"id": "shield_charm", "name": "Shield Charm",    "icon": "🛡️", "cost": 20, "desc": "Gain 15 shield for next combat."},
	]
	# Filter to affordable + shuffle
	var affordable = all.filter(func(i): return i["cost"] <= gold + 30)
	affordable.shuffle()
	return affordable.slice(0, 4)
