class_name BoardModel
extends RefCounted

enum Zone { TABLEAU, FREE, HOME }

const TABLEAU_COUNT := 8
const FREE_COUNT := 4
const HOME_COUNT := 4

var _tableau: Array = []
var _free: Array = []
var _home: Array = []


func _init() -> void:
	_tableau.resize(TABLEAU_COUNT)
	_free.resize(FREE_COUNT)
	_home.resize(HOME_COUNT)
	for i in range(TABLEAU_COUNT):
		_tableau[i] = []
	for i in range(FREE_COUNT):
		_free[i] = null
	for i in range(HOME_COUNT):
		_home[i] = []


# ---- Tableau ----

func tableau_size(col: int) -> int:
	return (_tableau[col] as Array).size()


func tableau_is_empty(col: int) -> bool:
	return tableau_size(col) == 0


func tableau_top(col: int) -> CardModel:
	var stack: Array = _tableau[col]
	if stack.is_empty():
		return null
	return stack[stack.size() - 1]


func tableau_peek(col: int, index_from_bottom: int) -> CardModel:
	var stack: Array = _tableau[col]
	return stack[index_from_bottom]


func tableau_push(col: int, card: CardModel) -> void:
	(_tableau[col] as Array).append(card)


func tableau_pop(col: int) -> CardModel:
	return (_tableau[col] as Array).pop_back()


func tableau_column(col: int) -> Array:
	# Returns a shallow copy to discourage external mutation.
	return (_tableau[col] as Array).duplicate()


# ---- Free cells ----

func free_is_empty(idx: int) -> bool:
	return _free[idx] == null


func free_get(idx: int) -> CardModel:
	return _free[idx]


func free_set(idx: int, card: CardModel) -> void:
	_free[idx] = card


func free_clear(idx: int) -> void:
	_free[idx] = null


func free_empty_count() -> int:
	var n := 0
	for c in _free:
		if c == null:
			n += 1
	return n


# ---- Home cells ----

func home_is_empty(idx: int) -> bool:
	return (_home[idx] as Array).is_empty()


func home_top(idx: int) -> CardModel:
	var stack: Array = _home[idx]
	if stack.is_empty():
		return null
	return stack[stack.size() - 1]


func home_size(idx: int) -> int:
	return (_home[idx] as Array).size()


func home_push(idx: int, card: CardModel) -> void:
	(_home[idx] as Array).append(card)


func home_pop(idx: int) -> CardModel:
	return (_home[idx] as Array).pop_back()


# ---- Whole board ----

func tableau_empty_count() -> int:
	var n := 0
	for col in _tableau:
		if (col as Array).is_empty():
			n += 1
	return n


func clone() -> BoardModel:
	var copy := BoardModel.new()
	for i in range(TABLEAU_COUNT):
		var src: Array = _tableau[i]
		var dst: Array = copy._tableau[i]
		for c in src:
			dst.append(c)
	for i in range(FREE_COUNT):
		copy._free[i] = _free[i]
	for i in range(HOME_COUNT):
		var src_h: Array = _home[i]
		var dst_h: Array = copy._home[i]
		for c in src_h:
			dst_h.append(c)
	return copy


func equals(other: BoardModel) -> bool:
	if other == null:
		return false
	for i in range(TABLEAU_COUNT):
		var a: Array = _tableau[i]
		var b: Array = other._tableau[i]
		if a.size() != b.size():
			return false
		for j in range(a.size()):
			if not (a[j] as CardModel).equals(b[j]):
				return false
	for i in range(FREE_COUNT):
		var ca: CardModel = _free[i]
		var cb: CardModel = other._free[i]
		if ca == null and cb == null:
			continue
		if ca == null or cb == null:
			return false
		if not ca.equals(cb):
			return false
	for i in range(HOME_COUNT):
		var a: Array = _home[i]
		var b: Array = other._home[i]
		if a.size() != b.size():
			return false
		for j in range(a.size()):
			if not (a[j] as CardModel).equals(b[j]):
				return false
	return true
