## ゲームのトップレベルコントローラ。
## - Game(ロジック) と FreecellPile(UI) を仲介する
## - New / Restart ボタンを配線する
## - ダブルクリック検出を行う
extends Control

const _DOUBLE_CLICK_THRESHOLD_MS := 350
const _CUMULATIVE_SAVE_PATH := "user://cumulative_stats.tres"

@export var card_manager_path: NodePath
@export var tableau_paths: Array[NodePath] = []
@export var free_paths: Array[NodePath] = []
@export var home_paths: Array[NodePath] = []
@export var new_button_path: NodePath
@export var restart_button_path: NodePath
@export var undo_button_path: NodePath
@export var redo_button_path: NodePath
@export var status_label_path: NodePath
@export var save_button_path: NodePath
@export var load_button_path: NodePath
@export var time_label_path: NodePath
@export var moves_label_path: NodePath
@export var played_label_path: NodePath
@export var won_label_path: NodePath
@export var win_rate_label_path: NodePath

var _game: Game
var _tableau_piles: Array = []
var _free_piles: Array = []
var _home_piles: Array = []
var _card_nodes_by_name: Dictionary = {}

var _last_press_card: Card = null
var _last_press_time_ms: int = -1_000_000


func _process(delta: float) -> void:
	_game.tick(delta)
	_update_hud()


func _ready() -> void:
	var cum := _load_cumulative()
	_game = Game.new(cum)
	_collect_piles()
	_wire_piles()
	_wire_buttons()
	# CardManager の preload_card_data() が完了するのを待ってからカードを生成する
	call_deferred("_start_new_game", Time.get_ticks_msec())


func _collect_piles() -> void:
	_tableau_piles.clear()
	for p in tableau_paths:
		_tableau_piles.append(get_node(p))
	_free_piles.clear()
	for p in free_paths:
		_free_piles.append(get_node(p))
	_home_piles.clear()
	for p in home_paths:
		_home_piles.append(get_node(p))


func _wire_piles() -> void:
	var on_drop := Callable(self, "_on_pile_drop")
	var on_press := Callable(self, "_on_card_pressed")
	for arr in [_tableau_piles, _free_piles, _home_piles]:
		for p in arr:
			var pile: FreecellPile = p
			pile.game = _game
			pile.on_drop_callable = on_drop
			pile.on_card_pressed_callable = on_press


func _wire_buttons() -> void:
	if new_button_path != NodePath():
		var btn := get_node(new_button_path) as Button
		btn.pressed.connect(_on_new_pressed)
	if restart_button_path != NodePath():
		var btn := get_node(restart_button_path) as Button
		btn.pressed.connect(_on_restart_pressed)
	if undo_button_path != NodePath():
		var btn := get_node(undo_button_path) as Button
		btn.pressed.connect(_on_undo_pressed)
	if redo_button_path != NodePath():
		var btn := get_node(redo_button_path) as Button
		btn.pressed.connect(_on_redo_pressed)
	if save_button_path != NodePath():
		var btn := get_node(save_button_path) as Button
		btn.pressed.connect(_on_save_pressed)
	if load_button_path != NodePath():
		var btn := get_node(load_button_path) as Button
		btn.pressed.connect(_on_load_pressed)


func _start_new_game(game_seed: int) -> void:
	_game.new_game(game_seed)
	_spawn_all_cards_if_needed()
	_sync_view(true)
	_update_status()


func _spawn_all_cards_if_needed() -> void:
	if not _card_nodes_by_name.is_empty():
		return
	var card_manager: CardManager = get_node(card_manager_path)
	# 52枚を一時的に最初のタブロー pile に生成し、その後 sync で正しい位置へ並べる
	var anchor: FreecellPile = _tableau_piles[0]
	for s in CardResource.Suit.values():
		for r in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			var res := CardResource.new()
			res.suit = s
			res.rank = r
			var name := BoardSync.card_name_for(res)
			var card := card_manager.card_factory.create_card(name, anchor)
			if card == null:
				push_error("Failed to create card: %s" % name)
				continue
			_card_nodes_by_name[name] = card


func _sync_view(instant: bool = false) -> void:
	BoardSync.sync(_game.board, _tableau_piles, _free_piles, _home_piles, _card_nodes_by_name, instant)


func _update_status() -> void:
	if status_label_path == NodePath():
		return
	var label := get_node(status_label_path) as Label
	if _game.is_won():
		label.text = "Congratulations!"
	else:
		label.text = ""


func _update_hud() -> void:
	if time_label_path != NodePath():
		(get_node(time_label_path) as Label).text = "Time " + SessionStatsOps.format_elapsed(_game.session)
	if moves_label_path != NodePath():
		(get_node(moves_label_path) as Label).text = "Moves " + str(_game.session.moves)
	if played_label_path != NodePath():
		(get_node(played_label_path) as Label).text = "Played " + str(_game.cumulative.played)
	if won_label_path != NodePath():
		(get_node(won_label_path) as Label).text = "Won " + str(_game.cumulative.won)
	if win_rate_label_path != NodePath():
		(get_node(win_rate_label_path) as Label).text = "Win% " + CumulativeStatsOps.format_win_rate(_game.cumulative)


func _on_pile_drop(from_pile: FreecellPile, to_pile: FreecellPile, cards: Array) -> void:
	var count: int = cards.size()
	_game.move(from_pile.zone_ref(), to_pile.zone_ref(), count)
	_sync_view()
	_update_status()
	if _game.is_won():
		_save_cumulative()


func _on_card_pressed(pile: FreecellPile, card: Card) -> void:
	var now := Time.get_ticks_msec()
	var is_double := card == _last_press_card and (now - _last_press_time_ms) <= _DOUBLE_CLICK_THRESHOLD_MS
	_last_press_card = card
	_last_press_time_ms = now
	if not is_double:
		return
	# ダブルクリック: ドラッグを中断して自動移動をロジック層に委ねる
	card.change_state(DraggableObject.DraggableState.IDLE)
	_game.double_click(pile.zone_ref())
	_sync_view()
	_update_status()
	if _game.is_won():
		_save_cumulative()
	_last_press_card = null


func _on_new_pressed() -> void:
	_start_new_game(Time.get_ticks_msec())
	_save_cumulative()


func _on_restart_pressed() -> void:
	_game.restart()
	_sync_view(true)
	_update_status()
	_save_cumulative()


func _on_undo_pressed() -> void:
	_game.undo()
	_sync_view()
	_update_status()


func _on_redo_pressed() -> void:
	_game.redo()
	_sync_view()
	_update_status()


func _load_cumulative() -> CumulativeStatsResource:
	if ResourceLoader.exists(_CUMULATIVE_SAVE_PATH):
		var res := ResourceLoader.load(_CUMULATIVE_SAVE_PATH) as CumulativeStatsResource
		if res != null:
			return res
	return CumulativeStatsResource.new()


func _save_cumulative() -> void:
	ResourceSaver.save(_game.cumulative, _CUMULATIVE_SAVE_PATH)


func _on_save_pressed() -> void:
	_game.snapshot_save("user://debug_save.tres")


func _on_load_pressed() -> void:
	if _game.snapshot_load("user://debug_save.tres"):
		_sync_view(true)
		_update_status()
