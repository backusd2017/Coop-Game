class_name PlayerHUD
extends Control
## Per-pane HUD overlay (ARCHITECTURE §21). Sits beside the SubViewportContainer, so the
## Dread post-process never distorts it. Phase 1: who you are, your devices, partner status.

const MARGIN_PX: int = 18

var _swatch: ColorRect
var _name_label: Label
var _device_label: Label
var _hint_label: Label
var _partner_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


## Shows which hero this pane follows.
func show_character(hero: Protagonist, slot: int) -> void:
	if hero == null:
		_name_label.text = "P%d" % (slot + 1)
		return
	_name_label.text = "P%d · %s" % [slot + 1, hero.display_name()]
	var material: StandardMaterial3D = hero.data.greybox_material as StandardMaterial3D
	_swatch.color = material.albedo_color if material != null else Color.WHITE


func show_device(text: String) -> void:
	_device_label.text = text


func show_hint(text: String) -> void:
	_hint_label.text = text
	_hint_label.visible = not text.is_empty()


## Solo only: the AI partner's status line. Empty hides it.
func show_partner(text: String) -> void:
	_partner_label.text = text
	_partner_label.visible = not text.is_empty()


func _build() -> void:
	var top: VBoxContainer = VBoxContainer.new()
	top.position = Vector2(MARGIN_PX, MARGIN_PX)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	top.add_child(row)
	_swatch = ColorRect.new()
	_swatch.custom_minimum_size = Vector2(22, 22)
	row.add_child(_swatch)
	_name_label = _make_label(26)
	row.add_child(_name_label)

	_device_label = _make_label(16)
	_device_label.modulate = Color(1, 1, 1, 0.75)
	top.add_child(_device_label)
	_hint_label = _make_label(15)
	_hint_label.modulate = Color(1, 0.95, 0.8, 0.85)
	top.add_child(_hint_label)

	_partner_label = _make_label(18)
	_partner_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_partner_label.position = Vector2(MARGIN_PX, -MARGIN_PX - 28)
	_partner_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_partner_label)


func _make_label(font_size: int) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_outline_color", Color(0.08, 0.06, 0.1))
	label.add_theme_constant_override(&"outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
