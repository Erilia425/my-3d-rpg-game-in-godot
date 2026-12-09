extends Node
## Player combat: attack input, stamina cost, swing animation, and a placeholder
## death rule.
##
## Lives beside `player_controller.gd` instead of inside it so the controller
## stays about movement and cameras. See AGENTS.md section 4.1.

## Stamina spent per swing.
@export var stamina_cost: float = 12.0

const SWING := preload("res://assets/audio/sfx/sword_swing.wav")
const HIT := preload("res://assets/audio/sfx/melee_hit.wav")

var _swing_audio: AudioStreamPlayer

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _attack: AttackComponent = get_parent().get_node("%AttackComponent")
@onready var _health: HealthComponent = get_parent().get_node("%HealthComponent")
@onready var _stats: StatsComponent = get_parent().get_node("%StatsComponent")
@onready var _equipment: EquipmentComponent = get_parent().get_node("%EquipmentComponent")

var _spawn_position := Vector3.ZERO
## The AttackComponent's default reach, captured once so a spear can extend it
## without permanently changing every later swing.
var _base_reach := 2.4
## Every fourth swing is the "charged" swing Heavy Strikes speaks about.
var _swing_count := 0
## Holding `heavy_attack` is the real charged strike once the skill is owned.
const CHARGE_MIN_SECONDS := 0.45
const CHARGE_MAX_SECONDS := 1.2
const HEAVY_EXTRA_STAMINA := 10.0
var _charging := false
var _charge_time := 0.0


func _ready() -> void:
	_spawn_position = _player.global_position
	_base_reach = _attack.reach
	_health.died.connect(_on_died)
	_attack.hit_landed.connect(_on_hit_landed)

	_swing_audio = AudioStreamPlayer.new()
	_swing_audio.name = "SwingAudio"
	_swing_audio.stream = AudioLibrary.resolve("sword_swing", SWING)
	_swing_audio.volume_db = -6.0
	_swing_audio.bus = &"SFX"
	add_child(_swing_audio)


func _unhandled_input(event: InputEvent) -> void:
	if Game.state != Game.State.PLAYING or _health.is_dead():
		return
	if _player.is_ui_blocked():
		return

	if event.is_action_pressed("heavy_attack"):
		_charging = true
		_charge_time = 0.0
		Events.charge_changed.emit(0.0)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_released("heavy_attack") and _charging:
		var held := _charge_time
		_charging = false
		Events.charge_changed.emit(0.0)
		if held >= CHARGE_MIN_SECONDS:
			# Holding the key is the practice, even before the skill is owned.
			Progression.record_practice(Progression.PRACTICE_HEAVY)
			if Progression.has_skill(Progression.SKILL_HEAVY_STRIKES):
				_try_charged(held)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("attack"):
		# A gun in the main hand fires on the ordinary attack button. Holding
		# right-click still aims; left-click now shoots instead of swinging an
		# empty hand, which is what a revolver in the hand should do.
		var gun := _equipment.get_active_ranged()
		if gun != null and gun.id == &"item.gun":
			var ranged := _player.get_node_or_null("PlayerRanged")
			if ranged != null and bool(ranged.call("try_fire")):
				get_viewport().set_input_as_handled()
				return
		if try_attack():
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _charging and Game.state == Game.State.PLAYING:
		_charge_time = minf(_charge_time + delta, CHARGE_MAX_SECONDS)
		Events.charge_changed.emit(clampf(
			(_charge_time - CHARGE_MIN_SECONDS) / (CHARGE_MAX_SECONDS - CHARGE_MIN_SECONDS),
			0.0, 1.0
		))


## Swings if stamina allows. Returns true when a swing happened.
func try_attack() -> bool:
	var multiplier := 1.0
	var heavy_rank := Progression.get_skill_level(Progression.SKILL_HEAVY_STRIKES)
	_swing_count += 1
	if heavy_rank > 0 and _swing_count % 4 == 0:
		multiplier = 1.0 + 0.6 * float(heavy_rank)
	return _strike(multiplier, stamina_cost * _equipment.get_stamina_multiplier())


## A held heavy attack spends extra stamina for a stronger strike. The longer
## it is held, the larger the bonus above the skill's basic 60%.
func _try_charged(held: float) -> bool:
	var rank := Progression.get_skill_level(Progression.SKILL_HEAVY_STRIKES)
	var charge := clampf(
		(held - CHARGE_MIN_SECONDS) / (CHARGE_MAX_SECONDS - CHARGE_MIN_SECONDS),
		0.0, 1.0
	)
	var multiplier := 1.0 + (0.6 + 0.4 * charge) * float(rank)
	var cost := stamina_cost * _equipment.get_stamina_multiplier() + HEAVY_EXTRA_STAMINA
	return _strike(multiplier, cost)


func _strike(multiplier: float, cost: float) -> bool:
	if _health.is_dead():
		return false
	if not _stats.spend_stamina(cost):
		Events.notification_requested.emit("Too tired to swing")
		return false

	_attack.reach = _base_reach + _equipment.get_attack_reach()
	var damage := multiplier * (
		_equipment.get_attack_damage()
		+ _player.get_bonus_damage()
		+ 2.0 * Progression.get_skill_level(Progression.SKILL_MELEE_DAMAGE_I)
		+ 3.0 * Progression.get_skill_level(Progression.SKILL_MELEE_DAMAGE_II)
	)
	_attack.damage = damage
	_swing_audio.play()
	Events.attack_started.emit()
	_player.play_attack_animation()
	_attack.try_hit()
	return true


## Hearth Draught: every landed melee hit returns a little health.
func _on_hit_landed(target: Node, _damage: float) -> void:
	var at := _player.global_position
	if target is Node3D:
		at = (target as Node3D).global_position
	CombatAudio.play_at(AudioLibrary.resolve("melee_hit", HIT), at)
	_bank_combat_practice(target, _damage)

	# Bone's four-piece proc: a hit can splinter for extra damage.
	if _equipment.has_set_proc(&"proc.bone_splinter") and target != null:
		var health := target.get_node_or_null("HealthComponent") as HealthComponent
		if health != null and not health.is_dead() and randf() < 0.25:
			health.take_damage(4.0)
			Events.notification_requested.emit("Bone Splinter")

	if not Progression.has_skill(Progression.SKILL_HEAL_STEAL):
		return
	if _health.is_dead():
		return
	_health.heal(3.0)


## Landing melee hits is the practice for the combat branch. The bonuses are
## paid as a second, small hit after the main swing so no target lookup is
## needed inside `AttackComponent`.
func _bank_combat_practice(target: Node, damage: float) -> void:
	Progression.record_practice(Progression.PRACTICE_MELEE)
	Progression.record_practice(Progression.PRACTICE_COMBO)
	if _swing_count % 4 == 0:
		Progression.record_practice(Progression.PRACTICE_HEAVY)

	var health := target.get_node_or_null("HealthComponent") as HealthComponent
	var extra := 0.0

	var armor: Variant = target.get("armor")
	if armor is float and float(armor) > 0.0:
		Progression.record_practice(Progression.PRACTICE_ARMORED)
		if Progression.has_skill(Progression.SKILL_PIERCING_STRIKE):
			extra += 4.0

	if health != null and health.get_fraction() <= 0.25:
		Progression.record_practice(Progression.PRACTICE_FINISHER)
		if Progression.has_skill(Progression.SKILL_FINISHING_BLOW):
			extra += 6.0

	if _target_exposed(target):
		Progression.record_practice(Progression.PRACTICE_WEAKPOINT)
		if Progression.has_skill(Progression.SKILL_WEAKPOINT_DAMAGE):
			extra += damage * 0.5

	if target.has_method(&"apply_stagger") or target.is_in_group(&"boss"):
		Progression.record_practice(Progression.PRACTICE_STAGGER)
		if (
			Progression.has_skill(Progression.SKILL_STAGGERING_BLOW)
			and target.has_method(&"apply_stagger")
		):
			target.call(&"apply_stagger", 0.45)

	if extra > 0.0 and health != null and not health.is_dead():
		health.take_damage(extra)


## Bosses expose a weak core for a moment. A public helper is used when there
## is one; the guardian's timing field is the fallback until it has one.
func _target_exposed(target: Node) -> bool:
	if target.has_method("is_weakpoint_exposed"):
		return bool(target.call("is_weakpoint_exposed"))
	var value: Variant = target.get("_exposed")
	if value is float:
		return float(value) > 0.0
	return false


func _on_died() -> void:
	# Placeholder death: there is no save system or death screen in Phase 2, so
	# the player is frozen, then returned to where they started at full health.
	Events.notification_requested.emit("You died")
	_player.set_ui_blocked(true)
	await get_tree().create_timer(1.5).timeout

	if not is_instance_valid(_player):
		return

	_health.revive()
	_player.global_position = _spawn_position
	_player.velocity = Vector3.ZERO
	_player.set_ui_blocked(false)
