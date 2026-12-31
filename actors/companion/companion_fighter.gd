class_name CompanionFighter
extends RefCounted
## The AI partner's fighting: picks an enemy, blocks its swings and hits back in short combos.

## Enemies already fighting are joined within this distance of the leader…
const ASSIST_RADIUS_M: float = 12.0
## …and with the Attack order, any enemy within this distance is fair game.
const ORDERED_RADIUS_M: float = 20.0
const LOCK_RANGE_M: float = 5.0
const GUARD_RANGE_M: float = 3.5
const SWING_INTERVAL_S: float = 0.3
const SWINGS_PER_BURST: int = 3
const REST_S: float = 0.9

var _body: Protagonist
var _swing_timer: float = 0.0
var _swings_left: int = SWINGS_PER_BURST


func _init(body: Protagonist) -> void:
	_body = body


## The leader's locked enemy first, else the best enemy near the leader (or null). Prefers ones
## the leader isn't already fighting.
func pick_enemy(leader: Protagonist, ordered_to_attack: bool) -> EnemyBase:
	var locked: LockOnTarget = leader.lock_on.target
	if locked != null and locked.owner is EnemyBase:
		return locked.owner as EnemyBase
	var radius: float = ORDERED_RADIUS_M if ordered_to_attack else ASSIST_RADIUS_M
	var best: EnemyBase = null
	var best_score: float = INF
	for enemy: EnemyBase in _enemies():
		if not ordered_to_attack and not enemy.is_engaged():
			continue
		if enemy.distance_to(leader.global_position) > radius:
			continue
		var score: float = (enemy.distance_to(_body.global_position)
				+ (4.0 if enemy.target == leader else 0.0))
		if score < best_score:
			best = enemy
			best_score = score
	return best


## Nearest enemy within [param radius] of the companion, for defending a held position.
func nearest_enemy(radius: float) -> EnemyBase:
	var best: EnemyBase = null
	var best_distance: float = radius
	for enemy: EnemyBase in _enemies():
		var distance: float = enemy.distance_to(_body.global_position)
		if distance <= best_distance:
			best = enemy
			best_distance = distance
	return best


## One tick against [param enemy]. Returns true if the companion should walk closer.
func fight(enemy: EnemyBase, delta: float) -> bool:
	_swing_timer = maxf(_swing_timer - delta, 0.0)
	var distance: float = enemy.distance_to(_body.global_position)
	if distance <= LOCK_RANGE_M:
		_body.intent.desired_target = enemy.lock_on_target
	if enemy.target == _body and enemy.is_threatening() and distance <= GUARD_RANGE_M:
		_body.intent.set_held(&"shield", true)
		return false
	if distance > _body.data.combo.reach_m:
		return true
	if _swing_timer <= 0.0:
		_body.intent.press(&"attack")
		_swings_left -= 1
		_swing_timer = SWING_INTERVAL_S
		if _swings_left <= 0:
			_swings_left = SWINGS_PER_BURST
			_swing_timer = REST_S
	return false


func _enemies() -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	for node: Node in _body.get_tree().get_nodes_in_group(&"enemies"):
		var enemy: EnemyBase = node as EnemyBase
		if enemy != null and not enemy.is_dead():
			out.append(enemy)
	return out
