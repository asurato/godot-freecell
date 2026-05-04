extends "res://addons/gut/test.gd"


const MAIN_SCENE := preload("res://scenes/Main.tscn")


# Smoke test: instantiate the main scene and let it run a frame, then verify
# that all 52 cards have been laid out across the 8 tableau columns.
func test_initial_deal_lays_out_all_52_cards():
	var main = MAIN_SCENE.instantiate()
	add_child(main)
	# Two frames: one for CardManager._ready (preload), one for Main's
	# call_deferred("_populate_initial_board").
	await get_tree().process_frame
	await get_tree().process_frame

	var total := 0
	var tableau_root: Node = main.get_node("CardManager/Tableau")
	for col in range(BoardModel.TABLEAU_COUNT):
		var pile: Pile = tableau_root.get_node("Tableau%d" % col)
		total += pile.get_card_count()

	assert_eq(total, 52, "All 52 cards should be in tableau piles after initial deal")

	# Free cells and home cells should be empty.
	var free_root: Node = main.get_node("CardManager/FreeCells")
	for i in range(BoardModel.FREE_COUNT):
		var pile: Pile = free_root.get_node("Free%d" % i)
		assert_eq(pile.get_card_count(), 0)

	var home_root: Node = main.get_node("CardManager/HomeCells")
	for i in range(BoardModel.HOME_COUNT):
		var pile: Pile = home_root.get_node("Home%d" % i)
		assert_eq(pile.get_card_count(), 0)

	main.queue_free()


func test_pure_layer_matches_initial_view():
	var main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	# The pure-layer board must match what was rendered.
	var board: BoardModel = main._game.board()
	var tableau_root: Node = main.get_node("CardManager/Tableau")
	for col in range(BoardModel.TABLEAU_COUNT):
		var pile: Pile = tableau_root.get_node("Tableau%d" % col)
		assert_eq(pile.get_card_count(), board.tableau_size(col),
			"Tableau %d view-vs-pure-layer card count mismatch" % col)

	main.queue_free()
