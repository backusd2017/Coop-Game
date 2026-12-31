extends ProtagonistState
## Veil Lantern held up: see the Unseen Realm and steady whatever the beam touches. Raised and
## lowered with the item button, so it stays up when the player swaps to the other hero.


func enter(_msg: Dictionary) -> void:
	actor.veil_lantern.raise()
	actor.visual.play_hook(&"cast_channel")


func exit() -> void:
	actor.veil_lantern.lower()


func physics_update(delta: float) -> void:
	actor.accelerate_planar(
			actor.intent.move_world.limit_length(1.0) * data.charge_speed, data.acceleration, delta)
	var aim: Vector3 = actor.intent.aim_point
	actor.face_towards(aim - actor.global_position, data.turn_rate_deg, delta)
	actor.apply_gravity(delta)
	actor.move_body()
	actor.veil_lantern.aim_at(aim)
	if not actor.is_on_floor():
		transition_to(&"Fall")
	elif intent().consume(&"use_item") or not actor.lumen.spend(VeilLantern.LUMEN_PER_S * delta):
		transition_to(grounded_state())
	else:
		try_button_action()
