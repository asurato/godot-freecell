extends "res://addons/gut/test.gd"


func _card(suit: int, rank: int) -> CardModel:
	return CardModel.new(suit, rank)


func test_apply_tableau_to_tableau():
	var b = BoardModel.new()
	var c = _card(CardModel.Suit.SPADES, 5)
	b.tableau_push(0, c)
	var move = MoverModel.apply_single(b, ZoneRefModel.tableau(0), ZoneRefModel.tableau(1))
	assert_true(b.tableau_is_empty(0))
	assert_true(b.tableau_top(1).equals(c))
	assert_true(move.card.equals(c))
	assert_eq(move.from.zone, BoardModel.Zone.TABLEAU)
	assert_eq(move.to.zone, BoardModel.Zone.TABLEAU)


func test_apply_tableau_to_free():
	var b = BoardModel.new()
	var c = _card(CardModel.Suit.HEARTS, 8)
	b.tableau_push(2, c)
	MoverModel.apply_single(b, ZoneRefModel.tableau(2), ZoneRefModel.freecell(1))
	assert_true(b.tableau_is_empty(2))
	assert_true(b.free_get(1).equals(c))


func test_apply_free_to_tableau():
	var b = BoardModel.new()
	var c = _card(CardModel.Suit.CLUBS, 3)
	b.free_set(0, c)
	MoverModel.apply_single(b, ZoneRefModel.freecell(0), ZoneRefModel.tableau(5))
	assert_true(b.free_is_empty(0))
	assert_true(b.tableau_top(5).equals(c))


func test_apply_to_home():
	var b = BoardModel.new()
	var ace = _card(CardModel.Suit.SPADES, 1)
	b.tableau_push(0, ace)
	MoverModel.apply_single(b, ZoneRefModel.tableau(0), ZoneRefModel.home(0))
	assert_true(b.tableau_is_empty(0))
	assert_true(b.home_top(0).equals(ace))


func test_revert_round_trip():
	var b = BoardModel.new()
	var c = _card(CardModel.Suit.DIAMONDS, 9)
	b.tableau_push(3, c)
	var snapshot = b.clone()

	var move = MoverModel.apply_single(b, ZoneRefModel.tableau(3), ZoneRefModel.freecell(0))
	assert_false(b.equals(snapshot))

	MoverModel.revert_single(b, move)
	assert_true(b.equals(snapshot))


func test_revert_after_home_move():
	var b = BoardModel.new()
	var ace = _card(CardModel.Suit.HEARTS, 1)
	b.tableau_push(2, ace)
	var snapshot = b.clone()

	var move = MoverModel.apply_single(b, ZoneRefModel.tableau(2), ZoneRefModel.home(1))
	MoverModel.revert_single(b, move)
	assert_true(b.equals(snapshot))
