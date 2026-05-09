extends GutTest

func _card(suit: int, rank: int) -> CardResource:
	var c := CardResource.new()
	c.suit = suit
	c.rank = rank
	return c

func _empty_board() -> BoardResource:
	var b := BoardResource.new()
	BoardOps.init_empty(b)
	return b

func test_is_won_false_on_empty_board() -> void:
	var b := _empty_board()
	assert_false(WinJudge.is_won(b))

func test_is_won_false_when_partial() -> void:
	var b := _empty_board()
	for suit in range(4):
		for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			BoardOps.home_push(b, suit, _card(suit, rank))
	# 1枚だけKINGを取り除く
	BoardOps.home_pop(b, 0)
	assert_false(WinJudge.is_won(b))

func test_is_won_true_when_all_kings() -> void:
	var b := _empty_board()
	for suit in range(4):
		for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			BoardOps.home_push(b, suit, _card(suit, rank))
	assert_true(WinJudge.is_won(b))
