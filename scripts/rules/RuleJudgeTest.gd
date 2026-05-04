extends "res://addons/gut/test.gd"


func _card(suit: int, rank: int) -> CardModel:
	return CardModel.new(suit, rank)


# ---- Tableau → Tableau ----

func test_tableau_to_empty_tableau_accepts_any_card():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	assert_true(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(0), ZoneRefModel.tableau(1)))


func test_tableau_to_tableau_requires_opposite_color_one_less():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 7))
	# black 6 onto red 7: ok
	b.tableau_push(1, _card(CardModel.Suit.SPADES, 6))
	assert_true(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(1), ZoneRefModel.tableau(0)))


func test_tableau_to_tableau_rejects_same_color():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 7))
	b.tableau_push(1, _card(CardModel.Suit.DIAMONDS, 6))  # red on red
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(1), ZoneRefModel.tableau(0)))


func test_tableau_to_tableau_rejects_wrong_rank():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 7))
	b.tableau_push(1, _card(CardModel.Suit.SPADES, 5))  # 5 onto 7: skips 6
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(1), ZoneRefModel.tableau(0)))


# ---- Tableau → Free ----

func test_tableau_to_free_requires_empty_free():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	assert_true(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(0), ZoneRefModel.freecell(0)))

	b.free_set(1, _card(CardModel.Suit.HEARTS, 9))
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(0), ZoneRefModel.freecell(1)))


# ---- Free → Tableau ----

func test_free_to_tableau_follows_tableau_rule():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 7))
	b.free_set(0, _card(CardModel.Suit.SPADES, 6))
	assert_true(RuleJudgeModel.is_legal_single(b, ZoneRefModel.freecell(0), ZoneRefModel.tableau(0)))


func test_free_to_empty_tableau_ok():
	var b = BoardModel.new()
	b.free_set(0, _card(CardModel.Suit.HEARTS, 9))
	assert_true(RuleJudgeModel.is_legal_single(b, ZoneRefModel.freecell(0), ZoneRefModel.tableau(3)))


# ---- → Home ----

func test_home_requires_ace_on_empty():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 1))
	b.tableau_push(1, _card(CardModel.Suit.HEARTS, 2))
	assert_true(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(0), ZoneRefModel.home(0)))
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(1), ZoneRefModel.home(0)))


func test_home_requires_same_suit_ascending():
	var b = BoardModel.new()
	b.home_push(0, _card(CardModel.Suit.SPADES, 1))
	b.home_push(0, _card(CardModel.Suit.SPADES, 2))
	# spade 3 ok
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 3))
	# heart 3 not ok (different suit)
	b.tableau_push(1, _card(CardModel.Suit.HEARTS, 3))
	# spade 4 not ok (skip rank)
	b.tableau_push(2, _card(CardModel.Suit.SPADES, 4))

	assert_true(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(0), ZoneRefModel.home(0)))
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(1), ZoneRefModel.home(0)))
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(2), ZoneRefModel.home(0)))


func test_home_from_free_ok():
	var b = BoardModel.new()
	b.free_set(0, _card(CardModel.Suit.HEARTS, 1))
	assert_true(RuleJudgeModel.is_legal_single(b, ZoneRefModel.freecell(0), ZoneRefModel.home(2)))


# ---- Source / Destination edge cases ----

func test_empty_source_rejected():
	var b = BoardModel.new()
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(0), ZoneRefModel.tableau(1)))
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.freecell(0), ZoneRefModel.tableau(0)))


func test_home_source_rejected():
	var b = BoardModel.new()
	b.home_push(0, _card(CardModel.Suit.SPADES, 1))
	# Even if destination would otherwise be legal, moves out of home are forbidden.
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.home(0), ZoneRefModel.tableau(0)))
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.home(0), ZoneRefModel.freecell(0)))


func test_same_zone_same_index_rejected():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	assert_false(RuleJudgeModel.is_legal_single(b, ZoneRefModel.tableau(0), ZoneRefModel.tableau(0)))


func test_zone_ref_equals():
	assert_true(ZoneRefModel.tableau(2).equals(ZoneRefModel.tableau(2)))
	assert_false(ZoneRefModel.tableau(2).equals(ZoneRefModel.tableau(3)))
	assert_false(ZoneRefModel.tableau(2).equals(ZoneRefModel.freecell(2)))
	assert_false(ZoneRefModel.tableau(0).equals(null))
