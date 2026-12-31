class_name HeroCombat
extends Node
## A hero's side of combat: guarding, taking hits, hit-stop, going down and being revived
## (ARCHITECTURE §6.2, §9). States decide when to guard or swing; this decides what a hit does.

## No damage for this long after being hurt, so a crowd can't juggle a hero.
const MERCY_S: float = 0.7
const REVIVE_MERCY_S: float = 1.5
## Quarter-hearts restored by a revive (one heart).
const REVIVE_HEALTH: int = 4
const COLOR_HURT: Color = Color(1.0, 0.2, 0.15)
const COLOR_PARRY: Color = Color(1.0, 1.0, 0.85)

var guarding: bool = false

var _hero: Protagonist
var _guard_age: float = 0.0
var _mercy: float = 0.0
var _hit_stop: float = 0.0


func setup(hero: Protagonist) -> void:
	_hero = hero
	hero.health.setup(hero.data.max_health)
	hero.hurtbox.resolver = _resolve_hit
	hero.hitbox.hit_landed.connect(_on_hit_landed)


## Advances timers. Returns true while the hero is frozen by hit-stop.
func tick(delta: float) -> bool:
	if _hit_stop > 0.0:
		_hit_stop -= delta
		if _hit_stop <= 0.0:
			_hero.visual.set_frozen(false)
		return true
	_mercy = maxf(_mercy - delta, 0.0)
	if guarding:
		_guard_age += delta
	return false


func raise_guard() -> void:
	guarding = true
	_guard_age = 0.0


func lower_guard() -> void:
	guarding = false


## Gets a downed hero back up at one heart.
func revive() -> void:
	if not _hero.is_downed():
		return
	_hero.health.heal(REVIVE_HEALTH)
	_mercy = REVIVE_MERCY_S
	_hero.state_machine.transition_to(&"Idle")
	_hero.revived.emit()


## Damage nobody dealt (Unmoored): no knockback, no blocking.
func suffer(amount: int) -> void:
	var info: DamageInfo = DamageInfo.new()
	info.amount = amount
	_hero.health.apply_damage(info)
	_hero.visual.flash(COLOR_HURT, 0.3)
	_rumble(0.3, 0.3, 0.15)
	if _hero.health.is_dead():
		_go_down()


## Full health and back on their feet (room reset).
func restore() -> void:
	_hero.health.heal(_hero.health.max_health)
	_mercy = REVIVE_MERCY_S
	_hero.state_machine.transition_to(&"Idle")


func _resolve_hit(info: DamageInfo) -> DamageInfo.Result:
	if _hero.is_downed():
		return DamageInfo.Result.IGNORED
	var to_attacker: Vector3 = info.source.global_position - _hero.global_position
	var result: DamageInfo.Result = CombatRules.resolve_defense(
			_hero.invulnerable or _mercy > 0.0, guarding, _guard_age, _hero.forward(), to_attacker)
	match result:
		DamageInfo.Result.PARRIED:
			_hero.visual.play_hook(&"parry", -1.0, 0.3)
			_hero.visual.flash(COLOR_PARRY, 0.25)
			_freeze(CombatRules.HIT_STOP_S)
			_rumble(0.6, 0.2, 0.12)
		DamageInfo.Result.BLOCKED:
			_hero.visual.play_hook(&"shield_impact", -1.0, 0.2)
			_hero.velocity += info.knockback
			_rumble(0.3, 0.3, 0.1)
		DamageInfo.Result.HIT:
			_take_damage(info)
	return result


func _take_damage(info: DamageInfo) -> void:
	_hero.health.apply_damage(info)
	_hero.dread.add(info.dread_inflicted)
	_hero.visual.flash(COLOR_HURT, 0.3)
	_freeze(CombatRules.HIT_STOP_S)
	_rumble(0.5, 0.8, 0.2)
	if _hero.health.is_dead():
		_go_down()
	else:
		_mercy = MERCY_S
		_hero.state_machine.transition_to(&"Hurt", {&"knockback": info.knockback})


func _go_down() -> void:
	_hero.state_machine.transition_to(&"Downed")
	_hero.downed.emit()


func _on_hit_landed(_hurtbox: Hurtbox, info: DamageInfo) -> void:
	if info.result == DamageInfo.Result.HIT:
		_freeze(CombatRules.HIT_STOP_S)
		_rumble(0.4, 0.3, 0.08)


func _freeze(seconds: float) -> void:
	_hit_stop = seconds
	_hero.visual.set_frozen(true)


func _rumble(weak: float, strong: float, seconds: float) -> void:
	if _hero.is_human_controlled():
		InputManager.rumble(_hero.controller_slot, weak, strong, seconds)
