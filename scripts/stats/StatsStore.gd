class_name StatsStore
extends RefCounted

# Godot-layer persistence for CumulativeStatsModel.
# Stored as JSON at `user://stats.json`.

const PATH := "user://stats.json"


static func load_stats() -> CumulativeStatsModel:
	if not FileAccess.file_exists(PATH):
		return CumulativeStatsModel.new()
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return CumulativeStatsModel.new()
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return CumulativeStatsModel.new()
	var d: Dictionary = parsed
	# JSON parses all numbers as floats; coerce to int for from_dict's type guard.
	var coerced := {}
	for k in d.keys():
		var v: Variant = d[k]
		if typeof(v) == TYPE_FLOAT:
			coerced[k] = int(v)
		else:
			coerced[k] = v
	return CumulativeStatsModel.from_dict(coerced)


static func save_stats(stats: CumulativeStatsModel) -> bool:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(stats.to_dict()))
	f.close()
	return true
