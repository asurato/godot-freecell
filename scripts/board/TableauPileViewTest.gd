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


# ---- pickable / hover gating ----

# Returns the lowest pickable index by mirroring _update_target_positions's
# scan. Kept here (not via _update_target_positions) so the assertion does not
# depend on having a drop_zone / Cards node wired up.
func _lowest_pickable_index(pile: TableauPileView) -> int:
	var pickable_from := pile._held_cards.size() - 1
	if pile._held_cards.size() >= 2:
		for i in range(pile._held_cards.size() - 2, -1, -1):
			var run := []
			for j in range(i, pile._held_cards.size()):
				run.append(pile._held_cards[j])
			if pile._run_is_valid(run):
				pickable_from = i
			else:
				break
	return pickable_from


func test_pickable_only_top_when_no_run():
	# Pile: [club5, club4] — same color, so club5 is NOT pickable.
	var c5 = _make_card("clubs", 5)
	var c4 = _make_card("clubs", 4)
	var pile = _make_pile([c5, c4])
	assert_eq(_lowest_pickable_index(pile), 1,
		"Only the top card should be pickable when run is invalid")


func test_pickable_extends_through_valid_run():
	# Pile: [spade5, heart4, club3] — full opposite-color descending run.
	var c5 = _make_card("spades", 5)
	var c4 = _make_card("hearts", 4)
	var c3 = _make_card("clubs", 3)
	var pile = _make_pile([c5, c4, c3])
	assert_eq(_lowest_pickable_index(pile), 0,
		"Whole run is pickable from the bottom")


func test_pickable_stops_at_break():
	# Pile: [heart7, spade6, heart4, club3]
	# Top-down run check from index 3 up: c3-c4 valid, c4-c6 invalid (gap).
	# So pickable_from should be 2 (the heart4), not 1 or 0.
	var h7 = _make_card("hearts", 7)
	var s6 = _make_card("spades", 6)
	var h4 = _make_card("hearts", 4)
	var c3 = _make_card("clubs", 3)
	var pile = _make_pile([h7, s6, h4, c3])
	assert_eq(_lowest_pickable_index(pile), 2,
		"Pickable run stops at the first break going downward")


func test_pickable_single_card():
	var c5 = _make_card("clubs", 5)
	var pile = _make_pile([c5])
	assert_eq(_lowest_pickable_index(pile), 0,
		"A lone card is always pickable")
