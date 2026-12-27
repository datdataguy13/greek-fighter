class_name Training
extends RefCounted

# Training mode's tools, for FightScreen: what the dummy (player 2) does, the
# options menu, player 1's input history, frame data for their last move and
# how far ahead they were after it hit or was blocked, and hitboxes.

const DUMMY := ["STAND", "CROUCH", "JUMP", "BLOCK", "CPU"]
const St := FighterSim.St
const ITEMS := ["RESUME", "DUMMY", "SUPER METER", "MOVE LIST", "HITBOXES", "INPUT DISPLAY", "FRAME DATA",
	"RESET POSITIONS", "CONTROLS", "CHANGE FIGHTERS", "MAIN MENU"]

var dummy := 0
var full_meter := true
var moves := true         # player 1's moves along the bottom (FightScreen draws them)
var boxes := false
var inputs := true
var frames := true
var history: Array = []   # player 1's inputs: [bits, frames held], newest last
var last_move := {}
var adv := ""             # e.g. "+3 ON HIT"
var cpu: Cpu

var _watch := false
var _t := 0
var _att_free := -1
var _def_free := -1
var _kind := ""
var _down := false


func _init(seed: int, level: float) -> void:
	cpu = Cpu.new(seed, level)


# --- the dummy -------------------------------------------------------------

func dummy_input(sim: FightSim, i: int) -> int:
	var me := sim.f[i]
	match DUMMY[dummy]:
		"CROUCH":
			return Inp.DOWN
		"JUMP":
			return Inp.UP if me.y == 0.0 else 0
		"BLOCK":
			var opp := me.opp
			var low: bool = opp.st == St.ATTACK and opp.move["level"] == "low"
			for p in sim.projs:
				if p["owner"] != i and p["m"]["level"] == "low":
					low = true
			var back := Inp.LEFT if me.facing > 0 else Inp.RIGHT
			return back | (Inp.DOWN if low else 0)
		"CPU":
			return cpu.think(sim, i)
	return 0


# --- the options menu ------------------------------------------------------

func label(idx: int) -> String:
	var item: String = ITEMS[idx]
	match item:
		"DUMMY":
			return "DUMMY:  < %s >" % DUMMY[dummy]
		"SUPER METER":
			return "SUPER METER:  < %s >" % ("ALWAYS FULL" if full_meter else "NORMAL")
		"MOVE LIST", "HITBOXES", "INPUT DISPLAY", "FRAME DATA":
			var on: bool = {"MOVE LIST": moves, "HITBOXES": boxes, "INPUT DISPLAY": inputs, "FRAME DATA": frames}[item]
			return "%s:  < %s >" % [item, "ON" if on else "OFF"]
	return item


# Left/right (dx) or a press (dx 0) on row `idx`. Returns the action for the
# fight screen to carry out, or "" if it was a setting changed here.
func choose(idx: int, dx: int, sim: FightSim) -> String:
	var item: String = ITEMS[idx]
	var step := dx if dx != 0 else 1
	match item:
		"DUMMY":
			dummy = posmod(dummy + step, DUMMY.size())
		"SUPER METER":
			full_meter = not full_meter
			sim.rules["meter_full"] = [full_meter, full_meter]
		"MOVE LIST":
			moves = not moves
		"HITBOXES":
			boxes = not boxes
		"INPUT DISPLAY":
			inputs = not inputs
		"FRAME DATA":
			frames = not frames
		_:
			return item if dx == 0 else ""
	return ""


# --- what player 1 did -----------------------------------------------------

func record_input(bits: int) -> void:
	if history.is_empty() or history.back()[0] != bits:
		history.append([bits, 1])
		if history.size() > 16:
			history.pop_front()
	else:
		history.back()[1] = mini(history.back()[1] + 1, 99)


func on_event(e: Dictionary) -> void:
	match e["t"]:
		"attack":
			if e["who"] == 0:
				last_move = e["move"]
		"hit", "block":
			if e["who"] == 1 and not e.get("hazard", false):
				_watch = true
				_t = 0
				_att_free = -1
				_def_free = -1
				_down = false
				_kind = "HIT" if e["t"] == "hit" else "BLOCK"


# Called after each sim step: once both fighters can act again, the gap
# between them is the frame advantage.
func after_step(sim: FightSim) -> void:
	if not _watch or sim.hitstop > 0 or sim.superfreeze > 0:
		return
	_t += 1
	var att := sim.f[0]
	var def := sim.f[1]
	if def.st in [St.LAUNCH, St.DOWN, St.GETUP]:
		_down = true
	if _att_free < 0 and att.st == St.IDLE:
		_att_free = _t
	if _def_free < 0 and def.st == St.IDLE:
		_def_free = _t
	if _att_free >= 0 and _def_free >= 0:
		_watch = false
		adv = "KNOCKDOWN" if _down else "%+d ON %s" % [_def_free - _att_free, _kind]
	elif _t > 300:
		_watch = false


# --- drawing ---------------------------------------------------------------

func draw(ci: CanvasItem, sim: FightSim, cam_x: float, floor_y: float) -> void:
	if boxes:
		_boxes(ci, sim, cam_x, floor_y)
	UI.text(ci, Vector2(0, 150), "TRAINING   -   DUMMY: %s   -   PAUSE FOR OPTIONS" % DUMMY[dummy], 22,
		Color("9ad0ff"), HORIZONTAL_ALIGNMENT_CENTER, UI.W, 3)
	if inputs:
		_inputs(ci)
	if frames and not last_move.is_empty():
		var m := last_move
		var r := Rect2(UI.W - 400, 180, 380, 104)
		ci.draw_rect(r, Color(0.05, 0.04, 0.1, 0.7))
		ci.draw_rect(r, UI.INK, false, 3.0)
		UI.text(ci, r.position + Vector2(14, 30), String(m["name"]).to_upper(), 26, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
		var dmg: int = m["proj"]["dmg"] if m.has("proj") else m["dmg"]
		if m.has("grab"):
			dmg = m["grab"]["dmg"]
		UI.text(ci, r.position + Vector2(14, 58), "STARTUP %d   ACTIVE %d   RECOVERY %d   DAMAGE %d" % [m["startup"], m["active"], m["recovery"], dmg],
			18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 2)
		var good := adv.begins_with("+") or adv == "KNOCKDOWN"
		UI.text(ci, r.position + Vector2(14, 90), "ADVANTAGE:  " + (adv if adv != "" else "-"), 22,
			Color("7fe07f") if good else (Color("ff8a6a") if adv.begins_with("-") else UI.CREAM), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)


func _inputs(ci: CanvasItem) -> void:
	var y := 190.0
	for k in range(history.size() - 1, -1, -1):
		var bits: int = history[k][0]
		var a := 1.0 - (history.size() - 1 - k) * 0.05
		UI.text(ci, Vector2(14, y + 8), str(history[k][1]), 18, Color(0.6, 0.65, 0.75, a), HORIZONTAL_ALIGNMENT_RIGHT, 30, 2)
		var d := Vector2(int(bits & Inp.RIGHT != 0) - int(bits & Inp.LEFT != 0), int(bits & Inp.DOWN != 0) - int(bits & Inp.UP != 0))
		var c := Vector2(66, y)
		if d == Vector2.ZERO:
			ci.draw_circle(c, 4.0, Color(0.6, 0.65, 0.75, a))
		else:
			var tip := c + d.normalized() * 11.0
			ci.draw_line(c - d.normalized() * 10.0, tip, Color(UI.CREAM, a), 4.0)
			var side := d.normalized().orthogonal() * 6.0
			ci.draw_colored_polygon(PackedVector2Array([tip + d.normalized() * 6.0, tip + side, tip - side]), Color(UI.CREAM, a))
		var x := 88.0
		for b in [[Inp.P, "P", Color("ffd23a")], [Inp.K, "K", Color("7fd8ff")], [Inp.H, "H", Color("ff7a5a")], [Inp.S, "S", Color("b88aff")]]:
			if bits & b[0]:
				UI.text(ci, Vector2(x, y + 8), b[1], 22, Color(b[2], a), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
				x += 20.0
		y += 24.0


func _boxes(ci: CanvasItem, sim: FightSim, cam_x: float, floor_y: float) -> void:
	var off := Vector2(-cam_x, floor_y)
	for f in sim.f:
		var hb := f.hurtbox()
		ci.draw_rect(Rect2(hb.position + off, hb.size), Color(0.3, 0.6, 1.0, 0.25))
		ci.draw_rect(Rect2(hb.position + off, hb.size), Color(0.4, 0.7, 1.0, 0.9), false, 2.0)
		if f.st == St.ATTACK and f.move["box"].size.x > 0.0:
			var sb := f.strike_box()
			var live := f.strike_ready()
			ci.draw_rect(Rect2(sb.position + off, sb.size), Color(1.0, 0.2, 0.2, 0.35 if live else 0.1))
			ci.draw_rect(Rect2(sb.position + off, sb.size), Color(1.0, 0.3, 0.3, 0.9 if live else 0.4), false, 2.0)
	for p in sim.projs:
		if p["delay"] <= 0:
			var pb := sim.proj_box(p)
			ci.draw_rect(Rect2(pb.position + off, pb.size), Color(1.0, 0.6, 0.1, 0.9), false, 2.0)
