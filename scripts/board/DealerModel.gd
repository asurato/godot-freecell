class_name DealerModel
extends RefCounted


static func deal(seed: int) -> BoardModel:
	var deck := CardModel.full_deck()
	_shuffle(deck, seed)

	var board := BoardModel.new()
	# Distribute left-to-right, row-by-row: cards go to columns 0,1,...,7,0,1,...
	# This yields 7 cards in cols 0-3 and 6 cards in cols 4-7 (total 52).
	var i := 0
	for card in deck:
		var col := i % BoardModel.TABLEAU_COUNT
		board.tableau_push(col, card)
		i += 1
	return board


static func _shuffle(arr: Array, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# Fisher-Yates
	for k in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var tmp = arr[k]
		arr[k] = arr[j]
		arr[j] = tmp
