class_name SessionStatsResource
extends Resource

# 現在のゲームセッションの統計データ。
# 永続化対象ではないが、データ構造として Resource にまとめておく。

# 経過秒数（タイマーが動いている間に加算される）
@export var elapsed_seconds: float = 0.0
# 手数（カード移動が発生するたびに +1）
@export var moves: int = 0
# タイマーが稼働中かどうか。最初の record_move で true になり、
# 勝利時の stop で false になる。
@export var running: bool = false
