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

# ---- color ----

func test_color_spades_is_black() -> void:
	assert_eq(_spades(1).color(), CardResource.CardColor.BLACK)

func test_color_clubs_is_black() -> void:
	assert_eq(_clubs(5).color(), CardResource.CardColor.BLACK)

func test_color_hearts_is_red() -> void:
	assert_eq(_hearts(1).color(), CardResource.CardColor.RED)

func test_color_diamonds_is_red() -> void:
	assert_eq(_diamonds(13).color(), CardResource.CardColor.RED)

# ---- is_opposite_color ----

func test_opposite_black_red() -> void:
	assert_true(_spades(1).is_opposite_color(_hearts(2)))

func test_opposite_red_black() -> void:
	assert_true(_diamonds(7).is_opposite_color(_clubs(8)))

func test_not_opposite_both_black() -> void:
	assert_false(_spades(3).is_opposite_color(_clubs(4)))

func test_not_opposite_both_red() -> void:
	assert_false(_hearts(6).is_opposite_color(_diamonds(7)))

# ---- is_one_less_than ----

func test_one_less_true() -> void:
	assert_true(_spades(6).is_one_less_than(_hearts(7)))

func test_one_less_false_equal() -> void:
	assert_false(_spades(7).is_one_less_than(_hearts(7)))

func test_one_less_false_two_apart() -> void:
	assert_false(_spades(5).is_one_less_than(_hearts(7)))

func test_one_less_ace_two() -> void:
	assert_true(_clubs(1).is_one_less_than(_diamonds(2)))

# ---- equals ----

func test_equals_same_suit_and_rank() -> void:
	assert_true(_hearts(7).equals(_hearts(7)))

func test_equals_different_suit() -> void:
	assert_false(_spades(1).equals(_hearts(1)))

func test_equals_different_rank() -> void:
	assert_false(_spades(1).equals(_spades(2)))

func test_equals_different_suit_and_rank() -> void:
	assert_false(_clubs(3).equals(_diamonds(5)))
