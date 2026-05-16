class_name BoardResource
extends Resource

# 盤面状態のスナップショット。
# tableau / free / home の 3 領域を保持する。
# - tableau: 8 列。各列は CardResource を下から上へ積んだ Array。
# - free:    4 枠。各要素は CardResource もしくは null。
# - home:    4 枠。各要素は CardResource を A→K の順に積んだ Array。

const TABLEAU_COUNT := 8
const FREE_COUNT := 4
const HOME_COUNT := 4

@export var tableau: Array = []  # Array[Array[CardResource]] 相当
@export var free: Array[CardResource] = []
@export var home: Array = []  # Array[Array[CardResource]] 相当

func _init() -> void:
	tableau = []
	var f: Array[CardResource] = []
	free = f
	home = []
