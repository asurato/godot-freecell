extends GutTest

# ---- ヘルパー ----

func _card(suit: int, rank: int) -> CardResource:
	var c := CardResource.new()
	c.suit = suit
	c.rank = rank
	return c

func _empty_board() -> BoardResource:
	var b := BoardResource.new()
	BoardOps.init_empty(b)
	return b

func _zone(zone: int, index: int) -> ZoneRefResource:
	var z := ZoneRefResource.new()
	z.zone = zone
	z.index = index
	return z

# ---- home_index_for ----

func test_home_index_for_ace_on_empty() -> void:
	var b := _empty_board()
	var ace := _card(CardResource.Suit.SPADES, CardResource.RANK_ACE)
	assert_gte(RuleJudge.home_index_for(b, ace), 0)

func test_home_index_for_two_after_ace() -> void:
	var b := _empty_board()
	var ace := _card(CardResource.Suit.HEARTS, CardResource.RANK_ACE)
	BoardOps.home_push(b, 0, ace)
	var two := _card(CardResource.Suit.HEARTS, 2)
	assert_eq(RuleJudge.home_index_for(b, two), 0)

func test_home_index_for_wrong_suit() -> void:
	var b := _empty_board()
	var ace := _card(CardResource.Suit.HEARTS, CardResource.RANK_ACE)
	BoardOps.home_push(b, 0, ace)
	var two_spades := _card(CardResource.Suit.SPADES, 2)
	assert_eq(RuleJudge.home_index_for(b, two_spades), -1)

func test_home_index_for_two_on_empty() -> void:
	var b := _empty_board()
	var two := _card(CardResource.Suit.CLUBS, 2)
	assert_eq(RuleJudge.home_index_for(b, two), -1)

func test_home_index_for_not_next_rank() -> void:
	var b := _empty_board()
	var ace := _card(CardResource.Suit.DIAMONDS, CardResource.RANK_ACE)
	BoardOps.home_push(b, 1, ace)
	var three := _card(CardResource.Suit.DIAMONDS, 3)
	assert_eq(RuleJudge.home_index_for(b, three), -1)

# ---- is_legal_single: HOME→* は常に false ----

func test_home_to_anywhere_is_illegal() -> void:
	var b := _empty_board()
	var ace := _card(CardResource.Suit.SPADES, CardResource.RANK_ACE)
	BoardOps.home_push(b, 0, ace)
	var from := _zone(ZoneRefResource.Zone.HOME, 0)
	var to_tab := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_false(RuleJudge.is_legal_single(b, from, to_tab))

# ---- is_legal_single: TABLEAU→TABLEAU ----

func test_tableau_to_tableau_legal_opposite_color_one_less() -> void:
	var b := _empty_board()
	# 赤7 の上に黒6を置く
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(b, 1, _card(CardResource.Suit.SPADES, 6))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_true(RuleJudge.is_legal_single(b, from, to))

func test_tableau_to_tableau_illegal_same_color() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(b, 1, _card(CardResource.Suit.DIAMONDS, 6))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_false(RuleJudge.is_legal_single(b, from, to))

func test_tableau_to_tableau_illegal_rank_mismatch() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(b, 1, _card(CardResource.Suit.SPADES, 5))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_false(RuleJudge.is_legal_single(b, from, to))

func test_tableau_to_empty_tableau_is_legal() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 5))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	assert_true(RuleJudge.is_legal_single(b, from, to))

func test_tableau_from_empty_is_illegal() -> void:
	var b := _empty_board()
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	assert_false(RuleJudge.is_legal_single(b, from, to))

# ---- is_legal_single: TABLEAU→FREE ----

func test_tableau_to_free_empty_is_legal() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.CLUBS, 3))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.FREE, 0)
	assert_true(RuleJudge.is_legal_single(b, from, to))

func test_tableau_to_free_occupied_is_illegal() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.CLUBS, 3))
	BoardOps.free_set(b, 0, _card(CardResource.Suit.HEARTS, 9))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.FREE, 0)
	assert_false(RuleJudge.is_legal_single(b, from, to))

# ---- is_legal_single: TABLEAU→HOME ----

func test_tableau_to_home_ace_is_legal() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.CLUBS, CardResource.RANK_ACE))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.HOME, 0)
	assert_true(RuleJudge.is_legal_single(b, from, to))

func test_tableau_to_home_two_without_ace_is_illegal() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.CLUBS, 2))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.HOME, 0)
	assert_false(RuleJudge.is_legal_single(b, from, to))

# ---- is_legal_single: FREE→TABLEAU ----

func test_free_to_tableau_legal() -> void:
	var b := _empty_board()
	BoardOps.free_set(b, 0, _card(CardResource.Suit.SPADES, 6))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 7))
	var from := _zone(ZoneRefResource.Zone.FREE, 0)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_true(RuleJudge.is_legal_single(b, from, to))

func test_free_empty_to_tableau_is_illegal() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 7))
	var from := _zone(ZoneRefResource.Zone.FREE, 0)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_false(RuleJudge.is_legal_single(b, from, to))

# ---- is_legal_single: FREE→HOME ----

func test_free_to_home_ace_is_legal() -> void:
	var b := _empty_board()
	BoardOps.free_set(b, 1, _card(CardResource.Suit.DIAMONDS, CardResource.RANK_ACE))
	var from := _zone(ZoneRefResource.Zone.FREE, 1)
	var to := _zone(ZoneRefResource.Zone.HOME, 0)
	assert_true(RuleJudge.is_legal_single(b, from, to))
