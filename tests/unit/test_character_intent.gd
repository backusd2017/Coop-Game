extends GutTest
## CharacterIntent: held state, buffered presses and clearing.

var intent: CharacterIntent


func before_each() -> void:
	intent = CharacterIntent.new()


func test_rising_edge_is_buffered_and_consumed_once() -> void:
	intent.set_held(&"attack", true)
	assert_true(intent.consume(&"attack"))
	assert_false(intent.consume(&"attack"), "a press can only be consumed once")


func test_holding_does_not_repress() -> void:
	intent.set_held(&"attack", true)
	assert_true(intent.consume(&"attack"))
	intent.advance(0.016)
	intent.set_held(&"attack", true)
	assert_false(intent.consume(&"attack"))


func test_sync_held_is_not_a_press() -> void:
	intent.sync_held(&"context_action", true)
	assert_true(intent.is_held(&"context_action"))
	intent.set_held(&"context_action", true)
	assert_false(intent.consume(&"context_action"), "already down, so no press")
	intent.set_held(&"context_action", false)
	intent.set_held(&"context_action", true)
	assert_true(intent.consume(&"context_action"), "a fresh press counts again")


func test_buffer_expires() -> void:
	intent.set_held(&"context_action", true)
	intent.advance(0.2)
	assert_false(intent.consume(&"context_action", 0.15))


func test_buffer_window_inclusive() -> void:
	intent.set_held(&"context_action", true)
	intent.advance(0.1)
	assert_true(intent.peek(&"context_action", 0.15))
	assert_true(intent.consume(&"context_action", 0.15))


func test_held_time_tracks_clock() -> void:
	intent.set_held(&"attack", true)
	intent.advance(0.5)
	intent.set_held(&"attack", true)
	assert_almost_eq(intent.held_time(&"attack"), 0.5, 0.0001)
	intent.set_held(&"attack", false)
	assert_eq(intent.held_time(&"attack"), 0.0)


func test_press_without_hold_for_ai() -> void:
	intent.press(&"cast_spell")
	assert_false(intent.is_held(&"cast_spell"))
	assert_true(intent.consume(&"cast_spell"))


func test_clear_drops_everything() -> void:
	intent.move_world = Vector3.FORWARD
	intent.set_held(&"shield", true)
	intent.clear()
	assert_eq(intent.move_world, Vector3.ZERO)
	assert_false(intent.is_held(&"shield"))
	assert_false(intent.consume(&"shield"))
