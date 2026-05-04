extends "res://addons/gut/test.gd"


# ---- SessionStatsModel ----

func test_session_initial_state():
	var s = SessionStatsModel.new()
	assert_eq(s.elapsed_seconds, 0.0)
	assert_eq(s.moves, 0)
	assert_false(s.is_running())


func test_session_tick_does_nothing_before_first_move():
	var s = SessionStatsModel.new()
	s.tick(1.0)
	s.tick(1.0)
	assert_eq(s.elapsed_seconds, 0.0)


func test_session_first_move_starts_timer():
	var s = SessionStatsModel.new()
	s.record_move()
	assert_true(s.is_running())
	s.tick(0.5)
	assert_eq(s.elapsed_seconds, 0.5)


func test_session_moves_increment():
	var s = SessionStatsModel.new()
	s.record_move()
	s.record_move()
	s.record_move()
	assert_eq(s.moves, 3)


func test_session_stop_freezes_timer():
	var s = SessionStatsModel.new()
	s.record_move()
	s.tick(2.0)
	s.stop()
	s.tick(10.0)
	assert_eq(s.elapsed_seconds, 2.0)


func test_session_reset_clears_everything():
	var s = SessionStatsModel.new()
	s.record_move()
	s.tick(3.0)
	s.reset()
	assert_eq(s.elapsed_seconds, 0.0)
	assert_eq(s.moves, 0)
	assert_false(s.is_running())


func test_session_format_elapsed_short():
	var s = SessionStatsModel.new()
	s.record_move()
	s.tick(65.0)
	assert_eq(s.format_elapsed(), "01:05")


func test_session_format_elapsed_long():
	var s = SessionStatsModel.new()
	s.record_move()
	s.tick(3661.0)
	assert_eq(s.format_elapsed(), "1:01:01")


# ---- CumulativeStatsModel ----

func test_cumulative_initial_state():
	var c = CumulativeStatsModel.new()
	assert_eq(c.played, 0)
	assert_eq(c.won, 0)
	assert_eq(c.format_win_rate(), "-")


func test_cumulative_record_win():
	var c = CumulativeStatsModel.new()
	c.record_win()
	assert_eq(c.played, 1)
	assert_eq(c.won, 1)
	assert_eq(c.format_win_rate(), "100.0%")


func test_cumulative_record_loss():
	var c = CumulativeStatsModel.new()
	c.record_loss()
	assert_eq(c.played, 1)
	assert_eq(c.won, 0)
	assert_eq(c.format_win_rate(), "0.0%")


func test_cumulative_mixed_record():
	var c = CumulativeStatsModel.new()
	c.record_win()
	c.record_win()
	c.record_loss()
	c.record_loss()
	c.record_loss()
	assert_eq(c.played, 5)
	assert_eq(c.won, 2)
	assert_eq(c.format_win_rate(), "40.0%")


func test_cumulative_serialize_round_trip():
	var c = CumulativeStatsModel.new()
	c.record_win()
	c.record_loss()
	c.record_win()
	var d = c.to_dict()
	var restored = CumulativeStatsModel.from_dict(d)
	assert_eq(restored.played, c.played)
	assert_eq(restored.won, c.won)


func test_cumulative_from_empty_dict_uses_defaults():
	var c = CumulativeStatsModel.from_dict({})
	assert_eq(c.played, 0)
	assert_eq(c.won, 0)


func test_cumulative_from_dict_ignores_wrong_types():
	var c = CumulativeStatsModel.from_dict({"played": "abc", "won": 5})
	assert_eq(c.played, 0)
	assert_eq(c.won, 5)
