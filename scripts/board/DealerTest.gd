extends "res://addons/gut/test.gd"


func test_same_seed_produces_identical_boards():
	var a = DealerModel.deal(42)
	var b = DealerModel.deal(42)
	assert_true(a.equals(b))


func test_different_seeds_produce_different_boards():
	var a = DealerModel.deal(1)
	var b = DealerModel.deal(2)
	assert_false(a.equals(b))


func test_deals_all_52_cards_uniquely():
	var board = DealerModel.deal(123)
	var seen := {}
	for col in range(BoardModel.TABLEAU_COUNT):
		var stack = board.tableau_column(col)
		for card in stack:
			var key = card.to_string_repr()
			assert_false(seen.has(key), "Duplicate card: %s" % key)
			seen[key] = true
	assert_eq(seen.size(), 52)


func test_column_distribution_7_7_7_7_6_6_6_6():
	var board = DealerModel.deal(7)
	for col in range(4):
		assert_eq(board.tableau_size(col), 7, "Column %d should have 7 cards" % col)
	for col in range(4, 8):
		assert_eq(board.tableau_size(col), 6, "Column %d should have 6 cards" % col)


func test_free_and_home_start_empty():
	var board = DealerModel.deal(99)
	assert_eq(board.free_empty_count(), 4)
	for i in range(BoardModel.HOME_COUNT):
		assert_true(board.home_is_empty(i))


func test_seed_zero_works():
	var board = DealerModel.deal(0)
	assert_eq(board.tableau_size(0) + board.tableau_size(1) + board.tableau_size(2) + board.tableau_size(3), 28)
