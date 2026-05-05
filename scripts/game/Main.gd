extends Control

const STARTING_SEED := 42

var _game: GameModel
var _initializing: bool = false
@onready var _card_manager: CardManager = $CardManager


func _ready() -> void:
	randomize()
	var cumulative := StatsStore.load_stats()
	_game = GameModel.new(cumulative)
	_game.new_game(STARTING_SEED)
	# Wait one frame so CardManager has finished its own _ready (preloads assets).
	call_deferred("_after_ready")


func _after_ready() -> void:
	_render_board()
	_connect_buttons()
	_post_action()
	_hide_win_dialog()


func _process(delta: float) -> void:
	if _game == null:
		return
	var was_running := _game.session_stats().is_running()
	_game.tick(delta)
	if was_running:
		_update_stats_label()


func _connect_buttons() -> void:
	_connect(_undo_button(), _on_undo)
	_connect(_redo_button(), _on_redo)
	_connect(_new_game_button(), _on_new_game)
	_connect(_restart_button(), _on_restart)
	_connect(_auto_complete_button(), _on_auto_complete)
	_connect(get_node_or_null("UI/WinDialog/Panel/Button"), _on_new_game)


func _connect(btn: BaseButton, handler: Callable) -> void:
	if btn != null and not btn.pressed.is_connected(handler):
		btn.pressed.connect(handler)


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
	_post_action()


# ---- Button handlers ----

func _on_undo() -> void:
	if not _game.can_undo():
		return
	_game.undo()
	_render_board()
	_post_action()


func _on_redo() -> void:
	if not _game.can_redo():
		return
	_game.redo()
	_render_board()
	_post_action()


func _on_new_game() -> void:
	_game.new_game(randi())
	_render_board()
	_hide_win_dialog()
	_post_action()
	_persist_stats()


func _on_restart() -> void:
	_game.restart()
	_render_board()
	_hide_win_dialog()
	_post_action()
	_persist_stats()


func _on_auto_complete() -> void:
	if _game.is_won():
		return
	if _game.auto_complete_plan().is_empty():
		return
	_game.apply_auto_complete()
	_render_board()
	_post_action()


# Called after any action that may have changed game state.
func _post_action() -> void:
	var sent := _game.auto_send_safe_until_done()
	if sent > 0:
		_render_board()
	_update_button_states()
	_update_stats_label()
	if _game.is_won():
		_show_win_dialog()
		_persist_stats()


func _update_button_states() -> void:
	var undo_btn := _undo_button()
	var redo_btn := _redo_button()
	var auto_btn := _auto_complete_button()
	if undo_btn != null:
		undo_btn.disabled = not _game.can_undo()
	if redo_btn != null:
		redo_btn.disabled = not _game.can_redo()
	if auto_btn != null:
		auto_btn.disabled = _game.is_won() or _game.auto_complete_plan().is_empty()


func _update_stats_label() -> void:
	var label := get_node_or_null("UI/StatsLabel") as Label
	if label == null:
		return
	label.text = "Time %s | Moves %d | Win rate %s" % [
		_game.session_stats().format_elapsed(),
		_game.session_stats().moves,
		_game.cumulative_stats().format_win_rate(),
	]


func _show_win_dialog() -> void:
	var dialog := get_node_or_null("UI/WinDialog")
	if dialog == null:
		return
	dialog.visible = true
	var label := get_node_or_null("UI/WinDialog/Panel/Label") as Label
	if label != null:
		label.text = "Congratulations!\nTime: %s   Moves: %d" % [
			_game.session_stats().format_elapsed(),
			_game.session_stats().moves,
		]


func _hide_win_dialog() -> void:
	var dialog := get_node_or_null("UI/WinDialog")
	if dialog != null:
		dialog.visible = false


func _persist_stats() -> void:
	StatsStore.save_stats(_game.cumulative_stats())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if _game != null:
			_persist_stats()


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


func _undo_button() -> BaseButton:
	return get_node_or_null("UI/Buttons/UndoButton") as BaseButton


func _redo_button() -> BaseButton:
	return get_node_or_null("UI/Buttons/RedoButton") as BaseButton


func _new_game_button() -> BaseButton:
	return get_node_or_null("UI/Buttons/NewGameButton") as BaseButton


func _restart_button() -> BaseButton:
	return get_node_or_null("UI/Buttons/RestartButton") as BaseButton


func _auto_complete_button() -> BaseButton:
	return get_node_or_null("UI/Buttons/AutoCompleteButton") as BaseButton
