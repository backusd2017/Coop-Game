extends EnemyState
## Defeated: falls over, then vanishes or (training dummies) stands back up after a while.

const VANISH_S: float = 1.2


func enter(_msg: Dictionary) -> void:
	actor.target = null
	actor.is_flung = false
	actor.status.clear()
	actor.set_alive(false)
	actor.velocity = Vector3.ZERO
	actor.visual.play_hook(&"death")
	Events.enemy_defeated.emit(data.id, actor.global_position)


func exit() -> void:
	actor.visual.visible = true
	actor.set_alive(true)


func physics_update(_delta: float) -> void:
	if time_in_state < VANISH_S:
		return
	actor.visual.visible = false
	if data.respawn_s <= 0.0:
		actor.queue_free()
	elif time_in_state >= data.respawn_s:
		actor.global_transform = actor.home
		actor.reset_physics_interpolation()
		actor.health.heal(actor.health.max_health)
		transition_to(&"Idle")
