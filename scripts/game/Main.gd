extends Control

const STARTING_SEED := 42

var _game: GameModel
var _initializing: bool = false
@onready var _card_manager: CardManager = $CardManager


func _ready() -> void:
	_game = GameModel.new()
	_game.new_game(STARTING_SEED)
	# Wait one frame so CardManager has finished its own _ready (preloads assets).
	call_deferred("_populate_initial_board")


func _populate_initial_board() -> void:
	_initializing = true
	var board := _game.board()
	var tableau_root: Node = $CardManager/Tableau
	for col in range(BoardModel.TABLEAU_COUNT):
		var pile: Pile = tableau_root.get_node("Tableau%d" % col)
		var stack := board.tableau_column(col)
		for card in stack:
			var c := _card_manager.card_factory.create_card(card.image_filename().get_basename(), pile)
			if c != null:
				_attach_card_listeners(c)
	_initializing = false


func _attach_card_listeners(card: Card) -> void:
	if not card.gui_input.is_connected(_on_card_gui_input):
		card.gui_input.connect(_on_card_gui_input.bind(card))


func _on_card_gui_input(event: InputEvent, card: Card) -> void:
	if _initializing:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT:
			_handle_double_click(card)


func _handle_double_click(card: Card) -> void:
	var from := _resolve_source_zone(card)
	if from == null:
		return
	# Try moving the card programmatically via a destination pile to keep
	# addon state consistent with our pure layer.
	# Try home cells first, then free cells.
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
	if cards.is_empty():
		return false
	var from := _resolve_source_zone(cards[0])
	if from == null:
		return false
	var to := ZoneRefModel.tableau(view.column_index)
	if cards.size() == 1:
		return RuleJudgeModel.is_legal_single(_game.board(), from, to)
	# Multi-card: source must be tableau, run must be a valid descending run,
	# and capacity must permit it.
	if from.zone != BoardModel.Zone.TABLEAU:
		return false
	return CapacityModel.is_legal_multi_tableau(_game.board(), from.index, to, cards.size())


func can_drop_on_free(view: FreeCellView, cards: Array) -> bool:
	if _initializing:
		return true
	if cards.size() != 1:
		return false
	var from := _resolve_source_zone(cards[0])
	if from == null:
		return false
	return RuleJudgeModel.is_legal_single(_game.board(), from, ZoneRefModel.freecell(view.cell_index))


func can_drop_on_home(view: HomeCellView, cards: Array) -> bool:
	if _initializing:
		return true
	if cards.size() != 1:
		return false
	var from := _resolve_source_zone(cards[0])
	if from == null:
		return false
	return RuleJudgeModel.is_legal_single(_game.board(), from, ZoneRefModel.home(view.cell_index))


# Called by pile views after their move_cards completes successfully.
# Updates the pure-layer board to mirror what just happened in the addon view.
#
# `sources` is the list of source containers (one per card, in the same order
# as `cards`); `dest` is the destination pile view; `cards` are the cards.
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
		return
	# Multi-card: all sources must be the same tableau column.
	if dest_zone.zone != BoardModel.Zone.TABLEAU:
		return
	var first_src = sources[0]
	if not (first_src is TableauPileView):
		return
	var from_col: int = (first_src as TableauPileView).column_index
	_game.try_move_multi(from_col, dest_zone, cards.size())


# Translates a card's current Godot-side container into a ZoneRef on the pure board.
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


func _home_pile_view(idx: int) -> Pile:
	return $CardManager/HomeCells.get_node("Home%d" % idx) as Pile


func _free_pile_view(idx: int) -> Pile:
	return $CardManager/FreeCells.get_node("Free%d" % idx) as Pile
