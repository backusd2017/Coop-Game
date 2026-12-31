class_name MagicPanel
extends Control
## Bottom-right of a pane: the Dread jar, the hero's three spells with cooldowns, and (Wren) the
## Lumen bar.

const PANEL_SIZE: Vector2 = Vector2(330, 128)
const MARGIN_PX: float = 18.0
const JAR_RADIUS: float = 34.0
const SPELL_RADIUS: float = 23.0
const SPELL_GAP: float = 62.0
const WARNING_S: float = 0.5
const COLOR_BACK: Color = Color(0.1, 0.07, 0.14, 0.8)
const COLOR_LUMEN: Color = Color(1.0, 0.88, 0.5)
const COLOR_WARNING: Color = Color(1.0, 0.35, 0.3)
const COLOR_TIERS: Array[Color] = [
	Color(0.45, 0.3, 0.65), Color(0.55, 0.25, 0.7), Color(0.7, 0.15, 0.6), Color(0.9, 0.1, 0.4)]

var _hero: Protagonist
var _slot: int = 0
var _clock: float = 0.0
## Seconds left of the "can't cast" flash.
var _warning: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -PANEL_SIZE.x - MARGIN_PX
	offset_top = -PANEL_SIZE.y - MARGIN_PX
	offset_right = -MARGIN_PX
	offset_bottom = -MARGIN_PX


func show_hero(hero: Protagonist, slot: int) -> void:
	if _hero != hero:
		if is_instance_valid(_hero):
			_hero.spells.cast_failed.disconnect(_on_cast_failed)
		if hero != null:
			hero.spells.cast_failed.connect(_on_cast_failed)
		_warning = 0.0
	_hero = hero
	_slot = slot
	visible = hero != null


func _process(delta: float) -> void:
	_clock += delta
	_warning = maxf(_warning - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if _hero == null:
		return
	_draw_jar(Vector2(PANEL_SIZE.x - JAR_RADIUS - 12.0, 66.0))
	var spells: Array[SpellData] = _hero.spells.spells
	for i: int in spells.size():
		_draw_spell(Vector2(SPELL_RADIUS + 34.0 + i * SPELL_GAP, 66.0), spells[i], i == _hero.spells.selected)
	var selected: SpellData = _hero.spells.current()
	if selected != null:
		var text: String = "[%s] %s" % [InputGlyphs.for_slot(&"cast_spell", _slot), selected.display_name]
		_text(Vector2(0.0, 32.0), text, 236.0, 18, COLOR_WARNING if _warning > 0.0 else Color.WHITE)
	if _hero.lumen.enabled:
		var bar: Rect2 = Rect2(34.0, 104.0, 172.0, 11.0)
		draw_rect(bar.grow(2.0), COLOR_BACK)
		bar.size.x *= _hero.lumen.value / _hero.lumen.maximum
		draw_rect(bar, COLOR_WARNING if _warning > 0.0 else COLOR_LUMEN)


## A jar of ink that fills with Dread and sloshes harder the worse things get.
func _draw_jar(center: Vector2) -> void:
	var tier: int = _hero.dread.tier
	draw_circle(center, JAR_RADIUS, COLOR_BACK)
	var fill: float = _hero.dread.value / DreadComponent.MAXIMUM
	if fill > 0.0:
		var level: float = center.y + JAR_RADIUS - fill * JAR_RADIUS * 2.0
		var surface: PackedVector2Array = []
		for i: int in 13:
			var x: float = center.x - JAR_RADIUS + JAR_RADIUS * 2.0 * i / 12.0
			surface.append(Vector2(x, level + sin(_clock * (2.0 + tier) + i * 0.9) * (0.6 + tier)))
		surface.append(center + Vector2(JAR_RADIUS, JAR_RADIUS + 6.0))
		surface.append(center + Vector2(-JAR_RADIUS, JAR_RADIUS + 6.0))
		for part: PackedVector2Array in Geometry2D.intersect_polygons(_circle(center, JAR_RADIUS - 2.0), surface):
			draw_colored_polygon(part, COLOR_TIERS[tier])
	draw_arc(center, JAR_RADIUS, 0.0, TAU, 32, Color(0.8, 0.75, 0.9, 0.8), 2.0, true)
	_text(center + Vector2(-JAR_RADIUS, 6.0), str(roundi(_hero.dread.value)), JAR_RADIUS * 2.0, 18, Color.WHITE)
	_text(center + Vector2(-45.0, JAR_RADIUS + 20.0), DreadConfig.TIER_NAMES[tier], 90.0, 14, Color.WHITE)


func _draw_spell(center: Vector2, spell: SpellData, is_selected: bool) -> void:
	draw_circle(center, SPELL_RADIUS, COLOR_BACK)
	draw_circle(center, SPELL_RADIUS - 6.0, Color(spell.color, 1.0 if is_selected else 0.45))
	var left: float = _hero.spells.cooldown_left(spell)
	if left > 0.0:
		var share: float = clampf(left / spell.cooldown_s, 0.0, 1.0)
		draw_arc(center, SPELL_RADIUS * 0.5, -PI / 2.0, -PI / 2.0 + TAU * share, 24,
				Color(0.05, 0.03, 0.08, 0.8), SPELL_RADIUS)
	if is_selected:
		draw_arc(center, SPELL_RADIUS, 0.0, TAU, 28, COLOR_WARNING if _warning > 0.0 else Color.WHITE, 3.0, true)


func _circle(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in 32:
		points.append(center + Vector2.from_angle(TAU * i / 32.0) * radius)
	return points


func _text(at: Vector2, text: String, width: float, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 6, Color(0.08, 0.06, 0.1))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


func _on_cast_failed(_spell: SpellData, _reason: StringName) -> void:
	_warning = WARNING_S
