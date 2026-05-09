class_name CumulativeStatsResource
extends Resource

# 通算統計データ。アプリ再起動後も保持する想定で、
# Godot 層から ResourceSaver / ResourceLoader 経由で永続化する。

# 通算プレイ回数
@export var played: int = 0
# 通算勝利回数
@export var won: int = 0
