class_name GameModel
extends RefCounted

var _board: BoardModel
var _history: HistoryModel
var _session: SessionStatsModel
var _cumulative: CumulativeStatsModel
var _seed: int = 0
var _won: bool = false  # 現在のゲームが勝利状態に到達したか
var _counted: bool = false  # 現在のゲームが通算統計にカウント済みか


func _init(cumulative: CumulativeStatsModel = null) -> void:
	_history = HistoryModel.new()
	_session = SessionStatsModel.new()
	if cumulative != null:
		_cumulative = cumulative
	else:
		_cumulative = CumulativeStatsModel.new()
	_board = BoardModel.new()


# ---- ゲームライフサイクル ----

func new_game(seed: int) -> void:
	_finalize_unfinished_game()
	_seed = seed
	_board = DealerModel.deal(seed)
	_history.clear()
	_session.reset()
	_won = false
	_counted = false


func restart() -> void:
	new_game(_seed)


# 進行中のゲームを敗北として通算統計に加算する。
# 1 手以上記録済みかつ未カウント（勝利済みや確定済みでない）の場合のみ加算する。
func _finalize_unfinished_game() -> void:
	if _counted:
		return
	if _session.moves <= 0:
		return
	_cumulative.record_loss()
	_counted = true


# ---- 読み取り専用アクセサ ----

func board() -> BoardModel:
	return _board


func session_stats() -> SessionStatsModel:
	return _session


func cumulative_stats() -> CumulativeStatsModel:
	return _cumulative


func current_seed() -> int:
	return _seed


func is_won() -> bool:
	return _won


func can_undo() -> bool:
	return _history.can_undo() and not _won


func can_redo() -> bool:
	return _history.can_redo() and not _won


# ---- ユーザーコマンド ----

# 1 枚カードの移動を試みる。成功すれば true を返す。
func try_move_single(from: ZoneRefModel, to: ZoneRefModel) -> bool:
	if _won:
		return false
	if not RuleJudgeModel.is_legal_single(_board, from, to):
		return false
	var move := MoverModel.apply_single(_board, from, to)
	_history.push(MoveGroupModel.new([move]))
	_session.record_move()
	_check_win_after_move()
	return true


# `from_col` の末尾 `count` 枚を `dest` へ動かす、タブロー間の複数枚移動を試みる。
# 成功すれば true を返す。
func try_move_multi(from_col: int, dest: ZoneRefModel, count: int) -> bool:
	if _won:
		return false
	if not CapacityModel.is_legal_multi_tableau(_board, from_col, dest, count):
		return false
	var moves := CapacityModel.apply_multi_tableau(_board, from_col, dest.index, count)
	_history.push(MoveGroupModel.new(moves))
	_session.record_move()
	_check_win_after_move()
	return true


# ダブルクリック処理: `from` の最下段カードについて、まずホーム、続いてフリーセルへの移動を試みる。
# 成功すれば true を返す。
func try_double_click(from: ZoneRefModel) -> bool:
	if _won:
		return false
	# 各ホームセルのインデックスを試す。
	for i in range(BoardModel.HOME_COUNT):
		if RuleJudgeModel.is_legal_single(_board, from, ZoneRefModel.home(i)):
			return try_move_single(from, ZoneRefModel.home(i))
	# 次にフリーセルを試す（移動元がタブローのときのみ意味がある）。
	if from.zone == BoardModel.Zone.TABLEAU:
		for i in range(BoardModel.FREE_COUNT):
			if _board.free_is_empty(i):
				return try_move_single(from, ZoneRefModel.freecell(i))
	return false


func undo() -> bool:
	return undo_group() != null


# アンドゥを実行し、巻き戻した MoveGroupModel を返す（無ければ null）。
# ビュー層が盤面全体を再描画せず、影響を受けたカードだけをアニメーションさせられるよう公開している。
func undo_group() -> MoveGroupModel:
	if not can_undo():
		return null
	return _history.undo(_board)


func redo() -> bool:
	return redo_group() != null


# リドゥを実行し、再適用した MoveGroupModel を返す（無ければ null）。
func redo_group() -> MoveGroupModel:
	if not can_redo():
		return null
	var group := _history.redo(_board)
	# リドゥで再び勝利状態に至ることがある。
	_check_win_after_move()
	return group


func tick(delta: float) -> void:
	_session.tick(delta)


# 安全に自動送りできるカードを、もう送れなくなるまで繰り返してホームセルへ送る。
# 送られたカードは 1 枚ごとに 1 手としてカウントされ、それぞれを独立した履歴グループ
# として記録する（アンドゥは 1 枚ずつ巻き戻す）。送ったカード枚数を返す。
func auto_send_safe_until_done() -> int:
	if _won:
		return 0
	var sent := 0
	var safety := 60  # 送れるのはどんなに多くても 52 枚
	while safety > 0:
		safety -= 1
		var spec := SafeAutoSendModel.find_one(_board)
		if spec.is_empty():
			break
		var move := MoverModel.apply_single(_board, spec.from, spec.to)
		_history.push(MoveGroupModel.new([move]))
		_session.record_move()
		sent += 1
		_check_win_after_move()
		if _won:
			break
	return sent


# オートコンプリート用の単発移動計画を返す。資格を満たさなければ空配列。
# 実際に適用するかは呼び出し側の責任（視覚化のため呼び出し側に任せている）。
func auto_complete_plan() -> Array:
	if _won:
		return []
	if not AutoCompleteModel.is_eligible(_board):
		return []
	return AutoCompleteModel.plan(_board)


# オートコンプリート計画全体を 1 つの MoveGroup として適用する。適用した移動数を返す
# （資格を満たさなければ 0）。
func apply_auto_complete() -> int:
	var plan := auto_complete_plan()
	if plan.is_empty():
		return 0
	# 計画はクローン上で生成したものだが、実際の移動列は同一なので、ライブ盤面に対して
	# 改めて適用する。
	var applied: Array = []
	for m in plan:
		var move := MoverModel.apply_single(_board, m.from, m.to)
		applied.append(move)
	_history.push(MoveGroupModel.new(applied))
	_session.record_move()  # ユーザー 1 アクションとして記録
	_check_win_after_move()
	return applied.size()


func _check_win_after_move() -> void:
	if WinModel.is_won(_board):
		_won = true
		_session.stop()
		if not _counted:
			_cumulative.record_win()
			_counted = true
