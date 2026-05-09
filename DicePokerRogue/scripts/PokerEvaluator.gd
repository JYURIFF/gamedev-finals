extends Node
class_name PokerEvaluator

const RANK_VALUES = {
	"2": 2, "3": 3, "4": 4, "5": 5, "6": 6, "7": 7,
	"8": 8, "9": 9, "10": 10, "J": 11, "Q": 12, "K": 13, "A": 14
}

const HAND_NAMES = [
	"High Card", "Pair", "Two Pair", "Three of a Kind",
	"Straight", "Flush", "Full House", "Four of a Kind",
	"Straight Flush", "Royal Flush"
]

const HAND_BASE_DMG = [5, 15, 25, 40, 50, 60, 80, 100, 150, 200]
const HAND_MULT    = [1,  1,  2,  2,  3,  3,  4,   5,   6,   8]

static func evaluate(cards: Array) -> Dictionary:
	if cards.is_empty():
		return {"name": "No Cards", "base": 0, "mult": 1, "rank": -1}

	var ranks = []
	var suits = []
	for c in cards:
		ranks.append(RANK_VALUES[c["rank"]])
		suits.append(c["suit"])

	ranks.sort()

	var rank_counts = {}
	for r in ranks:
		rank_counts[r] = rank_counts.get(r, 0) + 1

	var counts = rank_counts.values()
	counts.sort()
	counts.reverse()

	var is_flush = _is_flush(suits)
	var is_straight = _is_straight(ranks)
	var is_royal = is_straight and is_flush and ranks[0] == 10

	var hand_rank = 0

	if is_royal:
		hand_rank = 9
	elif is_straight and is_flush:
		hand_rank = 8
	elif counts[0] == 4:
		hand_rank = 7
	elif counts[0] == 3 and counts.size() > 1 and counts[1] == 2:
		hand_rank = 6
	elif is_flush:
		hand_rank = 5
	elif is_straight:
		hand_rank = 4
	elif counts[0] == 3:
		hand_rank = 3
	elif counts[0] == 2 and counts.size() > 1 and counts[1] == 2:
		hand_rank = 2
	elif counts[0] == 2:
		hand_rank = 1
	else:
		hand_rank = 0

	# Card rank bonus
	var card_bonus = 0
	for r in ranks:
		card_bonus += r

	return {
		"name": HAND_NAMES[hand_rank],
		"base": HAND_BASE_DMG[hand_rank] + card_bonus,
		"mult": HAND_MULT[hand_rank],
		"rank": hand_rank
	}

static func _is_flush(suits: Array) -> bool:
	if suits.size() < 5:
		return false
	var first = suits[0]
	for s in suits:
		if s != first:
			return false
	return true

static func _is_straight(ranks: Array) -> bool:
	if ranks.size() < 5:
		return false
	# Check for A-2-3-4-5 low straight
	var low = [2, 3, 4, 5, 14]
	var sorted_r = ranks.duplicate()
	sorted_r.sort()
	if sorted_r == low:
		return true
	for i in range(1, sorted_r.size()):
		if sorted_r[i] != sorted_r[i-1] + 1:
			return false
	return true
