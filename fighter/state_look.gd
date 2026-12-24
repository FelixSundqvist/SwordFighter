class_name StateLook
extends RefCounted
## The word and colour that show what a fighter is doing, until there are real animations.

## Warm: an attack is coming. White and cyan: protected. Purple: open. Gold: a counter.
const COLORS: Dictionary[String, Color] = {
	"LIGHT": Color.YELLOW,
	"SECOND CUT": Color.YELLOW,
	"THIRD CUT": Color.YELLOW,
	"QUICK CUT": Color.YELLOW,
	"HEAVY": Color.DARK_ORANGE,
	"CHARGING": Color.DEEP_SKY_BLUE,
	"FULL CHARGE": Color.ROYAL_BLUE,
	"LEAP": Color.ORANGE_RED,
	"STRIKE": Color.RED,
	"BLOCK": Color.LIGHT_GRAY,
	"PARRY": Color.WHITE,
	"DODGE": Color.CYAN,
	"DODGE END": Color.DARK_CYAN,
	"RECOVERING": Color.MEDIUM_ORCHID,
	"JUMP": Color.MEDIUM_PURPLE,
	"LANDING": Color.MEDIUM_ORCHID,
	"STAGGERED": Color.MAGENTA,
	"PARRIED": Color.MAGENTA,
	"EXHAUSTED": Color.REBECCA_PURPLE,
	"DEFEATED": Color.DIM_GRAY,
	"COUNTER": Color.GOLD,
	"COUNTER READY": Color.GOLD,
}


## Empty when standing or walking.
static func word(f: Fighter) -> String:
	var text: String = "COUNTER READY" if f.riposte_left > 0.0 else ""
	if f.state == f.attack:
		text = _attack_word(f.attack)
	elif f.state == f.block:
		text = "PARRY" if f.block.parry_open() else "BLOCK"
	elif f.state == f.dodge:
		text = "DODGE" if f.dodge.invulnerable() else "DODGE END"
	elif f.state == f.jump:
		text = "JUMP" if f.jump.time < f.loadout.jump_time else "LANDING"
	elif f.state == f.stagger:
		text = "PARRIED" if f.stagger.escapable else "STAGGERED"
	elif f.state == f.exhausted:
		text = "EXHAUSTED"
	elif f.state == f.dead:
		text = "DEFEATED"
	return text


static func _attack_word(attack: AttackState) -> String:
	if attack.phase() == AttackState.Phase.RECOVERY:
		return "RECOVERING"
	if attack.riposte:
		return "COUNTER"
	if attack.phase() == AttackState.Phase.ACTIVE:
		return "STRIKE"
	if attack.leap:
		return "LEAP"
	if attack.chained > 0:
		return "SECOND CUT" if attack.chained == 1 else "THIRD CUT"
	var light: String = "QUICK CUT" if attack.from_dodge else "LIGHT"
	return _heavy_word(attack) if attack.heavy else light


static func _heavy_word(attack: AttackState) -> String:
	if not attack.charging:
		return "HEAVY"
	return "FULL CHARGE" if attack.power() >= 1.0 else "CHARGING"
