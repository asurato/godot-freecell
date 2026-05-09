class_name GameSnapshotResource
extends Resource

# ゲーム全体のスナップショットデータ。
# 盤面・シード・履歴・セッション統計をひとまとめにし、
# 途中状態の保存／再現（デバッグ・テスト用フィクスチャ・リプレイ等）に使う。
# 仕様上、本番のセーブ&ロード対象ではない。

@export var board: BoardResource
@export var seed: int = 0
@export var history: HistoryResource
@export var session: SessionStatsResource
