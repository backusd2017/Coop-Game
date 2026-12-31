class_name CommandWheel
extends RefCounted
## Pure selection math for the companion command wheel (unit tested). Option 0 sits at the top;
## the rest follow clockwise.

const DEADZONE: float = 0.45


## Option pointed at by [param aim] (x right, y down), or -1 when it is centred.
static func pick(aim: Vector2, option_count: int) -> int:
	if aim.length() < DEADZONE:
		return -1
	var sector: float = TAU / option_count
	var clockwise_from_top: float = fposmod(atan2(aim.x, -aim.y), TAU)
	return int(roundf(clockwise_from_top / sector)) % option_count


## Unit direction (x right, y down) of [param index] on the wheel.
static func direction_of(index: int, option_count: int) -> Vector2:
	return Vector2.UP.rotated(TAU / option_count * index)
