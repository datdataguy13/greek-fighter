class_name Reward
extends RefCounted

# A newly earned outfit, shown off on the fighter who earned it: they flash
# white and change into it, and a panel says what it is. Used by the end of a
# journey (StoryScreen) and by a tournament's champion (TournamentScreen).

const CHANGE := 55     # frames until the new outfit is on
const FLASH := 24      # how long the flash takes to build up, and to fade

var id := ""
var costume := 0
var t := 0


# The outfit fighter `p_id` has just earned (Progress), or null.
static func claim(p_id: String) -> Reward:
	if Progress.new_outfit.is_empty() or Progress.new_outfit[0] != p_id:
		return null
	var r := Reward.new()
	r.id = p_id
	r.costume = Progress.new_outfit[1]
	Progress.new_outfit = []
	return r


func step() -> void:
	t += 1
	if t == CHANGE:
		Sfx.play("gong", -4.0, 1.3)


# Long enough on screen that a hasty button press can't skip it.
func seen() -> bool:
	return t > CHANGE + 30


# What the fighter wears: `before` until the change.
func look(before: Dictionary) -> Dictionary:
	return Looks.dress(id, costume) if t >= CHANGE else before


# Rig options with the flash.
func opts(time: float) -> Dictionary:
	var f := clampf(1.0 - absf(t - CHANGE) / float(FLASH), 0.0, 1.0)
	return {"time": time, "flash": f, "flash_col": Color.WHITE} if f > 0.0 else {"time": time}


func draw(ci: CanvasItem, r: Rect2) -> void:
	if t < CHANGE:
		return
	var pop := 1.0 + 0.12 * maxf(0.0, 1.0 - (t - CHANGE) / 12.0)
	var box := Rect2(r.get_center() - r.size * pop * 0.5, r.size * pop)
	var mid := HORIZONTAL_ALIGNMENT_CENTER
	UI.panel(ci, box, Color("2a1a10"), UI.GOLD.lerp(Color.WHITE, 0.25 + 0.25 * sin(t * 0.1)), 5.0)
	UI.text(ci, Vector2(r.position.x, r.position.y + 28), "NEW OUTFIT UNLOCKED FOR %s!" % String(Roster.get_def(id)["name"]).to_upper(), 24, UI.CREAM, mid, r.size.x)
	UI.text(ci, Vector2(r.position.x, r.position.y + 68), Looks.costume_name(id, costume).to_upper(), 42, UI.GOLD, mid, r.size.x)
	UI.text(ci, Vector2(r.position.x, r.position.y + 92), "WEAR IT NEXT TIME YOU CHOOSE YOUR FIGHTER", 17, Color("c8d0e8"), mid, r.size.x, 3)
