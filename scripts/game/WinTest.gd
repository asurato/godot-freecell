extends "res://addons/gut/test.gd"


func _card(suit: int, rank: int) -> CardModel:
	return CardModel.new(suit, rank)


func _build_won_board() -> BoardModel:
	var b = BoardModel.new()
	for i in range(BoardModel.HOME_COUNT):
		var suit = i  # SPADES, HEARTS, DIAMONDS, CLUBS
		for r in range(1, 14):
			b.home_push(i, _card(suit, r))
	return b


func test_empty_board_is_not_won():
	var b = BoardModel.new()
	assert_false(WinModel.is_won(b))


func test_partially_filled_home_not_won():
	var b = BoardModel.new()
	b.home_push(0, _card(CardModel.Suit.SPADES, 1))
	assert_false(WinModel.is_won(b))


func test_three_kings_one_missing_not_won():
	var b = _build_won_board()
	# Replace top of home[3] (King) with a Queen.
	b.home_pop(3)
	b.home_push(3, _card(CardModel.Suit.CLUBS, 12))
	assert_false(WinModel.is_won(b))


func test_all_kings_is_won():
	var b = _build_won_board()
	assert_true(WinModel.is_won(b))
