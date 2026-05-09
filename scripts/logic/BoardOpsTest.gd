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

# ---- init_empty ----

func test_init_empty_tableau_count() -> void:
	var b := _empty_board()
	assert_eq(b.tableau.size(), BoardResource.TABLEAU_COUNT)

func test_init_empty_tableau_all_empty() -> void:
	var b := _empty_board()
	for i in BoardResource.TABLEAU_COUNT:
		assert_true(BoardOps.tableau_is_empty(b, i))

func test_init_empty_free_count() -> void:
	var b := _empty_board()
	assert_eq(b.free.size(), BoardResource.FREE_COUNT)

func test_init_empty_free_all_null() -> void:
	var b := _empty_board()
	for i in BoardResource.FREE_COUNT:
		assert_null(BoardOps.free_get(b, i))

func test_init_empty_home_count() -> void:
	var b := _empty_board()
	assert_eq(b.home.size(), BoardResource.HOME_COUNT)

func test_init_empty_home_all_empty() -> void:
	var b := _empty_board()
	for i in BoardResource.HOME_COUNT:
		assert_true(BoardOps.home_is_empty(b, i))

# ---- clone ----

func test_clone_is_independent() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.SPADES, 5)
	BoardOps.tableau_push(b, 0, card)
	var b2 := BoardOps.clone(b)
	BoardOps.tableau_pop(b2, 0)
	assert_eq(BoardOps.tableau_size(b, 0), 1, "clone 元は変化しない")
	assert_eq(BoardOps.tableau_size(b2, 0), 0)

func test_clone_free_independent() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.HEARTS, 3)
	BoardOps.free_set(b, 1, card)
	var b2 := BoardOps.clone(b)
	BoardOps.free_clear(b2, 1)
	assert_not_null(BoardOps.free_get(b, 1), "clone 元のフリーセルは変化しない")
	assert_null(BoardOps.free_get(b2, 1))

func test_clone_home_independent() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.DIAMONDS, 1)
	BoardOps.home_push(b, 2, card)
	var b2 := BoardOps.clone(b)
	BoardOps.home_pop(b2, 2)
	assert_eq(BoardOps.home_size(b, 2), 1, "clone 元のホームセルは変化しない")
	assert_eq(BoardOps.home_size(b2, 2), 0)

# ---- タブロー操作 ----

func test_tableau_push_and_top() -> void:
	var b := _empty_board()
	var c1 := _card(CardResource.Suit.SPADES, 7)
	var c2 := _card(CardResource.Suit.HEARTS, 6)
	BoardOps.tableau_push(b, 0, c1)
	BoardOps.tableau_push(b, 0, c2)
	assert_true(BoardOps.tableau_top(b, 0).equals(c2))

func test_tableau_top_empty_returns_null() -> void:
	var b := _empty_board()
	assert_null(BoardOps.tableau_top(b, 0))

func test_tableau_pop() -> void:
	var b := _empty_board()
	var c := _card(CardResource.Suit.CLUBS, 10)
	BoardOps.tableau_push(b, 3, c)
	var popped := BoardOps.tableau_pop(b, 3)
	assert_true(popped.equals(c))
	assert_true(BoardOps.tableau_is_empty(b, 3))

func test_tableau_size() -> void:
	var b := _empty_board()
	assert_eq(BoardOps.tableau_size(b, 0), 0)
	BoardOps.tableau_push(b, 0, _card(0, 1))
	BoardOps.tableau_push(b, 0, _card(0, 2))
	assert_eq(BoardOps.tableau_size(b, 0), 2)

func test_tableau_column_returns_array() -> void:
	var b := _empty_board()
	var c := _card(CardResource.Suit.SPADES, 3)
	BoardOps.tableau_push(b, 2, c)
	var col := BoardOps.tableau_column(b, 2)
	assert_eq(col.size(), 1)
	assert_true((col[0] as CardResource).equals(c))

func test_tableau_empty_count() -> void:
	var b := _empty_board()
	assert_eq(BoardOps.tableau_empty_count(b), BoardResource.TABLEAU_COUNT)
	BoardOps.tableau_push(b, 0, _card(0, 5))
	assert_eq(BoardOps.tableau_empty_count(b), BoardResource.TABLEAU_COUNT - 1)

# ---- フリーセル操作 ----

func test_free_set_get() -> void:
	var b := _empty_board()
	var c := _card(CardResource.Suit.HEARTS, 9)
	BoardOps.free_set(b, 2, c)
	assert_true(BoardOps.free_get(b, 2).equals(c))

func test_free_clear() -> void:
	var b := _empty_board()
	BoardOps.free_set(b, 0, _card(0, 1))
	BoardOps.free_clear(b, 0)
	assert_null(BoardOps.free_get(b, 0))

func test_free_is_empty() -> void:
	var b := _empty_board()
	assert_true(BoardOps.free_is_empty(b, 3))
	BoardOps.free_set(b, 3, _card(0, 1))
	assert_false(BoardOps.free_is_empty(b, 3))

func test_free_empty_count() -> void:
	var b := _empty_board()
	assert_eq(BoardOps.free_empty_count(b), BoardResource.FREE_COUNT)
	BoardOps.free_set(b, 0, _card(0, 1))
	BoardOps.free_set(b, 2, _card(0, 2))
	assert_eq(BoardOps.free_empty_count(b), 2)

# ---- ホームセル操作 ----

func test_home_push_and_top() -> void:
	var b := _empty_board()
	var c := _card(CardResource.Suit.SPADES, 1)
	BoardOps.home_push(b, 0, c)
	assert_true(BoardOps.home_top(b, 0).equals(c))

func test_home_top_empty_returns_null() -> void:
	var b := _empty_board()
	assert_null(BoardOps.home_top(b, 1))

func test_home_pop() -> void:
	var b := _empty_board()
	var c := _card(CardResource.Suit.CLUBS, 1)
	BoardOps.home_push(b, 3, c)
	var popped := BoardOps.home_pop(b, 3)
	assert_true(popped.equals(c))
	assert_true(BoardOps.home_is_empty(b, 3))

func test_home_size() -> void:
	var b := _empty_board()
	assert_eq(BoardOps.home_size(b, 0), 0)
	BoardOps.home_push(b, 0, _card(0, 1))
	BoardOps.home_push(b, 0, _card(0, 2))
	assert_eq(BoardOps.home_size(b, 0), 2)
