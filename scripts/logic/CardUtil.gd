class_name CardUtil

# スート×ランク全組み合わせの52枚を返す。初期デッキの生成に使う。
static func full_deck() -> Array[CardResource]:
	var deck: Array[CardResource] = []
	for s in CardResource.Suit.values():
		for r in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			var c := CardResource.new()
			c.suit = s
			c.rank = r
			deck.append(c)
	return deck
