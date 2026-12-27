class_name LaboursScreen
extends Node2D

# The Labours of Heracles: pick one of the twelve (and, once they are all
# done, the thirteenth) and see what is different about it. Each labour opens
# when the one before it is done. See Labours.

const ROW_Y := 162.0
const ROW_H := 36.0

var game: Game
var time := 0.0
var sel := 0
var portrait: Portrait
var hero: Portrait
var stage_names := {}


func _ready() -> void:
	Music.play("select")
	for st in StageArt.all():
		stage_names[st["id"]] = st["name"]
	var lb: Dictionary = game.session["labour"]
	sel = lb["idx"]
	# Straight to the first labour not yet done, unless coming back from one.
	if Progress.labour_open(sel) and sel in Progress.d()["labours"] and sel < Labours.TITAN:
		for k in _count():
			if k not in Progress.d()["labours"] and Progress.labour_open(k):
				sel = k
				break
	Layer.add(self, -5, _paint_backdrop)
	portrait = Portrait.new()
	portrait.size = Vector2(132, 132)
	portrait.position = Vector2(1100, 18)
	portrait.zoom = 1.35
	portrait.flip = true
	portrait.bg = UI.P_COL[1].darkened(0.4)
	portrait.mark = "?"
	add_child(portrait)
	hero = Portrait.new()
	hero.size = Vector2(64, 64)
	hero.position = Vector2(40, 30)
	hero.zoom = 0.9
	hero.bg = UI.P_COL[0].darkened(0.35)
	hero.set_look(Looks.dress(lb["me"], lb["costume"]))
	add_child(hero)
	_show()


func _count() -> int:
	return Labours.LIST.size() if Progress.labour_open(Labours.TITAN) else Labours.TITAN


func _show() -> void:
	portrait.set_look(Roster.get_def(Labours.LIST[sel]["opp"])["look"] if Progress.labour_open(sel) else {})


func _paint_backdrop(ci: CanvasItem) -> void:
	StageArt.draw(ci, "hesperides", 600.0, 0.0)
	ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.04, 0.03, 0.1, 0.78))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(0, 130), Vector2(500, 130), Vector2(470, 640), Vector2(0, 640)]), Color(0.3, 0.1, 0.1, 0.5))


func _physics_process(delta: float) -> void:
	time += delta
	# A tap shows a labour, a second one begins it.
	var hit := Touch.row(ROW_Y, ROW_H, _count(), 0.0, 500.0)
	if hit >= 0:
		if hit == sel:
			Touch.pick()
		else:
			sel = hit
			Sfx.play("move")
			_show()
	var d := Controls.menu_dir()
	if d.y != 0:
		sel = posmod(sel + d.y, _count())
		Sfx.play("move")
		_show()
	if Controls.confirm():
		if Progress.labour_open(sel):
			Sfx.play("ok")
			Labours.begin(game.session, sel)
			game.goto("fight")
			return
		Sfx.play("back")
	elif Controls.back():
		Sfx.play("back")
		game.goto("title")
		return
	queue_redraw()


func _draw() -> void:
	var lb: Dictionary = game.session["labour"]
	var me: Dictionary = Roster.get_def(lb["me"])
	UI.text(self, Vector2(120, 70), "THE LABOURS OF HERACLES", 56, UI.GOLD)
	UI.text(self, Vector2(122, 102), "TAKEN ON BY %s.   %d OF 12 DONE." % [String(me["name"]).to_upper(), mini(Progress.labours_done(), 12)],
		22, Color("c8d0e8"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	var done: Array = Progress.d()["labours"]
	for k in _count():
		var y := ROW_Y + k * ROW_H
		var open := Progress.labour_open(k)
		var finished: bool = k in done or (k == Labours.TITAN and Progress.d()["titan"])
		var on := k == sel
		if on:
			draw_rect(Rect2(20, y - 28, 460, 36), Color(1, 1, 1, 0.1))
		var num: String = "XIII" if k == Labours.TITAN else ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"][k]
		UI.text(self, Vector2(30, y), num, 24, Color("9ad0ff"), HORIZONTAL_ALIGNMENT_RIGHT, 56, 3)
		var name: String = String(Labours.LIST[k]["name"]).to_upper() if open else "? ? ?"
		var col := UI.GOLD if on else (UI.CREAM if open else Color("6a6a7a"))
		if k == Labours.TITAN and open:
			col = Color("ff8a5a") if not on else UI.GOLD
		UI.text(self, Vector2(100, y), name, 28 if on else 24, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
		if finished:
			UI.text(self, Vector2(430, y), "DONE", 20, Color("7fe07f"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)

	# The chosen labour.
	var l: Dictionary = Labours.LIST[sel]
	var x := 540.0
	if not Progress.labour_open(sel):
		UI.text(self, Vector2(x, 220), "LOCKED", 70, Color("6a6a7a"))
		UI.text(self, Vector2(x, 270), "FINISH THE LABOUR BEFORE IT FIRST.", 26, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	else:
		UI.text(self, Vector2(x, 200), String(l["name"]).to_upper(), 46, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 500, 5)
		UI.text(self, Vector2(x, 238), "VS  %s   -   %s" % [String(Roster.get_def(l["opp"])["name"]).to_upper(), String(stage_names[l["stage"]]).to_upper()], 22,
			Color("9ad0ff"), HORIZONTAL_ALIGNMENT_LEFT, 520, 3)
		var y := 300.0
		for line in UI.wrap(l["story"], 26, 660.0):
			UI.text(self, Vector2(x, y), line, 26, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
			y += 32.0
		y += 26.0
		UI.text(self, Vector2(x, y), "THE TWIST", 24, Color("ff9a5a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
		y += 34.0
		for line in UI.wrap(l["goal"], 26, 660.0):
			UI.text(self, Vector2(x, y), line, 26, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
			y += 32.0
		if sel == Labours.TITAN and not Progress.d()["titan"]:
			UI.text(self, Vector2(x, y + 30), "BEAT HIM, AND KRONOS JOINS THE ROSTER.", 24, Color("ff8a5a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
		elif Progress.labours_done() < 12:
			UI.text(self, Vector2(x, y + 30), "FINISH ALL TWELVE... AND SOMETHING WAKES.", 22, Color("9aa4c0"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	UI.centered(self, 700, "UP / DOWN: CHOOSE     %s: BEGIN THE LABOUR     %s: BACK" % [Controls.ok_label(), Controls.back_label()], 20, Color("9aa4c0"))
