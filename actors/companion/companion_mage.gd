class_name CompanionMage
extends RefCounted
## The AI partner's half of a synergy (ARCHITECTURE §10): casts the spell that combines with the
## leader's, either first (prime) or onto a spell the leader already has out (detonate).

enum Job {
	NONE,
	## Cast first, then the leader finishes it.
	PRIME,
	## Its spell is too brief to go first: wait for the leader's, then detonate.
	WAIT,
	DETONATE,
}

const TIMEOUT_S: float = 6.0
## After walking this long, cast from wherever it got to.
const APPROACH_S: float = 2.5
## How close to the aim point a spell cast at its own feet should be.
const AT_FEET_REACH_M: float = 2.5
const PRESS_RETRY_S: float = 0.4
## Aiming closer to the leader's anchor than this would make a pointless bridge.
const MIN_LINK_M: float = 3.0
const DEFAULT_LINK_M: float = 8.0

var job: Job = Job.NONE
## Where to walk before casting; infinite = stay put.
var goal: Vector3 = Vector3.INF

var _body: Protagonist
var _leader: Protagonist
var _spell: SpellData
var _aim: Vector3 = Vector3.ZERO
var _left: float = 0.0
var _approach_left: float = 0.0
var _has_cast: bool = false


func _init(body: Protagonist) -> void:
	_body = body
	_body.spells.spell_cast.connect(_on_spell_cast)


## Starts a synergy with [param leader]. [param prime_only] ignores spells the leader has out.
## Returns what to tell the player.
func order(leader: Protagonist, prime_only: bool) -> String:
	cancel()
	_leader = leader
	_aim = leader.intent.aim_point
	var out: SpellEntity = null if prime_only else _leader_spell()
	var base: SpellData = out.spell if out != null else leader.spells.current()
	var match_spell: SpellData = partner_spell(base)
	if match_spell == null:
		return "No spell to combine"
	match _body.spells.failure_reason(match_spell):
		&"cooldown":
			return "%s isn't ready yet" % match_spell.display_name
		&"lumen":
			return "Not enough Lumen for %s" % match_spell.display_name
	if out != null:
		_start(Job.DETONATE, match_spell)
		return "%s!" % match_spell.display_name
	if match_spell.can_prime:
		_start(Job.PRIME, match_spell)
		return "%s! Finish it with %s" % [match_spell.display_name, base.display_name]
	_start(Job.WAIT, match_spell)
	return "Ready! Cast %s" % base.display_name


## The spell this hero knows that combines with [param other], or null.
func partner_spell(other: SpellData) -> SpellData:
	if other != null:
		for spell: SpellData in _body.spells.spells:
			if SynergyResolver.find(spell.tags, other.tags) != null:
				return spell
	return null


func cancel() -> void:
	if job != Job.NONE:
		_body.intent.set_held(&"cast_spell", false)
	job = Job.NONE
	goal = Vector3.INF


func activity() -> CompanionPlanner.Activity:
	match job:
		Job.PRIME:
			return CompanionPlanner.Activity.PRIME_SYNERGY
		Job.DETONATE:
			return CompanionPlanner.Activity.DETONATE_SYNERGY
	return CompanionPlanner.Activity.IDLE


## Advances the current job by one tick.
func tick(delta: float) -> void:
	goal = Vector3.INF
	if job == Job.NONE:
		return
	_left -= delta
	if _left <= 0.0:
		cancel()
		return
	if job != Job.PRIME:
		var out: SpellEntity = _leader_spell()
		if out != null and partner_spell(out.spell) == _spell:
			job = Job.DETONATE
			_aim = _aim_at(out)
		elif job == Job.DETONATE:
			cancel()
			return
		else:
			return
	_cast(delta)


func _start(new_job: Job, spell: SpellData) -> void:
	job = new_job
	_spell = spell
	_left = TIMEOUT_S
	_approach_left = APPROACH_S
	_has_cast = false


func _cast(delta: float) -> void:
	var intent: CharacterIntent = _body.intent
	intent.aim_point = _aim
	if _has_cast:
		# A channelled spell stays up until it is used or time runs out.
		if not _spell.channeled or _body.spells.active_entity(_spell) == null:
			cancel()
		return
	_approach_left -= delta
	var reach: float = _spell.max_range_m if _spell.max_range_m > 0.0 else AT_FEET_REACH_M
	var distance: float = Vector2(_aim.x - _body.global_position.x, _aim.z - _body.global_position.z).length()
	if distance > reach and _approach_left > 0.0:
		goal = _aim
		return
	_body.spells.select(_body.spells.spells.find(_spell))
	var ignored: bool = (intent.held_time(&"cast_spell") > PRESS_RETRY_S
			and _body.state_machine.current_name() != &"Cast")
	intent.set_held(&"cast_spell", not ignored)


## The leader's spell that is out right now and could be combined, or null.
func _leader_spell() -> SpellEntity:
	for spell: SpellData in _leader.spells.spells:
		var entity: SpellEntity = _leader.spells.active_entity(spell)
		if entity != null and partner_spell(spell) != null:
			return entity
	return null


## Spells that link over a distance go where the leader looked; the rest go onto the other spell.
func _aim_at(out: SpellEntity) -> Vector3:
	var recipe: SynergyRecipe = SynergyResolver.find(out.spell.tags, _spell.tags)
	if recipe.link_range_m <= 0.0:
		return out.focus_point()
	if _aim.distance_to(out.global_position) < MIN_LINK_M:
		return out.global_position + _leader.forward() * DEFAULT_LINK_M
	return _aim


func _on_spell_cast(spell: SpellData, _entity: SpellEntity) -> void:
	if spell == _spell:
		_has_cast = true
