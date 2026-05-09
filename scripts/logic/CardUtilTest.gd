extends GutTest

# ---- ヘルパー ----

func _card(suit: int, rank: int) -> CardResource:
	var c := CardResource.new()
	c.suit = suit
	c.rank = rank
	return c

func _spades(rank: int)   -> CardResource: return _card(CardResource.Suit.SPADES,   rank)
func _hearts(rank: int)   -> CardResource: return _card(CardResource.Suit.HEARTS,   rank)
func _diamonds(rank: int) -> CardResource: return _card(CardResource.Suit.DIAMONDS, rank)
func _clubs(rank: int)    -> CardResource: return _card(CardResource.Suit.CLUBS,    rank)

# ---- full_deck ----

func test_full_deck_count() -> void:
	assert_eq(CardUtil.full_deck().size(), 52)

func test_full_deck_all_unique() -> void:
	var deck := CardUtil.full_deck()
	for i in deck.size():
		for j in range(i + 1, deck.size()):
			assert_false(deck[i].equals(deck[j]), "重複カード: suit=%d rank=%d" % [deck[i].suit, deck[i].rank])

func test_full_deck_covers_all_suits_and_ranks() -> void:
	var deck := CardUtil.full_deck()
	for suit in CardResource.Suit.values():
		for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			var found := false
			for card in deck:
				if card.suit == suit and card.rank == rank:
					found = true
					break
			assert_true(found, "デッキに存在しない: suit=%d rank=%d" % [suit, rank])
