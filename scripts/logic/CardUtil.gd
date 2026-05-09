## スート×ランク全組み合わせの52枚デッキ生成ユーティリティ。
class_name CardUtil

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
