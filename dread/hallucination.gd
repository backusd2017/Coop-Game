class_name Hallucination
extends Node3D
## A thing only its victim can see. Drifts at them and bites for a little real damage and Dread.
## Dodging, blocking or a Kinetic Ward deals with it.

const SPEED: float = 2.6
const LIFETIME_S: float = 7.0
const BITE_RADIUS_M: float = 0.8
const DAMAGE: int = 1
const DREAD: float = 4.0

var victim: Protagonist

var _age: float = 0.0


func _ready() -> void:
	add_to_group(&"hostile_projectiles")
	RenderLayerTag.apply(self, Layers.private_render_layer(victim.character_id()))


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME_S or victim.is_downed() or victim.dread.tier < HallucinationDirector.TIER:
		queue_free()
		return
	var offset: Vector3 = victim.global_position + Vector3.UP - global_position
	if offset.length() <= BITE_RADIUS_M:
		_bite()
		return
	global_position += offset.normalized() * SPEED * delta
	if absf(offset.normalized().y) < 0.99:
		look_at(global_position + offset, Vector3.UP)


func _bite() -> void:
	var info: DamageInfo = DamageInfo.new()
	info.amount = DAMAGE
	info.type = DamageInfo.DamageType.VOID
	info.source = self
	info.faction = DamageInfo.Faction.ENEMY
	info.dread_inflicted = DREAD
	info.hit_id = DamageInfo.new_hit_id()
	victim.hurtbox.take_hit(info)
	queue_free()
