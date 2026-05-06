class_name ZoneRefModel
extends RefCounted

var zone: int  # BoardModel.Zone の値
var index: int


func _init(p_zone: int, p_index: int) -> void:
	zone = p_zone
	index = p_index


static func tableau(idx: int) -> ZoneRefModel:
	return ZoneRefModel.new(BoardModel.Zone.TABLEAU, idx)


static func freecell(idx: int) -> ZoneRefModel:
	return ZoneRefModel.new(BoardModel.Zone.FREE, idx)


static func home(idx: int) -> ZoneRefModel:
	return ZoneRefModel.new(BoardModel.Zone.HOME, idx)


func equals(other: ZoneRefModel) -> bool:
	if other == null:
		return false
	return zone == other.zone and index == other.index
