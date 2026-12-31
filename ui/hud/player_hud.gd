class_name PlayerHUD
extends Control
## Per-pane HUD overlay (ARCHITECTURE §21). Sits beside the SubViewportContainer, so the
## Dread post-process never distorts it. Shows hearts, magic, prompts, lock-on letterbox bars, the
## command wheel and (solo) the partner's status.

const MARGIN_PX: int = 18
const LETTERBOX_FRACTION: float = 0.07
const LETTERBOX_SHARPNESS: float = 12.0

var _hero: Protagonist
var _partner: Protagonist
var _slot: int = 0

var _swatch: ColorRect
var _name_label: Label
var _hearts: HeartRow
var _device_label: Label
var _hint_label: Label
var _partner_box: VBoxContainer
var _partner_label: Label
var _partner_hearts: HeartRow
var _prompt_box: VBoxContainer
var _prompt_label: Label
var _prompt_bar: ProgressBar
var _bars: Array[ColorRect] = []
var _letterbox: float = 0.0
var _wheel: CommandWheelView
var _magic: MagicPanel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func _process(delta: float) -> void:
	var engaged: bool = _hero != null and _hero.lock_on.is_engaged()
	_letterbox = lerpf(_letterbox, 1.0 if engaged else 0.0, 1.0 - exp(-LETTERBOX_SHARPNESS * delta))
	var height: float = size.y * LETTERBOX_FRACTION * _letterbox
	_bars[0].size = Vector2(size.x, height)
	_bars[1].size = Vector2(size.x, height)
	_bars[1].position = Vector2(0.0, size.y - height)
	_device_label.self_modulate.a = 1.0 - _letterbox
	_hint_label.self_modulate.a = 1.0 - _letterbox
	if _hero != null:
		_hearts.show_health(_hero.health.current, _hero.health.max_health)
		_refresh_prompt()
	if _partner != null:
		_partner_hearts.show_health(_partner.health.current, _partner.health.max_health)


## Shows which hero this pane follows.
func show_character(hero: Protagonist, slot: int) -> void:
	_hero = hero
	_slot = slot
	_hearts.visible = hero != null
	_prompt_box.visible = false
	_magic.show_hero(hero, slot)
	if hero == null:
		_name_label.text = "P%d" % (slot + 1)
		return
	_name_label.text = "P%d · %s" % [slot + 1, hero.display_name()]
	var material: StandardMaterial3D = hero.data.greybox_material as StandardMaterial3D
	_swatch.color = material.albedo_color if material != null else Color.WHITE


func show_commands(commands: CompanionCommandInput) -> void:
	_wheel.commands = commands


func show_device(text: String) -> void:
	_device_label.text = text


func show_hint(text: String) -> void:
	_hint_label.text = text
	_hint_label.visible = not text.is_empty()


## Solo only: the AI partner's status. Null hides it.
func show_partner(partner: Protagonist, text: String) -> void:
	_partner = partner
	_partner_label.text = text
	_partner_box.visible = partner != null


func _refresh_prompt() -> void:
	var text: String = ""
	var progress: float = 0.0
	var focus: Interactable = _hero.sensor.focus
	if _hero.is_downed():
		text = "You're down! Your partner can revive you"
		progress = _hero.revive_zone.progress
		if not Session.is_coop():
			text += "\n[%s] Switch hero" % InputGlyphs.for_slot(&"swap_character", _slot)
	elif focus != null:
		var verb: String = "Hold to %s" % focus.prompt.to_lower() if focus.hold_s > 0.0 else focus.prompt
		text = "[%s] %s" % [InputGlyphs.for_slot(&"context_action", _slot), verb]
		progress = focus.progress
	_prompt_box.visible = not text.is_empty()
	_prompt_label.text = text
	_prompt_bar.visible = progress > 0.0
	_prompt_bar.value = progress


func _build() -> void:
	for i: int in 2:
		var bar: ColorRect = ColorRect.new()
		bar.color = Color(0.03, 0.02, 0.04)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		_bars.append(bar)

	var top: VBoxContainer = _make_column(Vector2(MARGIN_PX, MARGIN_PX))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	top.add_child(row)
	_swatch = ColorRect.new()
	_swatch.custom_minimum_size = Vector2(22, 22)
	row.add_child(_swatch)
	_name_label = _make_label(26)
	row.add_child(_name_label)
	_hearts = HeartRow.new()
	top.add_child(_hearts)
	_device_label = _make_label(16)
	_device_label.modulate = Color(1, 1, 1, 0.75)
	top.add_child(_device_label)
	_hint_label = _make_label(15)
	_hint_label.modulate = Color(1, 0.95, 0.8, 0.85)
	top.add_child(_hint_label)

	_partner_box = _make_column(Vector2.ZERO)
	_partner_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_partner_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_partner_box.offset_left = MARGIN_PX
	_partner_box.offset_bottom = -MARGIN_PX
	_partner_label = _make_label(18)
	_partner_box.add_child(_partner_label)
	_partner_hearts = HeartRow.new()
	_partner_hearts.heart_scale = 0.65
	_partner_box.add_child(_partner_hearts)

	_prompt_box = _make_column(Vector2.ZERO)
	_prompt_box.anchor_left = 0.5
	_prompt_box.anchor_right = 0.5
	_prompt_box.anchor_top = 0.78
	_prompt_box.anchor_bottom = 0.78
	_prompt_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_label = _make_label(24)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_box.add_child(_prompt_label)
	_prompt_bar = ProgressBar.new()
	_prompt_bar.max_value = 1.0
	_prompt_bar.step = 0.0
	_prompt_bar.show_percentage = false
	_prompt_bar.custom_minimum_size = Vector2(220, 12)
	_prompt_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_box.add_child(_prompt_bar)

	_magic = MagicPanel.new()
	add_child(_magic)
	_wheel = CommandWheelView.new()
	add_child(_wheel)


func _make_column(at: Vector2) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.position = at
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	return column


func _make_label(font_size: int) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_outline_color", Color(0.08, 0.06, 0.1))
	label.add_theme_constant_override(&"outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
