extends GutTest

func _new_session() -> SessionStatsResource:
	return SessionStatsResource.new()

# ---- tick ----

func test_tick_not_running_does_not_increment() -> void:
	var s := _new_session()
	SessionStatsOps.tick(s, 1.0)
	assert_eq(s.elapsed_seconds, 0.0)

func test_tick_running_increments() -> void:
	var s := _new_session()
	s.running = true
	SessionStatsOps.tick(s, 2.5)
	assert_eq(s.elapsed_seconds, 2.5)

func test_tick_accumulates() -> void:
	var s := _new_session()
	s.running = true
	SessionStatsOps.tick(s, 1.0)
	SessionStatsOps.tick(s, 0.5)
	assert_eq(s.elapsed_seconds, 1.5)

# ---- record_move ----

func test_record_move_increments_moves() -> void:
	var s := _new_session()
	SessionStatsOps.record_move(s)
	assert_eq(s.moves, 1)

func test_record_move_starts_timer_on_first_call() -> void:
	var s := _new_session()
	assert_false(s.running)
	SessionStatsOps.record_move(s)
	assert_true(s.running)

func test_record_move_timer_stays_running_on_second_call() -> void:
	var s := _new_session()
	SessionStatsOps.record_move(s)
	SessionStatsOps.record_move(s)
	assert_true(s.running)
	assert_eq(s.moves, 2)

# ---- stop ----

func test_stop_sets_running_false() -> void:
	var s := _new_session()
	s.running = true
	SessionStatsOps.stop(s)
	assert_false(s.running)

func test_stop_then_tick_does_not_increment() -> void:
	var s := _new_session()
	s.running = true
	s.elapsed_seconds = 10.0
	SessionStatsOps.stop(s)
	SessionStatsOps.tick(s, 5.0)
	assert_eq(s.elapsed_seconds, 10.0)

# ---- reset ----

func test_reset_clears_all() -> void:
	var s := _new_session()
	s.elapsed_seconds = 99.0
	s.moves = 42
	s.running = true
	SessionStatsOps.reset(s)
	assert_eq(s.elapsed_seconds, 0.0)
	assert_eq(s.moves, 0)
	assert_false(s.running)

# ---- format_elapsed ----

func test_format_elapsed_zero() -> void:
	var s := _new_session()
	assert_eq(SessionStatsOps.format_elapsed(s), "00:00")

func test_format_elapsed_seconds_only() -> void:
	var s := _new_session()
	s.elapsed_seconds = 45.0
	assert_eq(SessionStatsOps.format_elapsed(s), "00:45")

func test_format_elapsed_minutes_and_seconds() -> void:
	var s := _new_session()
	s.elapsed_seconds = 83.0
	assert_eq(SessionStatsOps.format_elapsed(s), "01:23")

func test_format_elapsed_59_minutes_59_seconds() -> void:
	var s := _new_session()
	s.elapsed_seconds = 3599.0
	assert_eq(SessionStatsOps.format_elapsed(s), "59:59")

func test_format_elapsed_over_one_hour() -> void:
	var s := _new_session()
	s.elapsed_seconds = 3661.0
	assert_eq(SessionStatsOps.format_elapsed(s), "1:01:01")

func test_format_elapsed_truncates_fractional() -> void:
	var s := _new_session()
	s.elapsed_seconds = 61.9
	assert_eq(SessionStatsOps.format_elapsed(s), "01:01")
