extends "res://addons/gut/test.gd"


func _card(suit: int, rank: int) -> CardModel:
	return CardModel.new(suit, rank)


# Helper: builds a board where every tableau column has a sorted descending
# stack of its own suit, top is the smallest rank → fully eligible for
# auto-complete with no need for buffers.
func _eligible_simple_board() -> BoardModel:
	var b = BoardModel.new()
	# Place 13 cards per suit on cols 0..3 with K at bottom and A on top.
	for col in range(4):
		var suit = col
		for rank in range(13, 0, -1):
			b.tableau_push(col, _card(suit, rank))
	return b


func test_won_board_is_not_eligible():
	var b = BoardModel.new()
	# Manually move all cards home.
	for col in range(4):
		var suit = col
		for r in range(1, 14):
			b.home_push(col, _card(suit, r))
	assert_false(AutoCompleteModel.is_eligible(b), "Already-won board has no plan to make")


func test_eligible_board_yields_plan():
	var b = _eligible_simple_board()
	assert_true(AutoCompleteModel.is_eligible(b))


func test_plan_reaches_win_when_applied():
	var b = _eligible_simple_board()
	var plan = AutoCompleteModel.plan(b)
	assert_eq(plan.size(), 52)
	# Apply plan on a clone and verify win.
	var clone = b.clone()
	for m in plan:
		MoverModel.apply_single(clone, m.from, m.to)
	assert_true(WinModel.is_won(clone))


func test_ineligible_board_returns_empty_plan():
	var b = BoardModel.new()
	# A scenario that cannot be finished: cards out of order with no exits.
	# Put a heart 5 below a heart A in same column → A on top, but we'd need
	# to send A first then 5, but 5 needs 4 first. Fail.
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 5))
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 1))  # ace on top
	# Add unrelated cards on other cols that can never go home (e.g. lone Ks).
	b.tableau_push(1, _card(CardModel.Suit.SPADES, 13))  # spade K with no spade A,2,...,12 below.
	# After sending heart A → home, then heart 5 → can't (need heart 2,3,4 first), stuck.
	assert_eq(AutoCompleteModel.plan(b).size(), 0)


func test_plan_handles_freecell_cards():
	var b = BoardModel.new()
	# Two aces — one on tableau, one in free cell.
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 1))
	b.free_set(0, _card(CardModel.Suit.HEARTS, 1))
	var plan = AutoCompleteModel.plan(b)
	# Plan should send both aces home, no more cards exist.
	# But other cards (2-K of all suits) are missing; this is not a "won" state.
	# Win requires all 4 K-tops; with only 2 aces, plan returns empty (cannot finish).
	assert_eq(plan.size(), 0)
