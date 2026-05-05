extends Control

const STARTING_SEED := 42

var _game: GameModel
var _initializing: bool = false
@onready var _card_manager: CardManager = $CardManager


func _ready() -> void:
	_game = GameModel.new()
	_game.new_game(STARTING_SEED)
	# Wait one frame so CardManager has finished its own _ready (preloads assets).
	call_deferred("_render_board")


# Re-renders the entire board view from the pure-layer board state.
# Clears all addon piles and recreates Card nodes via the factory.
func _render_board() -> void:
	_initializing = true

	for col in range(BoardModel.TABLEAU_COUNT):
		_tableau_pile(col).clear_cards()
	for i in range(BoardModel.FREE_COUNT):
		_free_pile_view(i).clear_cards()
	for i in range(BoardModel.HOME_COUNT):
		_home_pile_view(i).clear_cards()

	var board := _game.board()
	for col in range(BoardModel.TABLEAU_COUNT):
		var stack := board.tableau_column(col)
		for card in stack:
			var c := _card_manager.card_factory.create_card(card.image_filename().get_basename(), _tableau_pile(col))
			if c != null:
				_attach_card_listeners(c)
	for i in range(BoardModel.FREE_COUNT):
		if not board.free_is_empty(i):
			var card := board.free_get(i)
			var c := _card_manager.card_factory.create_card(card.image_filename().get_basename(), _free_pile_view(i))
			if c != null:
				_attach_card_listeners(c)
	for i in range(BoardModel.HOME_COUNT):
		# BoardModel exposes only home_top/home_pop, so emulate bottom-to-top
		# iteration by popping from a clone.
		var clone_board := board.clone()
		var stack: Array = []
		while not clone_board.home_is_empty(i):
			stack.append(clone_board.home_pop(i))
		stack.reverse()
		for card in stack:
			var c := _card_manager.card_factory.create_card(card.image_filename().get_basename(), _home_pile_view(i))
			if c != null:
				_attach_card_listeners(c)

	_initializing = false


func _attach_card_listeners(card: Card) -> void:
	if not card.gui_input.is_connected(_on_card_gui_input):
		card.gui_input.connect(_on_card_gui_input.bind(card))


func _on_card_gui_input(event: InputEvent, card: Card) -> void:
	if _initializing or _game.is_won():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT:
			_handle_double_click(card)


func _handle_double_click(card: Card) -> void:
	var from := _resolve_source_zone(card)
	if from == null:
		return
	for i in range(BoardModel.HOME_COUNT):
		var to := ZoneRefModel.home(i)
		if RuleJudgeModel.is_legal_single(_game.board(), from, to):
			_send_card_to_pile(card, _home_pile_view(i))
			return
	if from.zone == BoardModel.Zone.TABLEAU:
		for i in range(BoardModel.FREE_COUNT):
			if _game.board().free_is_empty(i):
				_send_card_to_pile(card, _free_pile_view(i))
				return


func _send_card_to_pile(card: Card, dest_pile: Pile) -> void:
	dest_pile.move_cards([card])


# ---- Drop validation hooks called by pile views ----

func can_drop_on_tableau(view: TableauPileView, cards: Array) -> bool:
	if _initializing:
		return true
	if _game.is_won():
		return false
	if cards.is_empty():
		return false
	var from := _resolve_source_zone(cards[0])
	if from == null:
		return false
	var to := ZoneRefModel.tableau(view.column_index)
	if cards.size() == 1:
		return RuleJudgeModel.is_legal_single(_game.board(), from, to)
	if from.zone != BoardModel.Zone.TABLEAU:
		return false
	return CapacityModel.is_legal_multi_tableau(_game.board(), from.index, to, cards.size())


func can_drop_on_free(view: FreeCellView, cards: Array) -> bool:
	if _initializing:
		return true
	if _game.is_won():
		return false
	if cards.size() != 1:
		return false
	var from := _resolve_source_zone(cards[0])
	if from == null:
		return false
	return RuleJudgeModel.is_legal_single(_game.board(), from, ZoneRefModel.freecell(view.cell_index))


func can_drop_on_home(view: HomeCellView, cards: Array) -> bool:
	if _initializing:
		return true
	if _game.is_won():
		return false
	if cards.size() != 1:
		return false
	var from := _resolve_source_zone(cards[0])
	if from == null:
		return false
	return RuleJudgeModel.is_legal_single(_game.board(), from, ZoneRefModel.home(view.cell_index))


func on_cards_moved(sources: Array, dest, cards: Array) -> void:
	if _initializing or cards.is_empty():
		return
	var dest_zone := _zone_of_view(dest)
	if dest_zone == null:
		return
	if cards.size() == 1:
		var from := _zone_of_view(sources[0])
		if from == null:
			return
		_game.try_move_single(from, dest_zone)
	else:
		if dest_zone.zone != BoardModel.Zone.TABLEAU:
			return
		var first_src = sources[0]
		if not (first_src is TableauPileView):
			return
		var from_col: int = (first_src as TableauPileView).column_index
		_game.try_move_multi(from_col, dest_zone, cards.size())


# ---- Helpers ----

func _resolve_source_zone(card: Card) -> ZoneRefModel:
	return _zone_of_view(card.card_container)


func _zone_of_view(view) -> ZoneRefModel:
	if view is TableauPileView:
		return ZoneRefModel.tableau((view as TableauPileView).column_index)
	if view is FreeCellView:
		return ZoneRefModel.freecell((view as FreeCellView).cell_index)
	if view is HomeCellView:
		return ZoneRefModel.home((view as HomeCellView).cell_index)
	return null


func _tableau_pile(col: int) -> Pile:
	return $CardManager/Tableau.get_node("Tableau%d" % col) as Pile


func _home_pile_view(idx: int) -> Pile:
	return $CardManager/HomeCells.get_node("Home%d" % idx) as Pile


func _free_pile_view(idx: int) -> Pile:
	return $CardManager/FreeCells.get_node("Free%d" % idx) as Pile
