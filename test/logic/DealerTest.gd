extends GutTest

# ---- full_deck ----

func test_full_deck_count() -> void:
	assert_eq(Dealer.full_deck().size(), 52)

func test_full_deck_all_unique() -> void:
	var deck := Dealer.full_deck()
	for i in deck.size():
		for j in range(i + 1, deck.size()):
			assert_false(deck[i].equals(deck[j]), "重複カード: suit=%d rank=%d" % [deck[i].suit, deck[i].rank])

func test_full_deck_covers_all_suits_and_ranks() -> void:
	var deck := Dealer.full_deck()
	for suit in CardResource.Suit.values():
		for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			var found := false
			for card in deck:
				if card.suit == suit and card.rank == rank:
					found = true
					break
			assert_true(found, "デッキに存在しない: suit=%d rank=%d" % [suit, rank])

# ---- deal ----

func test_deal_total_cards() -> void:
	var board := Dealer.deal(42)
	var total := 0
	for col in BoardResource.TABLEAU_COUNT:
		total += BoardOps.tableau_size(board, col)
	assert_eq(total, 52)

func test_deal_left_four_columns_have_seven_cards() -> void:
	var board := Dealer.deal(42)
	for col in 4:
		assert_eq(BoardOps.tableau_size(board, col), 7, "列%d は7枚" % col)

func test_deal_right_four_columns_have_six_cards() -> void:
	var board := Dealer.deal(42)
	for col in range(4, 8):
		assert_eq(BoardOps.tableau_size(board, col), 6, "列%d は6枚" % col)

func test_deal_no_duplicates() -> void:
	var board := Dealer.deal(99)
	var seen: Dictionary = {}
	for col in BoardResource.TABLEAU_COUNT:
		for card in BoardOps.tableau_column(board, col):
			var key := "%d_%d" % [(card as CardResource).suit, (card as CardResource).rank]
			assert_false(seen.has(key), "重複カード: %s" % key)
			seen[key] = true

func test_deal_all_52_unique_cards() -> void:
	var board := Dealer.deal(7)
	var keys: Dictionary = {}
	for col in BoardResource.TABLEAU_COUNT:
		for card in BoardOps.tableau_column(board, col):
			var key := "%d_%d" % [(card as CardResource).suit, (card as CardResource).rank]
			keys[key] = true
	assert_eq(keys.size(), 52)

func test_deal_same_seed_gives_same_layout() -> void:
	var b1 := Dealer.deal(12345)
	var b2 := Dealer.deal(12345)
	for col in BoardResource.TABLEAU_COUNT:
		var col1 := BoardOps.tableau_column(b1, col)
		var col2 := BoardOps.tableau_column(b2, col)
		assert_eq(col1.size(), col2.size())
		for i in col1.size():
			assert_true((col1[i] as CardResource).equals(col2[i] as CardResource),
				"列%d[%d] が一致しない" % [col, i])

func test_deal_different_seeds_give_different_layouts() -> void:
	var b1 := Dealer.deal(1)
	var b2 := Dealer.deal(2)
	var differs := false
	for col in BoardResource.TABLEAU_COUNT:
		var col1 := BoardOps.tableau_column(b1, col)
		var col2 := BoardOps.tableau_column(b2, col)
		for i in col1.size():
			if not (col1[i] as CardResource).equals(col2[i] as CardResource):
				differs = true
				break
	assert_true(differs, "異なるシードは異なる配置になる")

func test_deal_freecell_empty() -> void:
	var board := Dealer.deal(0)
	for i in BoardResource.FREE_COUNT:
		assert_null(BoardOps.free_get(board, i))

func test_deal_home_empty() -> void:
	var board := Dealer.deal(0)
	for i in BoardResource.HOME_COUNT:
		assert_true(BoardOps.home_is_empty(board, i))
