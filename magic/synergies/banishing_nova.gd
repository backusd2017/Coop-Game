class_name BanishingNova
extends SynergyResult
## Kinetic Ward + Spectral Flame: a blast of clean light that hurts enemies, breaks Void Barriers
## and calms heroes inside it.

const RADIUS_M: float = 6.0
const DAMAGE: int = 6
const KNOCKBACK: float = 7.0
const DREAD_CLEANSED: float = 15.0
const COLOR: Color = Color(1.0, 0.95, 0.75)


func configure(primer: SpellEntity, _complement: SpellEntity) -> void:
	AreaDamage.hit_enemies(get_tree(), primer.caster, global_position, RADIUS_M, DAMAGE,
			DamageInfo.DamageType.BANISH, KNOCKBACK)
	for node: Node in get_tree().get_nodes_in_group(&"void_barriers"):
		var barrier: VoidBarrier = node as VoidBarrier
		if barrier != null and barrier.distance_to(global_position) <= RADIUS_M:
			barrier.shatter()
	for hero: Protagonist in Session.party:
		if hero.global_position.distance_to(global_position) <= RADIUS_M:
			hero.dread.reduce(DREAD_CLEANSED)
	BurstFx.spawn(get_parent(), global_position + Vector3.UP, RADIUS_M, COLOR, 0.6)
	queue_free()
