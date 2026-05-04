extends "res://addons/gut/test.gd"


func test_gut_runs():
	assert_true(true, "Gut should run a trivial test")


func test_arithmetic_works():
	assert_eq(1 + 1, 2)
