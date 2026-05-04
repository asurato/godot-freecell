extends "res://addons/gut/test.gd"


func _make_card(suit: int, rank: int) -> CardModel:
	return CardModel.new(suit, rank)


func test_empty_board_invariants():
	var b = BoardModel.new()
	for i in range(BoardModel.TABLEAU_COUNT):
		assert_true(b.tableau_is_empty(i))
		assert_eq(b.tableau_size(i), 0)
		assert_null(b.tableau_top(i))
	for i in range(BoardModel.FREE_COUNT):
		assert_true(b.free_is_empty(i))
		assert_null(b.free_get(i))
	for i in range(BoardModel.HOME_COUNT):
		assert_true(b.home_is_empty(i))
		assert_null(b.home_top(i))
	assert_eq(b.free_empty_count(), 4)
	assert_eq(b.tableau_empty_count(), 8)


func test_tableau_push_pop_top():
	var b = BoardModel.new()
	var c1 = _make_card(CardModel.Suit.SPADES, 5)
	var c2 = _make_card(CardModel.Suit.HEARTS, 4)
	b.tableau_push(0, c1)
	b.tableau_push(0, c2)
	assert_eq(b.tableau_size(0), 2)
	assert_true(b.tableau_top(0).equals(c2))
	assert_true(b.tableau_peek(0, 0).equals(c1))
	assert_true(b.tableau_peek(0, 1).equals(c2))
	var popped = b.tableau_pop(0)
	assert_true(popped.equals(c2))
	assert_eq(b.tableau_size(0), 1)


func test_free_set_clear():
	var b = BoardModel.new()
	var c = _make_card(CardModel.Suit.CLUBS, 7)
	b.free_set(2, c)
	assert_false(b.free_is_empty(2))
	assert_true(b.free_get(2).equals(c))
	assert_eq(b.free_empty_count(), 3)
	b.free_clear(2)
	assert_true(b.free_is_empty(2))
	assert_eq(b.free_empty_count(), 4)


func test_home_push_pop_top():
	var b = BoardModel.new()
	var ace = _make_card(CardModel.Suit.HEARTS, 1)
	var two = _make_card(CardModel.Suit.HEARTS, 2)
	b.home_push(0, ace)
	b.home_push(0, two)
	assert_eq(b.home_size(0), 2)
	assert_true(b.home_top(0).equals(two))
	var popped = b.home_pop(0)
	assert_true(popped.equals(two))
	assert_eq(b.home_size(0), 1)
	assert_true(b.home_top(0).equals(ace))


func test_tableau_empty_count():
	var b = BoardModel.new()
	b.tableau_push(0, _make_card(CardModel.Suit.SPADES, 1))
	b.tableau_push(3, _make_card(CardModel.Suit.SPADES, 2))
	assert_eq(b.tableau_empty_count(), 6)


func test_tableau_column_returns_copy():
	var b = BoardModel.new()
	var c = _make_card(CardModel.Suit.SPADES, 5)
	b.tableau_push(0, c)
	var snap = b.tableau_column(0)
	snap.append(_make_card(CardModel.Suit.HEARTS, 4))
	assert_eq(b.tableau_size(0), 1, "Mutating returned column should not affect the board")


func test_clone_is_independent():
	var b = BoardModel.new()
	b.tableau_push(0, _make_card(CardModel.Suit.SPADES, 5))
	b.free_set(1, _make_card(CardModel.Suit.HEARTS, 6))
	b.home_push(2, _make_card(CardModel.Suit.CLUBS, 1))

	var copy = b.clone()
	assert_true(b.equals(copy))

	# Mutate original; copy must not change.
	b.tableau_push(0, _make_card(CardModel.Suit.HEARTS, 4))
	b.free_clear(1)
	b.home_pop(2)

	assert_eq(copy.tableau_size(0), 1)
	assert_false(copy.free_is_empty(1))
	assert_eq(copy.home_size(2), 1)


func test_equals():
	var a = BoardModel.new()
	var b = BoardModel.new()
	assert_true(a.equals(b), "Two empty boards are equal")

	a.tableau_push(0, _make_card(CardModel.Suit.SPADES, 5))
	assert_false(a.equals(b))

	b.tableau_push(0, _make_card(CardModel.Suit.SPADES, 5))
	assert_true(a.equals(b))

	assert_false(a.equals(null))


func test_zone_enum_values_are_distinct():
	assert_ne(BoardModel.Zone.TABLEAU, BoardModel.Zone.FREE)
	assert_ne(BoardModel.Zone.FREE, BoardModel.Zone.HOME)
	assert_ne(BoardModel.Zone.TABLEAU, BoardModel.Zone.HOME)
