class_name ReviveZone
extends Interactable
## Lets the partner revive a downed hero by holding the context button (ARCHITECTURE §6.2).

var _hero: Protagonist


func setup(hero: Protagonist) -> void:
	_hero = hero


func can_interact(actor: Protagonist) -> bool:
	return enabled and _hero != null and actor != _hero and _hero.is_downed()


func interact(actor: Protagonist) -> void:
	super(actor)
	_hero.revive()
