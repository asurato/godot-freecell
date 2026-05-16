extends GutTest

func _new_cum() -> CumulativeStatsResource:
	return CumulativeStatsResource.new()

# ---- record_win ----

func test_record_win_increments_played_and_won() -> void:
	var c := _new_cum()
	CumulativeStatsOps.record_win(c)
	assert_eq(c.played, 1)
	assert_eq(c.won, 1)

func test_record_win_twice() -> void:
	var c := _new_cum()
	CumulativeStatsOps.record_win(c)
	CumulativeStatsOps.record_win(c)
	assert_eq(c.played, 2)
	assert_eq(c.won, 2)

# ---- record_loss ----

func test_record_loss_increments_played_only() -> void:
	var c := _new_cum()
	CumulativeStatsOps.record_loss(c)
	assert_eq(c.played, 1)
	assert_eq(c.won, 0)

func test_record_loss_twice() -> void:
	var c := _new_cum()
	CumulativeStatsOps.record_loss(c)
	CumulativeStatsOps.record_loss(c)
	assert_eq(c.played, 2)
	assert_eq(c.won, 0)

# ---- mixed ----

func test_win_and_loss_mixed() -> void:
	var c := _new_cum()
	CumulativeStatsOps.record_win(c)
	CumulativeStatsOps.record_loss(c)
	CumulativeStatsOps.record_win(c)
	assert_eq(c.played, 3)
	assert_eq(c.won, 2)

# ---- format_win_rate ----

func test_format_win_rate_zero_played_returns_dash() -> void:
	var c := _new_cum()
	assert_eq(CumulativeStatsOps.format_win_rate(c), "-")

func test_format_win_rate_all_win() -> void:
	var c := _new_cum()
	c.played = 10
	c.won = 10
	assert_eq(CumulativeStatsOps.format_win_rate(c), "100.0%")

func test_format_win_rate_zero_win() -> void:
	var c := _new_cum()
	c.played = 5
	c.won = 0
	assert_eq(CumulativeStatsOps.format_win_rate(c), "0.0%")

func test_format_win_rate_partial() -> void:
	var c := _new_cum()
	c.played = 10
	c.won = 7
	assert_eq(CumulativeStatsOps.format_win_rate(c), "70.0%")

func test_format_win_rate_rounding() -> void:
	var c := _new_cum()
	c.played = 3
	c.won = 1
	# 1/3 = 33.333... → "33.3%"
	assert_eq(CumulativeStatsOps.format_win_rate(c), "33.3%")
