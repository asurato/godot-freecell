@tool
class_name FreeCellView
extends Pile

@export var cell_index: int = 0


func _card_can_be_added(cards: Array) -> bool:
	if Engine.is_editor_hint():
		return true
	if cards.is_empty():
		return false
	var main = _find_main()
	if main == null:
		return false
	return main.can_drop_on_free(self, cards)


func _find_main():
	var n = get_parent()
	while n != null:
		if n.has_method("can_drop_on_free"):
			return n
		n = n.get_parent()
	return null
