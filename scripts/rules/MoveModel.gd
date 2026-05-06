class_name MoveModel
extends RefCounted

# 盤面に適用された（または適用される予定の）1 枚カードの移動を記録する。
var card: CardModel
var from: ZoneRefModel
var to: ZoneRefModel


func _init(p_card: CardModel, p_from: ZoneRefModel, p_to: ZoneRefModel) -> void:
	card = p_card
	from = p_from
	to = p_to
