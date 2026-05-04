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
			_card_manager.card_factory.create_card(card.image_filename().get_basename(), pile)
	_initializing = false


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
	# For multi-card drags we'd need capacity-aware logic; Step 12 handles that.
	if cards.size() == 1:
		return RuleJudgeModel.is_legal_single(_game.board(), from, to)
	return false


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


# Translates a card's current Godot-side container into a ZoneRef on the pure board.
func _resolve_source_zone(card: Card) -> ZoneRefModel:
	var container = card.card_container
	if container is TableauPileView:
		return ZoneRefModel.tableau((container as TableauPileView).column_index)
	if container is FreeCellView:
		return ZoneRefModel.freecell((container as FreeCellView).cell_index)
	if container is HomeCellView:
		return ZoneRefModel.home((container as HomeCellView).cell_index)
	return null
