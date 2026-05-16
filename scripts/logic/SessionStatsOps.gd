## SessionStatsResource の更新操作をまとめた静的メソッド集。
class_name SessionStatsOps

## delta 秒をセッションに加算する。タイマー稼働中のみ加算。
static func tick(session: SessionStatsResource, delta: float) -> void:
	if session.running:
		session.elapsed_seconds += delta


## 1手を記録する。初回呼び出し時はタイマーも開始する。
static func record_move(session: SessionStatsResource) -> void:
	session.moves += 1
	if not session.running:
		session.running = true


## タイマーを停止する（勝利時に呼ぶ）。
static func stop(session: SessionStatsResource) -> void:
	session.running = false


## セッション統計をリセットする（ニューゲーム/リスタート時に呼ぶ）。
static func reset(session: SessionStatsResource) -> void:
	session.elapsed_seconds = 0.0
	session.moves = 0
	session.running = false


## elapsed_seconds を "MM:SS"（60分超は "H:MM:SS"）形式の文字列に変換して返す。
static func format_elapsed(session: SessionStatsResource) -> String:
	var total := int(session.elapsed_seconds)
	var s := total % 60
	var m := (total / 60) % 60
	var h := total / 3600
	if h > 0:
		return "%d:%02d:%02d" % [h, m, s]
	return "%02d:%02d" % [m, s]
