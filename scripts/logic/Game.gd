class_name Game
extends RefCounted

# ゲーム全体のファサード。Godot 層が触る唯一の窓口。
# 仕様 §3.2 の操作一覧に対応するメソッドのみを公開する。
# 実際のシナリオは scripts/logic/usecases/ 以下の各ユースケースへ委譲する。

# ---- データ Resource ----
var board: BoardResource
var session: SessionStatsResource
var cumulative: CumulativeStatsResource
var history: HistoryResource
var seed: int = 0


func _init(p_cumulative: CumulativeStatsResource = null) -> void:
	board = BoardResource.new()
	session = SessionStatsResource.new()
	history = HistoryResource.new()
	if p_cumulative != null:
		cumulative = p_cumulative
	else:
		cumulative = CumulativeStatsResource.new()


# ---- ライフサイクル ----

func new_game(p_seed: int) -> void:
	# NewGameUsecase.execute(self, p_seed)
	pass


func restart() -> void:
	new_game(seed)


# ---- ユーザー操作 ----

func try_move(from: ZoneRefResource, to: ZoneRefResource, count: int = 1) -> Array[MoveResource]:
	# return MoveUsecase.execute(self, from, to, count)
	return []


func try_double_click(from: ZoneRefResource) -> Array[MoveResource]:
	# return DoubleClickUsecase.execute(self, from)
	return []


func undo() -> Array[MoveResource]:
	# return UndoUsecase.execute(self)
	return []


func redo() -> Array[MoveResource]:
	# return RedoUsecase.execute(self)
	return []


# ---- 状態問い合わせ（ボタン活性制御用） ----

func is_won() -> bool:
	# return WinLogic.is_won(board)
	return false


func can_undo() -> bool:
	# return not history.undo_stack.is_empty() and not is_won()
	return false


func can_redo() -> bool:
	# return not history.redo_stack.is_empty() and not is_won()
	return false


# ---- フレーム駆動 ----

func tick(delta: float) -> void:
	# SessionStatsService.tick(session, delta)
	pass
