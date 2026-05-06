class_name SessionStatsModel
extends RefCounted

var elapsed_seconds: float = 0.0
var moves: int = 0
var _running: bool = false


# 新規ゲームの状態に初期化する。
func reset() -> void:
	elapsed_seconds = 0.0
	moves = 0
	_running = false


# タイマーを進める。停止中は何もしない。
func tick(delta: float) -> void:
	if _running:
		elapsed_seconds += delta


# ユーザー 1 アクションとして 1 手記録する。タイマーは最初の呼び出しで起動する。
# 仕様上、アンドゥで手数が減ることはない。
func record_move() -> void:
	moves += 1
	if not _running:
		_running = true


# タイマーを停止する（勝利時など）。冪等。
func stop() -> void:
	_running = false


func is_running() -> bool:
	return _running


# 経過時間を MM:SS 形式で整形する。1 時間を超えたら H:MM:SS 形式にする。
func format_elapsed() -> String:
	var total := int(elapsed_seconds)
	var hours := total / 3600
	var minutes := (total % 3600) / 60
	var seconds := total % 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, seconds]
	return "%02d:%02d" % [minutes, seconds]
