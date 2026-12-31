extends GutTest
## Lock-on scoring, companion decisions, command wheel and button names (pure logic).


func _score(offset: Vector3, hostile: bool = true) -> float:
	return LockOnScoring.score(offset, Vector3.FORWARD, 15.0, 0.0, hostile)


func test_out_of_range_or_view_is_never_chosen() -> void:
	assert_eq(_score(Vector3(0, 0, -16)), INF)
	assert_eq(_score(Vector3(0, 0, 5)), INF, "behind the camera")
	assert_eq(_score(Vector3(-5, 0, -1)), INF, "outside the 70 degree cone")


func test_centred_and_near_targets_win() -> void:
	assert_lt(_score(Vector3(0, 0, -6)), _score(Vector3(4, 0, -6)))
	assert_lt(_score(Vector3(0, 0, -4)), _score(Vector3(0, 0, -10)))


func test_enemies_outrank_objects() -> void:
	assert_lt(_score(Vector3(5, 0, -10), true), _score(Vector3(0, 0, -3), false))


func test_companion_priorities() -> void:
	var a: Dictionary = CompanionPlanner.Activity
	assert_eq(CompanionPlanner.choose(true, true, 5.0, false, true), a[&"REVIVE_PARTNER"])
	assert_eq(CompanionPlanner.choose(true, false, 40.0, false, true), a[&"HOLD_POSITION"])
	assert_eq(CompanionPlanner.choose(false, false, 26.0, false, true), a[&"REGROUP"])
	assert_eq(CompanionPlanner.choose(false, false, 5.0, true, false), a[&"REGROUP"])
	assert_eq(CompanionPlanner.choose(false, false, 5.0, false, true), a[&"ASSIST_COMBAT"])
	assert_eq(CompanionPlanner.choose(false, false, 5.0, false, false), a[&"FOLLOW"])


func test_command_wheel_picks_by_direction() -> void:
	assert_eq(CommandWheel.pick(Vector2(0.1, 0.1), 3), -1, "centred")
	assert_eq(CommandWheel.pick(Vector2.UP, 3), 0)
	for i: int in 3:
		assert_eq(CommandWheel.pick(CommandWheel.direction_of(i, 3), 3), i)


func test_button_names_match_the_device() -> void:
	assert_eq(InputGlyphs.label(&"context_action", false), "Ctrl")
	assert_eq(InputGlyphs.label(&"context_action", true), "B")
	assert_eq(InputGlyphs.label(&"context_action", true, InputGlyphs.pad_style("PS5 Controller")), "○")
	assert_eq(InputGlyphs.label(&"context_action", true,
			InputGlyphs.pad_style("Nintendo Switch Pro Controller")), "A")
	assert_eq(InputGlyphs.pad_style("Xbox Series Controller"), InputGlyphs.PadStyle.XBOX)
