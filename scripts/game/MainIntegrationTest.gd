extends "res://addons/gut/test.gd"


const MAIN_SCENE := preload("res://scenes/Main.tscn")
const CARD_SCENE := preload("res://addons/card-framework/card.tscn")


func _spawn_main():
	var main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	return main


func _make_card_with(suit: String, rank: int, container) -> Card:
	var c: Card = CARD_SCENE.instantiate()
	c.card_info = {"suit": suit, "rank": rank}
	c.card_container = container
	return c


# ---- can_drop_on_* mirrors pure layer ----

func test_can_drop_on_tableau_uses_pure_judge():
	var main = await _spawn_main()
	# Replace pure-layer board with a controlled scenario:
	# col 0: heart 7 (top). Dragging spade 6 from somewhere → legal on col 0.
	main._game._board = BoardModel.new()
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.HEARTS, 7))
	main._game._board.tableau_push(1, CardModel.new(CardModel.Suit.SPADES, 6))

	var dest: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	var src_pile: TableauPileView = main.get_node("CardManager/Tableau/Tableau1")
	var card_view = _make_card_with("spades", 6, src_pile)
	var ok = main.can_drop_on_tableau(dest, [card_view])
	assert_true(ok, "Spade 6 onto heart 7 should be legal")

	# Now try a same-color drop: club 6 onto spade 7.
	main._game._board.tableau_pop(0)  # remove heart 7
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.SPADES, 7))
	var bad_card = _make_card_with("clubs", 6, src_pile)
	assert_false(main.can_drop_on_tableau(dest, [bad_card]),
		"Club 6 onto spade 7 (same color) should be illegal")

	card_view.queue_free()
	bad_card.queue_free()
	main.queue_free()


func test_can_drop_on_free_only_when_empty():
	var main = await _spawn_main()
	main._game._board = BoardModel.new()
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.HEARTS, 9))

	var src_pile: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	var card_view = _make_card_with("hearts", 9, src_pile)
	var free0: FreeCellView = main.get_node("CardManager/FreeCells/Free0")
	assert_true(main.can_drop_on_free(free0, [card_view]))

	# Occupy free 0 and try again.
	main._game._board.free_set(0, CardModel.new(CardModel.Suit.SPADES, 13))
	assert_false(main.can_drop_on_free(free0, [card_view]))

	card_view.queue_free()
	main.queue_free()


func test_can_drop_on_home_requires_legal_ascent():
	var main = await _spawn_main()
	main._game._board = BoardModel.new()
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.SPADES, 1))

	var src_pile: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	var ace = _make_card_with("spades", 1, src_pile)
	var home0: HomeCellView = main.get_node("CardManager/HomeCells/Home0")
	assert_true(main.can_drop_on_home(home0, [ace]),
		"Ace on empty home cell should be legal")

	# A 2 cannot start a home cell.
	var two = _make_card_with("spades", 2, src_pile)
	main._game._board.tableau_pop(0)
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.SPADES, 2))
	assert_false(main.can_drop_on_home(home0, [two]),
		"2 on empty home cell should be illegal")

	ace.queue_free()
	two.queue_free()
	main.queue_free()


# ---- Multi-card drag ----

func test_can_drop_multi_tableau_when_capacity_allows():
	var main = await _spawn_main()
	main._game._board = BoardModel.new()
	# col 0: spade5, heart4, club3 (valid run of 3)
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.SPADES, 5))
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.HEARTS, 4))
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.CLUBS, 3))
	# col 1 dest: heart6 (accepts spade5)
	main._game._board.tableau_push(1, CardModel.new(CardModel.Suit.HEARTS, 6))

	var src: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	var dest: TableauPileView = main.get_node("CardManager/Tableau/Tableau1")
	var c5 = _make_card_with("spades", 5, src)
	var c4 = _make_card_with("hearts", 4, src)
	var c3 = _make_card_with("clubs", 3, src)
	assert_true(main.can_drop_on_tableau(dest, [c5, c4, c3]),
		"3-card run should be droppable when capacity allows")

	c5.queue_free()
	c4.queue_free()
	c3.queue_free()
	main.queue_free()


# ---- on_cards_moved syncs pure layer ----

func test_on_cards_moved_single_updates_pure_layer():
	var main = await _spawn_main()
	main._game._board = BoardModel.new()
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.SPADES, 5))

	var src: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	var dest: FreeCellView = main.get_node("CardManager/FreeCells/Free0")
	var card_view = _make_card_with("spades", 5, dest)  # already at dest after addon move

	main.on_cards_moved([src], dest, [card_view])

	assert_true(main._game.board().tableau_is_empty(0), "Source column should be empty in pure layer")
	assert_false(main._game.board().free_is_empty(0), "Free cell 0 should be occupied in pure layer")

	card_view.queue_free()
	main.queue_free()


func test_on_cards_moved_multi_uses_multi_apply():
	var main = await _spawn_main()
	main._game._board = BoardModel.new()
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.SPADES, 5))
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.HEARTS, 4))
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.CLUBS, 3))
	main._game._board.tableau_push(1, CardModel.new(CardModel.Suit.HEARTS, 6))

	var src: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	var dest: TableauPileView = main.get_node("CardManager/Tableau/Tableau1")
	var c5 = _make_card_with("spades", 5, dest)
	var c4 = _make_card_with("hearts", 4, dest)
	var c3 = _make_card_with("clubs", 3, dest)

	main.on_cards_moved([src, src, src], dest, [c5, c4, c3])

	assert_true(main._game.board().tableau_is_empty(0))
	assert_eq(main._game.board().tableau_size(1), 4, "Heart 6 + 3 moved cards = 4")

	c5.queue_free()
	c4.queue_free()
	c3.queue_free()
	main.queue_free()


# ---- Double-click ----

func test_double_click_sends_ace_home():
	var main = await _spawn_main()
	main._game._board = BoardModel.new()
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.SPADES, 1))

	# Spawn a real card in the tableau pile via the factory so card.card_container
	# is wired correctly and gui_input events propagate naturally.
	var src: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	# Bypass factory & directly build a Card mimicking what the factory would do.
	var ace_view = _make_card_with("spades", 1, src)
	src._held_cards.append(ace_view)
	src.add_child(ace_view)

	main._handle_double_click(ace_view)
	# After the synchronous move_cards path: pure layer should reflect the ace
	# in some home cell, tableau 0 should be empty.
	assert_true(main._game.board().tableau_is_empty(0))
	var home_filled := false
	for i in range(BoardModel.HOME_COUNT):
		if not main._game.board().home_is_empty(i):
			home_filled = true
			break
	assert_true(home_filled)

	main.queue_free()


# ---- Multi-move preserves bottom-to-top order at destination ----

# Regression for: when dragging the bottom of a 2-card run (e.g. dragging the 3
# in a [3, 2] sequence) the destination pile must end up with [3, 2] (3 at the
# bottom, 2 on top), not the reversed [2, 3].
func test_multi_move_preserves_stack_order_at_destination():
	var main = await _spawn_main()
	main._game._board = BoardModel.new()
	# Source col 0: spade3, heart2 — valid 2-card run with spade3 at bottom.
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.SPADES, 3))
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.HEARTS, 2))
	# Dest col 1: heart4 — accepts spade3.
	main._game._board.tableau_push(1, CardModel.new(CardModel.Suit.HEARTS, 4))

	var src: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	var dest: TableauPileView = main.get_node("CardManager/Tableau/Tableau1")
	# _spawn_main triggers a real deal that populates every tableau pile; clear
	# the two we care about so we can stage exactly the scenario under test.
	src.clear_cards()
	dest.clear_cards()
	await get_tree().process_frame

	# Stage Card nodes directly (bypassing the factory, which calls
	# _card_can_be_added before card_container is set and would be rejected by
	# can_drop_on_tableau in this controlled scenario).
	var s3 := _make_card_with("spades", 3, src)
	var h2 := _make_card_with("hearts", 2, src)
	var h4 := _make_card_with("hearts", 4, dest)
	src._held_cards.append(s3)
	src._held_cards.append(h2)
	src.get_node("Cards").add_child(s3)
	src.get_node("Cards").add_child(h2)
	dest._held_cards.append(h4)
	dest.get_node("Cards").add_child(h4)

	# Hand the run to the destination in BOTTOM-to-TOP order, mirroring what
	# TableauPileView.hold_card produces during a real drag.
	var ok := dest.move_cards([s3, h2])
	assert_true(ok, "Multi-move should succeed under capacity")

	# Visual order: dest._held_cards bottom→top should be [heart4, spade3, heart2].
	assert_eq(dest._held_cards.size(), 3)
	assert_eq(int(dest._held_cards[0].card_info.get("rank", 0)), 4,
		"heart 4 stays at the bottom of dest")
	assert_eq(int(dest._held_cards[1].card_info.get("rank", 0)), 3,
		"spade 3 lands ON TOP of heart 4")
	assert_eq(int(dest._held_cards[2].card_info.get("rank", 0)), 2,
		"heart 2 stays on top of spade 3")
	# And the pure layer should also reflect it.
	assert_eq(main._game.board().tableau_size(1), 3)

	main.queue_free()


# ---- Multi-card hold puts every card in the run into HOLDING state ----

# When the user grabs the bottom of a valid run, every card in the run must
# transition to HOLDING so each one independently follows the cursor (instead
# of only the pressed card moving).
func test_hold_run_transitions_all_cards_to_holding_state():
	var main = await _spawn_main()
	var src: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	src.clear_cards()
	await get_tree().process_frame

	var s5 := _make_card_with("spades", 5, src)
	var h4 := _make_card_with("hearts", 4, src)
	var c3 := _make_card_with("clubs", 3, src)
	for c in [s5, h4, c3]:
		src._held_cards.append(c)
		src.get_node("Cards").add_child(c)
	await get_tree().process_frame

	# Simulate the real input flow: pressing s5 enters it into HOLDING first
	# (which is what causes Card._enter_state to call container.hold_card).
	s5.change_state(DraggableObject.DraggableState.HOLDING)

	assert_eq(src._holding_cards.size(), 3, "All 3 cards in the run should be held")
	for c in [s5, h4, c3]:
		assert_eq(c.current_state, DraggableObject.DraggableState.HOLDING,
			"Each card in the held run should be in HOLDING state")

	main.queue_free()


# ---- Undo physically returns the moved card to its source pile ----

# Regression for: pure-layer undo worked but the visual card never moved back,
# because can_drop_on_* still validated against the post-undo pure state and
# rejected the inverse move.
func test_undo_returns_card_to_source_pile_visually():
	var main = await _spawn_main()
	# Stage a tableau-to-freecell move that won't trigger safe-auto-send on
	# undo: a lone spade 5 (A/2 are unconditional, but 5 needs both red 4s on
	# home which we don't set up here).
	main._game._board = BoardModel.new()
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.SPADES, 5))
	var src: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	var free0: FreeCellView = main.get_node("CardManager/FreeCells/Free0")
	# Clear all visual piles to match the controlled board state.
	for col in range(BoardModel.TABLEAU_COUNT):
		(main.get_node("CardManager/Tableau/Tableau%d" % col) as Pile).clear_cards()
	for i in range(BoardModel.HOME_COUNT):
		(main.get_node("CardManager/HomeCells/Home%d" % i) as Pile).clear_cards()
	for i in range(BoardModel.FREE_COUNT):
		(main.get_node("CardManager/FreeCells/Free%d" % i) as Pile).clear_cards()
	await get_tree().process_frame

	var s5 := _make_card_with("spades", 5, src)
	src._held_cards.append(s5)
	src.get_node("Cards").add_child(s5)
	await get_tree().process_frame

	main._handle_double_click(s5)
	await get_tree().process_frame
	# Sanity: s5 is now visually on free0.
	assert_true(free0._held_cards.has(s5), "Pre-undo: s5 should be on free cell 0")
	assert_false(src._held_cards.has(s5), "Pre-undo: src should be empty")

	main._on_undo()
	await get_tree().process_frame

	assert_true(src._held_cards.has(s5),
		"After undo: s5 must be back on source tableau visually")
	assert_false(free0._held_cards.has(s5),
		"After undo: free cell must no longer hold s5 visually")
	assert_eq(s5.card_container, src,
		"After undo: s5.card_container should point back at the source pile")

	main.queue_free()


# ---- Undo applies only to affected cards, not a full re-render ----

# Regression for: Undo used to call _render_board() which freed every Card and
# spawned new ones, producing a "restart"-style motion on every card. The fix
# applies just the inverse moves to the existing nodes. Verify by checking
# that Card node identities are preserved across an undo.
func test_undo_preserves_unrelated_card_nodes():
	var main = await _spawn_main()
	# Snapshot every Card node currently on the board.
	var before: Array = []
	for col in range(BoardModel.TABLEAU_COUNT):
		var pile: TableauPileView = main.get_node("CardManager/Tableau/Tableau%d" % col)
		for c in pile._held_cards:
			before.append(c)

	# Make a real legal move so there's something to undo. Use double-click on
	# whichever tableau-top is an Ace (deal is deterministic via STARTING_SEED).
	# To keep the test robust to seed changes, just synthesize a single move
	# in the model and a corresponding visual move.
	# Find any tableau column whose top card is movable to a freecell (always
	# true since freecells start empty).
	var src_col := 0
	var src_pile: TableauPileView = main.get_node("CardManager/Tableau/Tableau%d" % src_col)
	var top_card: Card = src_pile._held_cards.back()
	main._handle_double_click(top_card)
	await get_tree().process_frame
	# At least one move should have been recorded.
	assert_true(main._game.can_undo(), "Move must have been recorded for undo to be testable")

	# Now undo.
	main._on_undo()
	await get_tree().process_frame

	# All previously-existing Card nodes must still exist (not freed and
	# re-spawned by a full re-render).
	for c in before:
		assert_true(is_instance_valid(c),
			"Card nodes should survive an undo without being re-created")

	main.queue_free()


func test_double_click_falls_back_to_freecell():
	var main = await _spawn_main()
	main._game._board = BoardModel.new()
	# A 9 with no aces → cannot go home.
	main._game._board.tableau_push(0, CardModel.new(CardModel.Suit.HEARTS, 9))
	var src: TableauPileView = main.get_node("CardManager/Tableau/Tableau0")
	var nine_view = _make_card_with("hearts", 9, src)
	src._held_cards.append(nine_view)
	src.add_child(nine_view)

	main._handle_double_click(nine_view)
	assert_true(main._game.board().tableau_is_empty(0))
	var free_filled := false
	for i in range(BoardModel.FREE_COUNT):
		if not main._game.board().free_is_empty(i):
			free_filled = true
			break
	assert_true(free_filled)

	main.queue_free()
