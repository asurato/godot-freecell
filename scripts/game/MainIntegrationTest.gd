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
