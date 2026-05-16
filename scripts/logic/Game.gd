## ゲーム全体のファサード。Godot 層が触る唯一の窓口。
class_name Game
extends RefCounted

var board: BoardResource
var session: SessionStatsResource
var cumulative: CumulativeStatsResource
var history: HistoryResource
var _seed: int = 0
var _won: bool = false
## このゲームが通算統計に計上済みかどうか。
var _counted: bool = false


func _init(p_cumulative: CumulativeStatsResource = null) -> void:
	board = BoardResource.new()
	session = SessionStatsResource.new()
	history = HistoryResource.new()
	if p_cumulative != null:
		cumulative = p_cumulative
	else:
		cumulative = CumulativeStatsResource.new()


# ---- ライフサイクル ----

## シードを指定して新しいゲームを開始する。
func new_game(p_seed: int) -> void:
	_record_unfinished_if_needed()
	_seed = p_seed
	board = Dealer.deal(p_seed)
	history.undo_stack.clear()
	history.redo_stack.clear()
	SessionStatsOps.reset(session)
	_won = false
	_counted = false


## 同じシードでゲームをやり直す。
func restart() -> void:
	new_game(_seed)


# ---- ユーザー操作 ----

## from から to へ count 枚移動が合法かどうかを返す。盤面は変更しない。
func can_move(from: ZoneRefResource, to: ZoneRefResource, count: int = 1) -> bool:
	return not _won and RuleJudge.is_legal_move(board, from, to, count)


## from から to へ count 枚移動を適用し MoveResource の配列を返す。不正なら空配列。
func move(from: ZoneRefResource, to: ZoneRefResource, count: int = 1) -> Array[MoveResource]:
	if not can_move(from, to, count):
		return []
	var moves := Mover.apply_move(board, from, to, count)
	HistoryOps.push(history, moves)
	for _m in moves:
		SessionStatsOps.record_move(session)
	_won = WinJudge.is_won(board)
	var all_moves: Array[MoveResource] = moves.duplicate()
	if not _won:
		var auto_moves := SafeAutoSend.run_until_done(board, history)
		for _m in auto_moves:
			SessionStatsOps.record_move(session)
		all_moves.append_array(auto_moves)
		_won = WinJudge.is_won(board)
	if _won:
		SessionStatsOps.stop(session)
		if not _counted:
			CumulativeStatsOps.record_win(cumulative)
			_counted = true
	return all_moves


## from のカードをダブルクリックしたときの自動移動を適用し MoveResource の配列を返す。
## 移動先の探索は RuleJudge に委譲する。成功したら MoveResource の配列を返す。
func double_click(from: ZoneRefResource) -> Array[MoveResource]:
	if _won:
		return []
	var card := BoardOps.get_card(board, from)
	var to := RuleJudge.find_double_click_target(board, card)
	if to == null:
		return []
	return move(from, to)


## 直前の手を取り消し、巻き戻した MoveResource の配列を返す。取り消せなければ空配列。
func undo() -> Array[MoveResource]:
	if not can_undo():
		return []
	var moves := HistoryOps.undo(board, history)
	_won = false
	return moves


## redo で手を再実行し、適用した MoveResource の配列を返す。再実行できなければ空配列。
func redo() -> Array[MoveResource]:
	if not can_redo():
		return []
	var moves := HistoryOps.redo(board, history)
	_won = WinJudge.is_won(board)
	return moves


# ---- 状態問い合わせ ----

## 全ホームセルの最上段がKINGなら勝利。
func is_won() -> bool:
	return _won


## undo スタックに積みがあり、かつ未勝利なら true。
func can_undo() -> bool:
	return not history.undo_stack.is_empty() and not _won


## redo スタックに積みがあり、かつ未勝利なら true。
func can_redo() -> bool:
	return not history.redo_stack.is_empty() and not _won


# ---- フレーム駆動 ----

## delta 秒をセッション統計に加算する。Godot 層の _process から毎フレーム呼ぶ。
func tick(delta: float) -> void:
	SessionStatsOps.tick(session, delta)


# ---- 開発用セーブ/ロード ----

## 現在の盤面・シード・履歴・セッションを path に保存する。成功なら true。
func snapshot_save(path: String) -> bool:
	var snap := GameSnapshotResource.new()
	snap.board = BoardOps.clone(board)
	snap.seed = _seed
	snap.history = history
	snap.session = session
	var err := ResourceSaver.save(snap, path)
	if err != OK:
		push_error("snapshot_save failed: %s" % error_string(err))
		return false
	return true


## 未勝利のままゲームが終わる場合に通算統計へ敗北を記録する。
func _record_unfinished_if_needed() -> void:
	if not _counted and not session.moves == 0:
		CumulativeStatsOps.record_loss(cumulative)
		_counted = true


## path からスナップショットを読み込んで盤面・シード・履歴・セッションを復元する。成功なら true。
func snapshot_load(path: String) -> bool:
	if not ResourceLoader.exists(path):
		push_error("snapshot_load: file not found: %s" % path)
		return false
	var snap := ResourceLoader.load(path) as GameSnapshotResource
	if snap == null:
		push_error("snapshot_load: failed to load or wrong type: %s" % path)
		return false
	board = snap.board
	_seed = snap.seed
	history = snap.history
	session = snap.session
	_won = WinJudge.is_won(board)
	return true
