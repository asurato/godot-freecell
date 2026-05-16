class_name HistoryResource
extends Resource

# アンドゥ／リドゥ用の履歴データ。
# 各スタックの 1 要素はユーザーの 1 アクションに対応し、
# その中身は MoveResource の Array（複数枚移動なら 2 件以上、単発なら 1 件）。

@export var undo_stack: Array = []  # Array[Array[MoveResource]] 相当
@export var redo_stack: Array = []  # Array[Array[MoveResource]] 相当

func _init() -> void:
	undo_stack = []
	redo_stack = []
