class_name MoveModel
extends RefCounted

# Records a single-card movement that has been (or will be) applied to a board.
var card: CardModel
var from: ZoneRefModel
var to: ZoneRefModel


func _init(p_card: CardModel, p_from: ZoneRefModel, p_to: ZoneRefModel) -> void:
	card = p_card
	from = p_from
	to = p_to
