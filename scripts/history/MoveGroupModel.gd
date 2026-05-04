class_name MoveGroupModel
extends RefCounted

# A group of MoveModel instances representing one user-level action.
# Atomic moves are applied in order; undo applies them in reverse order.
var moves: Array = []


func _init(p_moves: Array = []) -> void:
	for m in p_moves:
		moves.append(m)


func size() -> int:
	return moves.size()


func is_empty() -> bool:
	return moves.is_empty()
