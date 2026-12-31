extends GutTest
## Damage resolution, dodge choice and combo timing (pure logic).


func test_iframes_beat_everything() -> void:
	assert_eq(CombatRules.resolve_defense(true, true, 0.0, Vector3.FORWARD, Vector3.FORWARD),
			DamageInfo.Result.IGNORED)


func test_early_guard_parries_and_late_guard_blocks() -> void:
	assert_eq(CombatRules.resolve_defense(false, true, 0.1, Vector3.FORWARD, Vector3.FORWARD),
			DamageInfo.Result.PARRIED)
	assert_eq(CombatRules.resolve_defense(false, true, 0.5, Vector3.FORWARD, Vector3.FORWARD),
			DamageInfo.Result.BLOCKED)


func test_shield_covers_the_front_120_degrees_only() -> void:
	var inside: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(55.0))
	var outside: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(65.0))
	assert_eq(CombatRules.resolve_defense(false, true, 0.5, Vector3.FORWARD, inside),
			DamageInfo.Result.BLOCKED)
	assert_eq(CombatRules.resolve_defense(false, true, 0.5, Vector3.FORWARD, outside),
			DamageInfo.Result.HIT)


func test_no_guard_is_a_hit() -> void:
	assert_eq(CombatRules.resolve_defense(false, false, 0.0, Vector3.FORWARD, Vector3.FORWARD),
			DamageInfo.Result.HIT)


func test_dodge_follows_the_stick() -> void:
	assert_eq(CombatRules.dodge_for(Vector3.ZERO, Vector3.FORWARD), &"Roll")
	assert_eq(CombatRules.dodge_for(Vector3.FORWARD, Vector3.FORWARD), &"Roll")
	assert_eq(CombatRules.dodge_for(Vector3.LEFT, Vector3.FORWARD), &"SideHop")
	assert_eq(CombatRules.dodge_for(Vector3.RIGHT, Vector3.FORWARD), &"SideHop")
	assert_eq(CombatRules.dodge_for(Vector3.BACK, Vector3.FORWARD), &"Backflip")


func test_attack_step_phases_and_combo_window() -> void:
	var step: AttackStep = AttackStep.new()
	step.windup_s = 0.1
	step.active_s = 0.1
	step.recovery_s = 0.3
	step.combo_window_s = 0.2
	assert_eq(step.phase_at(0.05), AttackStep.Phase.WINDUP)
	assert_eq(step.phase_at(0.15), AttackStep.Phase.ACTIVE)
	assert_eq(step.phase_at(0.3), AttackStep.Phase.RECOVERY)
	assert_eq(step.phase_at(0.6), AttackStep.Phase.DONE)
	assert_false(step.can_chain(0.15), "not while the swing is still hitting")
	assert_true(step.can_chain(0.25))
	assert_false(step.can_chain(0.45), "too late")


func test_charge_levels() -> void:
	var combo: MeleeComboData = MeleeComboData.new()
	assert_eq(combo.charge_level(0.5), 0)
	assert_eq(combo.charge_level(0.6), 1)
	assert_eq(combo.charge_level(1.4), 2)


func test_hurtbox_ignores_friends_and_repeats_of_one_swing() -> void:
	var hurtbox: Hurtbox = autofree(Hurtbox.new())
	hurtbox.faction = DamageInfo.Faction.PLAYER
	hurtbox.resolver = func(_info: DamageInfo) -> DamageInfo.Result: return DamageInfo.Result.HIT
	var info: DamageInfo = DamageInfo.new()
	info.hit_id = 7
	info.faction = DamageInfo.Faction.PLAYER
	assert_eq(hurtbox.take_hit(info), DamageInfo.Result.IGNORED, "no friendly fire")
	info.faction = DamageInfo.Faction.ENEMY
	assert_eq(hurtbox.take_hit(info), DamageInfo.Result.HIT)
	assert_eq(hurtbox.take_hit(info), DamageInfo.Result.IGNORED, "one swing hits once")


func test_health_never_goes_below_zero_and_dies_once() -> void:
	var health: HealthComponent = autofree(HealthComponent.new())
	health.setup(4)
	watch_signals(health)
	var info: DamageInfo = DamageInfo.new()
	info.amount = 10
	health.apply_damage(info)
	health.apply_damage(info)
	assert_eq(health.current, 0)
	assert_signal_emit_count(health, "died", 1)
