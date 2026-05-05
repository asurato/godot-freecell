extends "res://addons/gut/test.gd"


func _card(suit: int, rank: int) -> CardModel:
	return CardModel.new(suit, rank)


# Build a board with one card on tableau col 0 and any pre-existing home stacks.
# `home_setup` is an array of [suit, top_rank] pairs; e.g. [[Suit.HEARTS, 3]].
func _board_with(top_card: CardModel, home_setup: Array = []) -> BoardModel:
	var b = BoardModel.new()
	b.tableau_push(0, top_card)
	for entry in home_setup:
		var suit: int = entry[0]
		var top_rank: int = entry[1]
		var idx := _next_free_home(b)
		for r in range(CardModel.RANK_ACE, top_rank + 1):
			b.home_push(idx, _card(suit, r))
	return b


func _next_free_home(b: BoardModel) -> int:
	for i in range(BoardModel.HOME_COUNT):
		if b.home_is_empty(i):
			return i
	return -1


# ---- find_one: positive cases ----

func test_ace_on_tableau_top_is_always_safe():
	var b = _board_with(_card(CardModel.Suit.SPADES, 1))
	var spec = SafeAutoSendModel.find_one(b)
	assert_false(spec.is_empty(), "Ace must be safe-sendable")
	assert_eq(spec.from.zone, BoardModel.Zone.TABLEAU)
	assert_eq(spec.from.index, 0)
	assert_eq(spec.to.zone, BoardModel.Zone.HOME)


func test_two_is_safe_when_ace_on_home():
	# Spec rule: rank 2 always safe (no tableau card legally stacks on a 2 in
	# a way that requires it back). Implementation treats rank<=2 as safe
	# unconditionally; here we also have the matching ace already home.
	var b = _board_with(
		_card(CardModel.Suit.SPADES, 2),
		[[CardModel.Suit.SPADES, 1]],
	)
	var spec = SafeAutoSendModel.find_one(b)
	assert_false(spec.is_empty())
	assert_eq(spec.card.rank, 2)


func test_two_is_safe_even_without_aces_on_home():
	# Rank 2 is unconditionally safe by the implementation rule (rank<=2).
	# In a real game it can only legally land on home if its own Ace is there,
	# so add it; the safety rule itself doesn't depend on opposite aces.
	var b = _board_with(
		_card(CardModel.Suit.HEARTS, 2),
		[[CardModel.Suit.HEARTS, 1]],
	)
	var spec = SafeAutoSendModel.find_one(b)
	assert_false(spec.is_empty())


func test_three_is_safe_when_both_opposite_color_twos_are_home():
	# Black 3 (spades) needs both red 2s (hearts, diamonds) on home.
	var b = _board_with(
		_card(CardModel.Suit.SPADES, 3),
		[
			[CardModel.Suit.SPADES, 2],
			[CardModel.Suit.HEARTS, 2],
			[CardModel.Suit.DIAMONDS, 2],
		],
	)
	var spec = SafeAutoSendModel.find_one(b)
	assert_false(spec.is_empty())
	assert_eq(spec.card.rank, 3)
	assert_eq(spec.card.suit, CardModel.Suit.SPADES)


func test_red_three_is_safe_when_both_black_twos_are_home():
	var b = _board_with(
		_card(CardModel.Suit.HEARTS, 3),
		[
			[CardModel.Suit.HEARTS, 2],
			[CardModel.Suit.SPADES, 2],
			[CardModel.Suit.CLUBS, 2],
		],
	)
	var spec = SafeAutoSendModel.find_one(b)
	assert_false(spec.is_empty())


# ---- find_one: negative cases ----

func test_three_is_not_safe_if_only_one_opposite_two_is_home():
	# Spades 3 needs both red 2s. Only hearts 2 home → not safe.
	var b = _board_with(
		_card(CardModel.Suit.SPADES, 3),
		[
			[CardModel.Suit.SPADES, 2],
			[CardModel.Suit.HEARTS, 2],
		],
	)
	var spec = SafeAutoSendModel.find_one(b)
	assert_true(spec.is_empty(), "Missing diamonds 2 — must hold spades 3")


func test_card_with_no_home_target_is_not_sent():
	# Spades 5 with empty homes → cannot legally go home, so no spec returned.
	var b = _board_with(_card(CardModel.Suit.SPADES, 5))
	var spec = SafeAutoSendModel.find_one(b)
	assert_true(spec.is_empty())


func test_buried_card_is_not_eligible():
	# Only the top card of each tableau matters.
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 1))  # Ace at bottom
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 9))  # blocking
	var spec = SafeAutoSendModel.find_one(b)
	assert_true(spec.is_empty(), "Top of column is non-ace and unrelated to home")


func test_freecell_ace_is_safe():
	var b = BoardModel.new()
	b.free_set(2, _card(CardModel.Suit.CLUBS, 1))
	var spec = SafeAutoSendModel.find_one(b)
	assert_false(spec.is_empty())
	assert_eq(spec.from.zone, BoardModel.Zone.FREE)
	assert_eq(spec.from.index, 2)


func test_empty_board_yields_nothing():
	var b = BoardModel.new()
	var spec = SafeAutoSendModel.find_one(b)
	assert_true(spec.is_empty())


# ---- Boundary: rank 4 needs both rank-3 opposites ----

func test_four_safety_chain():
	# Black 4 (clubs) needs red 3s. Set up homes: spades→3, hearts→3, diamonds→3.
	var b = _board_with(
		_card(CardModel.Suit.CLUBS, 4),
		[
			[CardModel.Suit.CLUBS, 3],
			[CardModel.Suit.HEARTS, 3],
			[CardModel.Suit.DIAMONDS, 3],
		],
	)
	var spec = SafeAutoSendModel.find_one(b)
	assert_false(spec.is_empty())


func test_four_unsafe_if_one_opposite_three_missing():
	var b = _board_with(
		_card(CardModel.Suit.CLUBS, 4),
		[
			[CardModel.Suit.CLUBS, 3],
			[CardModel.Suit.HEARTS, 3],
			# diamonds 3 missing
		],
	)
	var spec = SafeAutoSendModel.find_one(b)
	assert_true(spec.is_empty())
