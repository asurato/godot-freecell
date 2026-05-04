class_name CumulativeStatsModel
extends RefCounted

var played: int = 0
var won: int = 0


func record_win() -> void:
	played += 1
	won += 1


func record_loss() -> void:
	played += 1


# Returns formatted win-rate string per spec §4.5:
#  - "-" when played == 0
#  - one decimal place percentage otherwise (e.g. "73.5%")
func format_win_rate() -> String:
	if played <= 0:
		return "-"
	var rate := (float(won) / float(played)) * 100.0
	return "%.1f%%" % rate


func to_dict() -> Dictionary:
	return {
		"played": played,
		"won": won,
	}


static func from_dict(d: Dictionary) -> CumulativeStatsModel:
	var s := CumulativeStatsModel.new()
	if d.has("played") and typeof(d["played"]) == TYPE_INT:
		s.played = d["played"]
	if d.has("won") and typeof(d["won"]) == TYPE_INT:
		s.won = d["won"]
	return s
