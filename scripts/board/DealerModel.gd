class_name DealerModel
extends RefCounted


static func deal(seed: int) -> BoardModel:
	var deck := CardModel.full_deck()
	_shuffle(deck, seed)

	var board := BoardModel.new()
	# 左から右へ、行ごとに配る: カードは列 0,1,...,7,0,1,... の順に置かれる。
	# 結果として 0〜3 列目は 7 枚ずつ、4〜7 列目は 6 枚ずつ（合計 52 枚）になる。
	var i := 0
	for card in deck:
		var col := i % BoardModel.TABLEAU_COUNT
		board.tableau_push(col, card)
		i += 1
	return board


static func _shuffle(arr: Array, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# Fisher-Yates シャッフル
	for k in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var tmp = arr[k]
		arr[k] = arr[j]
		arr[j] = tmp
