extends "res://addons/gut/test.gd"


const CARD_SCENE := preload("res://addons/card-framework/card.tscn")


func _make_card(suit: String, rank: int) -> Card:
	var c: Card = CARD_SCENE.instantiate()
	c.card_info = {"suit": suit, "rank": rank}
	return c


# Builds a TableauPileView in isolation, with the given cards at indices
# 0..n-1 (bottom-to-top).
func _make_pile(cards: Array) -> TableauPileView:
	var pile := TableauPileView.new()
	pile.column_index = 0
	# Skip the parent CardContainer._ready logic by directly seeding _held_cards.
	for c in cards:
		pile._held_cards.append(c)
	autofree(pile)
	for c in cards:
		autofree(c)
	return pile


func test_hold_top_card_alone_when_no_run():
	# Pile: [club5, club4]. Same color → not a valid run, so holding club5
	# should pick up only the top (club4 if held=top, but here held=club5 itself).
	var c5 = _make_card("clubs", 5)
	var c4 = _make_card("clubs", 4)
	var pile = _make_pile([c5, c4])
	pile.hold_card(c5)
	# c5 is not the top, run [c5, c4] is invalid → nothing held.
	assert_eq(pile._holding_cards.size(), 0)
	pile._holding_cards.clear()
	pile.hold_card(c4)  # top, single card
	assert_eq(pile._holding_cards.size(), 1)
	assert_true(pile._holding_cards[0] == c4)


func test_hold_grabs_full_valid_run():
	# Pile: [spade5, heart4, club3] — opposite-color descending run of 3.
	var c5 = _make_card("spades", 5)
	var c4 = _make_card("hearts", 4)
	var c3 = _make_card("clubs", 3)
	var pile = _make_pile([c5, c4, c3])
	pile.hold_card(c5)
	assert_eq(pile._holding_cards.size(), 3)
	assert_true(pile._holding_cards[0] == c5)
	assert_true(pile._holding_cards[1] == c4)
	assert_true(pile._holding_cards[2] == c3)


func test_hold_subset_of_valid_run():
	# Same valid run; holding c4 (middle) should pick up [c4, c3].
	var c5 = _make_card("spades", 5)
	var c4 = _make_card("hearts", 4)
	var c3 = _make_card("clubs", 3)
	var pile = _make_pile([c5, c4, c3])
	pile.hold_card(c4)
	assert_eq(pile._holding_cards.size(), 2)
	assert_true(pile._holding_cards[0] == c4)
	assert_true(pile._holding_cards[1] == c3)


func test_hold_invalid_run_with_top_card_picks_only_top():
	# Pile: [spade5, heart4, heart3] — last pair same color → run from c5 invalid.
	var c5 = _make_card("spades", 5)
	var c4 = _make_card("hearts", 4)
	var c3 = _make_card("hearts", 3)
	var pile = _make_pile([c5, c4, c3])
	# Holding the top is always allowed.
	pile.hold_card(c3)
	assert_eq(pile._holding_cards.size(), 1)
	assert_true(pile._holding_cards[0] == c3)


func test_hold_card_not_in_pile_does_nothing():
	var pile = _make_pile([])
	var stranger = _make_card("hearts", 7)
	pile.hold_card(stranger)
	assert_eq(pile._holding_cards.size(), 0)
	stranger.queue_free()
