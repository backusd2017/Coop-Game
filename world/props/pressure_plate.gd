class_name PressurePlate
extends HoldPoint
## A [HoldPoint] that does something while a hero stands on it.

signal activated
signal deactivated

var is_pressed: bool = false


func _physics_process(delta: float) -> void:
	super(delta)
	var occupied: bool = is_occupied()
	if occupied == is_pressed:
		return
	is_pressed = occupied
	if is_pressed:
		activated.emit()
	else:
		deactivated.emit()
