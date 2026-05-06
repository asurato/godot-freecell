class_name MoveGroupModel
extends RefCounted

# ユーザーの 1 アクションを表す MoveModel の集合。
# 個々の単発移動は順番に適用され、アンドゥ時は逆順に適用される。
var moves: Array = []


func _init(p_moves: Array = []) -> void:
	for m in p_moves:
		moves.append(m)


func size() -> int:
	return moves.size()


func is_empty() -> bool:
	return moves.is_empty()
