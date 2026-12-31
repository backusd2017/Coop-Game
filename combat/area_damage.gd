class_name AreaDamage
extends RefCounted
## Blast damage against every enemy in a radius (synergies).


static func hit_enemies(tree: SceneTree, source: Node3D, center: Vector3, radius: float,
		amount: int, type: DamageInfo.DamageType, knockback: float) -> void:
	var hit_id: int = DamageInfo.new_hit_id()
	for enemy: EnemyBase in EnemyBase.within(tree, center, radius):
		var info: DamageInfo = DamageInfo.new()
		info.amount = amount
		info.type = type
		info.source = source
		info.faction = DamageInfo.Faction.PLAYER
		info.stagger_power = 2.0
		info.hit_id = hit_id
		var away: Vector3 = enemy.global_position - center
		info.knockback = Vector3(away.x, 0.0, away.z).normalized() * knockback
		enemy.hurtbox.take_hit(info)
