extends "res://addons/gut/test.gd"


func before_each():
	if FileAccess.file_exists(StatsStore.PATH):
		DirAccess.remove_absolute(StatsStore.PATH)


func after_each():
	if FileAccess.file_exists(StatsStore.PATH):
		DirAccess.remove_absolute(StatsStore.PATH)


func test_load_returns_empty_when_no_file():
	var s = StatsStore.load_stats()
	assert_not_null(s)
	assert_eq(s.played, 0)
	assert_eq(s.won, 0)


func test_save_then_load_round_trip():
	var s = CumulativeStatsModel.new()
	s.record_win()
	s.record_win()
	s.record_loss()
	assert_true(StatsStore.save_stats(s))

	var loaded = StatsStore.load_stats()
	assert_eq(loaded.played, 3)
	assert_eq(loaded.won, 2)


func test_load_recovers_from_garbage():
	var f = FileAccess.open(StatsStore.PATH, FileAccess.WRITE)
	f.store_string("not json {{{")
	f.close()
	var s = StatsStore.load_stats()
	assert_eq(s.played, 0)
	assert_eq(s.won, 0)
	# JSON.parse_string emits an engine error on bad input; that's expected here.
	for e in get_errors():
		e.handled = true
