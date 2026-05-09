extends Node

# --- Player State ---
var player_hp: int = 80
var player_max_hp: int = 80
var player_shield: int = 0
var gold: int = 0
var relics: Array = []
var floor_num: int = 0
var map_node_index: int = 0  # which node on the map the player is at

# --- Run limits (can be modified by relics/events) ---
var max_discards: int = 2
var max_rolls: int = 1
var discards_used: int = 0
var rolls_used: int = 0

# --- Elemental affinity ---
# fire / ice / lightning / none
var player_element: String = "none"
var element_stacks: int = 0  # status stacks on enemy

# --- Map ---
var map_nodes: Array = []   # Array of {type, floor, col, visited, x, y, connections}
var current_map_node: int = 0

# --- Deck ---
var deck: Array = []

func reset_run():
	player_hp = 80
	player_max_hp = 80
	player_shield = 0
	gold = 0
	relics = []
	floor_num = 0
	map_node_index = 0
	max_discards = 2
	max_rolls = 1
	discards_used = 0
	rolls_used = 0
	player_element = "none"
	element_stacks = 0
	map_nodes = []
	current_map_node = 0
	deck = []
	build_deck()

func build_deck():
	deck = []
	var suits = ["♠","♥","♦","♣"]
	var ranks = ["2","3","4","5","6","7","8","9","10","J","Q","K","A"]
	for s in suits:
		for r in ranks:
			deck.append({"rank": r, "suit": s})
	deck.shuffle()

func draw_cards(n: int) -> Array:
	if deck.size() < n:
		build_deck()
	var hand = []
	for i in range(n):
		if deck.size() > 0:
			hand.append(deck.pop_back())
	return hand

func has_relic(name: String) -> bool:
	return relics.has(name)

func heal(amount: int):
	player_hp = min(player_hp + amount, player_max_hp)

func take_damage(amount: int):
	var absorbed = min(player_shield, amount)
	player_shield -= absorbed
	amount -= absorbed
	player_hp -= amount
	player_hp = max(player_hp, 0)
