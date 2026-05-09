## シードから BoardResource を生成する静的メソッド集。
class_name Dealer

## 52枚すべての CardResource を返す。スート×ランクの全組み合わせ。
static func full_deck() -> Array[CardResource]:
	var deck: Array[CardResource] = []
	for s in CardResource.Suit.values():
		for r in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			var c := CardResource.new()
			c.suit = s
			c.rank = r
			deck.append(c)
	return deck

## 52枚をシードでシャッフルし8列に配った BoardResource を返す。
## 左4列は7枚、右4列は6枚。
static func deal(game_seed: int) -> BoardResource:
	var deck := Dealer.full_deck()

	var rng := RandomNumberGenerator.new()
	rng.seed = game_seed
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := deck[i]
		deck[i] = deck[j]
		deck[j] = tmp

	var board := BoardResource.new()
	BoardOps.init_empty(board)

	var card_index := 0
	for col in BoardResource.TABLEAU_COUNT:
		var count := 7 if col < 4 else 6
		for _i in count:
			BoardOps.tableau_push(board, col, deck[card_index])
			card_index += 1

	return board
