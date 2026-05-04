extends "res://addons/gut/test.gd"


func test_full_deck_has_52_unique_cards():
	var deck = CardModel.full_deck()
	assert_eq(deck.size(), 52)
	var seen := {}
	for c in deck:
		seen[c.to_string_repr()] = true
	assert_eq(seen.size(), 52, "All 52 cards should be unique")


func test_color_for_each_suit():
	assert_eq(CardModel.new(CardModel.Suit.SPADES, 1).color(), CardModel.CardColor.BLACK)
	assert_eq(CardModel.new(CardModel.Suit.CLUBS, 1).color(), CardModel.CardColor.BLACK)
	assert_eq(CardModel.new(CardModel.Suit.HEARTS, 1).color(), CardModel.CardColor.RED)
	assert_eq(CardModel.new(CardModel.Suit.DIAMONDS, 1).color(), CardModel.CardColor.RED)


func test_is_opposite_color():
	var spade5 = CardModel.new(CardModel.Suit.SPADES, 5)
	var heart6 = CardModel.new(CardModel.Suit.HEARTS, 6)
	var club5 = CardModel.new(CardModel.Suit.CLUBS, 5)
	assert_true(spade5.is_opposite_color(heart6))
	assert_false(spade5.is_opposite_color(club5))


func test_is_one_less_than():
	var c5 = CardModel.new(CardModel.Suit.SPADES, 5)
	var c6 = CardModel.new(CardModel.Suit.HEARTS, 6)
	var c7 = CardModel.new(CardModel.Suit.HEARTS, 7)
	assert_true(c5.is_one_less_than(c6))
	assert_false(c5.is_one_less_than(c7))
	assert_false(c6.is_one_less_than(c5))


func test_equals():
	var a = CardModel.new(CardModel.Suit.SPADES, 7)
	var b = CardModel.new(CardModel.Suit.SPADES, 7)
	var c = CardModel.new(CardModel.Suit.SPADES, 8)
	var d = CardModel.new(CardModel.Suit.HEARTS, 7)
	assert_true(a.equals(b))
	assert_false(a.equals(c))
	assert_false(a.equals(d))
	assert_false(a.equals(null))


func test_string_representation_unique_per_card():
	var deck = CardModel.full_deck()
	var reprs := {}
	for c in deck:
		reprs[c.to_string_repr()] = true
	assert_eq(reprs.size(), 52)


func test_image_filename_matches_assets():
	assert_eq(CardModel.new(CardModel.Suit.SPADES, 1).image_filename(), "card_spades_A.png")
	assert_eq(CardModel.new(CardModel.Suit.HEARTS, 10).image_filename(), "card_hearts_10.png")
	assert_eq(CardModel.new(CardModel.Suit.CLUBS, 2).image_filename(), "card_clubs_02.png")
	assert_eq(CardModel.new(CardModel.Suit.DIAMONDS, 13).image_filename(), "card_diamonds_K.png")
	assert_eq(CardModel.new(CardModel.Suit.CLUBS, 11).image_filename(), "card_clubs_J.png")
	assert_eq(CardModel.new(CardModel.Suit.HEARTS, 12).image_filename(), "card_hearts_Q.png")


func test_extreme_ranks():
	var min_card = CardModel.new(CardModel.Suit.SPADES, 1)
	var max_card = CardModel.new(CardModel.Suit.CLUBS, 13)
	assert_eq(min_card.rank, 1)
	assert_eq(max_card.rank, 13)
