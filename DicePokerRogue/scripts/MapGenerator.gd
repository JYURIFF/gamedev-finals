extends Node
class_name MapGenerator

# Node types
const TYPE_COMBAT    = "combat"
const TYPE_ELITE     = "elite"
const TYPE_MINIBOSS  = "miniboss"
const TYPE_BOSS      = "boss"
const TYPE_SHOP      = "shop"
const TYPE_CHEST     = "chest"
const TYPE_REST      = "rest"
const TYPE_EVENT     = "event"

# Map layout: 20 floors, 3 columns wide
# Floor 0 = start, Floor 19 = final boss
const TOTAL_FLOORS = 20
const COLS = 3

static func generate() -> Array:
	var nodes = []
	var rng = RandomNumberGenerator.new()
	rng.randomize()

	# Build grid: floors x cols
	# Each cell can have a node or be empty
	var grid = []
	for f in range(TOTAL_FLOORS):
		var row = []
		for c in range(COLS):
			row.append(null)
		grid.append(row)

	# Force start and end
	# Floor 0: single start combat in center
	grid[0][1] = _make_node(TYPE_COMBAT, 0, 1, nodes)

	# Floor 19: boss
	grid[19][1] = _make_node(TYPE_BOSS, 19, 1, nodes)

	# Fill middle floors
	for f in range(1, 19):
		# Determine how many nodes this floor has (1-3)
		var count = rng.randi_range(1, 3)
		var cols_used = _random_cols(count, rng)
		for c in cols_used:
			var ntype = _pick_type(f, rng)
			grid[f][c] = _make_node(ntype, f, c, nodes)

	# Build connections: each node connects downward to 1-2 nodes on next floor
	for f in range(TOTAL_FLOORS - 1):
		for c in range(COLS):
			if grid[f][c] == null:
				continue
			var src = grid[f][c]
			# Find available targets on next floor
			var targets = []
			for tc in range(COLS):
				if grid[f+1][tc] != null:
					# Only connect to adjacent or same column
					if abs(tc - c) <= 1:
						targets.append(grid[f+1][tc])
			if targets.is_empty():
				# Connect to any on next floor
				for tc in range(COLS):
					if grid[f+1][tc] != null:
						targets.append(grid[f+1][tc])
			if targets.is_empty():
				continue
			# Connect to 1-2 targets
			targets.shuffle()
			var connect_count = min(rng.randi_range(1, 2), targets.size())
			for i in range(connect_count):
				var tgt = targets[i]
				if not src["connections"].has(tgt["id"]):
					src["connections"].append(tgt["id"])

	# Assign screen positions as Vector2
	var vp_w = 1280.0
	var vp_h = 720.0
	var margin_x = 180.0
	var margin_top = 60.0
	var margin_bot = 60.0
	var usable_h = vp_h - margin_top - margin_bot
	var usable_w = vp_w - margin_x * 2

	for node in nodes:
		var f = node["floor"]
		var c = node["col"]
		var px = margin_x + (c / float(COLS - 1)) * usable_w if COLS > 1 else vp_w / 2.0
		var py = margin_top + ((TOTAL_FLOORS - 1 - f) / float(TOTAL_FLOORS - 1)) * usable_h
		node["pos"] = Vector2(px, py)

	return nodes

static func _make_node(type: String, floor: int, col: int, nodes: Array) -> Dictionary:
	var node = {
		"id": nodes.size(),
		"type": type,
		"floor": floor,
		"col": col,
		"visited": false,
		"connections": [],
		"x": 0.0,
		"y": 0.0
	}
	nodes.append(node)
	return node

static func _random_cols(count: int, rng: RandomNumberGenerator) -> Array:
	var all = [0, 1, 2]
	all.shuffle()
	return all.slice(0, count)

static func _pick_type(floor: int, rng: RandomNumberGenerator) -> String:
	# Special floors
	if floor == 5 or floor == 10 or floor == 15:
		return TYPE_MINIBOSS
	if floor % 4 == 3:
		return TYPE_SHOP
	if floor % 6 == 5:
		return TYPE_CHEST
	if floor % 7 == 6:
		return TYPE_REST

	# Random weighted
	var roll = rng.randi_range(0, 99)
	if roll < 50:
		return TYPE_COMBAT
	elif roll < 65:
		return TYPE_ELITE
	elif roll < 75:
		return TYPE_EVENT
	elif roll < 85:
		return TYPE_SHOP
	elif roll < 92:
		return TYPE_CHEST
	else:
		return TYPE_REST
